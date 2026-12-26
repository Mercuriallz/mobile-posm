import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/money/rupiah.dart';
import '../../data/repositories/catalog_models.dart';
import 'cart_state.dart';

Future<void> showProductConfigSheet(
  BuildContext context, {
  required String productId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 600),
    builder: (_) =>
        SafeArea(top: false, child: ProductConfigSheet(productId: productId)),
  );
}

/// Pilih varian, modifier (aturan required/min/max), jumlah, dan catatan.
class ProductConfigSheet extends ConsumerStatefulWidget {
  const ProductConfigSheet({super.key, required this.productId});
  final String productId;

  @override
  ConsumerState<ProductConfigSheet> createState() => _ProductConfigSheetState();
}

class _ProductConfigSheetState extends ConsumerState<ProductConfigSheet> {
  ProductDetailView? _detail;
  bool _loading = true;
  String? _variantId;
  final Map<String, Set<String>> _selected = {};
  int _qty = 1;
  final _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final outlet = ref.read(activeOutletProvider).value;
    final d = outlet == null
        ? null
        : await ref
              .read(catalogRepositoryProvider)
              .productDetail(productId: widget.productId, outletId: outlet.id);
    if (!mounted) return;
    setState(() {
      _detail = d;
      _loading = false;
      if (d != null && d.variants.isNotEmpty) _variantId = d.variants.first.id;
    });
  }

  int get _unitPrice {
    final d = _detail!;
    var price = _variantId == null
        ? d.basePrice
        : d.variants.firstWhere((v) => v.id == _variantId).price;
    for (final g in d.modifierGroups) {
      for (final o in g.options) {
        if (_selected[g.id]?.contains(o.id) ?? false) price += o.priceDelta;
      }
    }
    return price;
  }

  bool get _valid {
    final d = _detail!;
    if (d.variants.isNotEmpty && _variantId == null) return false;
    return d.modifierGroups.every(
      (g) => g.rule.isValid(_selected[g.id]?.length ?? 0),
    );
  }

  void _toggle(ModifierGroupView g, ModifierOptionView o) {
    final set = _selected.putIfAbsent(g.id, () => <String>{});
    setState(() {
      if (set.contains(o.id)) {
        set.remove(o.id);
      } else if (g.rule.effectiveMax == 1) {
        set
          ..clear()
          ..add(o.id);
      } else if (g.rule.canSelectMore(set.length)) {
        set.add(o.id);
      }
    });
  }

  void _submit() {
    final d = _detail!;
    final variant = _variantId == null
        ? null
        : d.variants.firstWhere((v) => v.id == _variantId);
    final mods = <SelectedModifier>[
      for (final g in d.modifierGroups)
        for (final o in g.options)
          if (_selected[g.id]?.contains(o.id) ?? false)
            SelectedModifier(
              optionId: o.id,
              groupId: g.id,
              name: o.name,
              priceDelta: o.priceDelta,
            ),
    ];
    ref
        .read(cartProvider.notifier)
        .add(
          productId: d.id,
          name: d.name,
          basePrice: variant?.price ?? d.basePrice,
          variantId: variant?.id,
          variantName: variant?.name,
          modifiers: mods,
          qty: _qty,
          note: _note.text.trim(),
        );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_loading) {
      return const SizedBox(
        height: 240,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final d = _detail;
    if (d == null) {
      return const SizedBox(
        height: 200,
        child: Center(child: Text('Produk tidak tersedia di outlet ini.')),
      );
    }
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              children: [
                Text(d.name, style: theme.textTheme.titleLarge),
                if (d.variants.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Varian (wajib pilih 1)',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final v in d.variants)
                        ChoiceChip(
                          key: Key('variant_${v.id}'),
                          label: Text(
                            '${v.name} • ${formatRupiah(v.price)}'
                            '${switch (ref.watch(stockStatusProvider)['${d.id}|${v.id}']) {
                              StockLevel.out => ' • stok habis',
                              StockLevel.low => ' • menipis',
                              null => '',
                            }}',
                          ),
                          selected: _variantId == v.id,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          onSelected: (_) => setState(() => _variantId = v.id),
                        ),
                    ],
                  ),
                ],
                for (final g in d.modifierGroups) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(g.name, style: theme.textTheme.titleSmall),
                      const SizedBox(width: 8),
                      Text(
                        g.rule.hint,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: g.rule.isValid(_selected[g.id]?.length ?? 0)
                              ? theme.colorScheme.outline
                              : theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final o in g.options)
                        FilterChip(
                          key: Key('option_${o.id}'),
                          label: Text(
                            o.priceDelta == 0
                                ? o.name
                                : '${o.name} +${formatRupiah(o.priceDelta)}',
                          ),
                          selected: _selected[g.id]?.contains(o.id) ?? false,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          onSelected: (_) => _toggle(g, o),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                TextField(
                  key: const Key('line_note'),
                  controller: _note,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                    hintText: 'mis. tanpa es',
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Row(
              children: [
                _QtyStepper(
                  qty: _qty,
                  onChanged: (q) => setState(() => _qty = q < 1 ? 1 : q),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: FilledButton(
                    key: const Key('add_to_cart'),
                    onPressed: _valid ? _submit : null,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Tambah • ${formatRupiah(_unitPrice * _qty)}',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QtyStepper extends StatelessWidget {
  const _QtyStepper({required this.qty, required this.onChanged});
  final int qty;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          tooltip: 'Kurangi',
          constraints: const BoxConstraints.tightFor(width: 56, height: 56),
          onPressed: qty > 1 ? () => onChanged(qty - 1) : null,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 40,
          child: Text(
            '$qty',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Tambah',
          constraints: const BoxConstraints.tightFor(width: 56, height: 56),
          onPressed: () => onChanged(qty + 1),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
