import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money/rupiah.dart';
import '../../domain/transaction_calculator.dart';
import '../payment/payment_summary_sheet.dart';
import 'cart_state.dart';
import 'discount_dialog.dart';
import 'totals_view.dart';

/// Keranjang: baris (qty, catatan, diskon baris), diskon transaksi, total, Simpan pesanan, Bayar.
class CartPanel extends ConsumerWidget {
  const CartPanel({super.key, this.inSheet = false});
  final bool inSheet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final totals = ref.watch(cartTotalsProvider);
    final theme = Theme.of(context);
    final notifier = ref.read(cartProvider.notifier);
    return Material(
      color: theme.colorScheme.surface,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
            child: Row(
              children: [
                Text('Pesanan', style: theme.textTheme.titleMedium),
                const Spacer(),
                TextButton.icon(
                  onPressed: cart.isEmpty ? null : notifier.clear,
                  icon: const Icon(Icons.delete_sweep),
                  label: const Text('Kosongkan'),
                ),
              ],
            ),
          ),
          Expanded(
            child: cart.isEmpty
                ? const Center(
                    child: Text('Belum ada item. Ketuk produk untuk menambah.'),
                  )
                : ListView.separated(
                    key: const Key('cart_list'),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: cart.lines.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) => _CartLineTile(
                      line: cart.lines[i],
                      result: totals.lines[i],
                    ),
                  ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const Key('order_discount'),
                    onPressed: cart.isEmpty
                        ? null
                        : () async {
                            final r = await showDiscountDialog(
                              context,
                              title: 'Diskon transaksi',
                              current: cart.orderDiscount,
                            );
                            if (r != null) {
                              notifier.setOrderDiscount(r.discount);
                            }
                          },
                    icon: const Icon(Icons.local_offer_outlined),
                    label: Text(
                      cart.orderDiscount == null
                          ? 'Tambah diskon'
                          : 'Ubah diskon',
                    ),
                  ),
                ),
                TotalsView(totals: totals),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Tooltip(
                    message: 'Belum tersedia (pesanan terbuka menyusul)',
                    child: OutlinedButton(
                      key: const Key('save_order'),
                      onPressed: null,
                      child: const Text('Simpan pesanan'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: FilledButton(
                    key: const Key('pay'),
                    onPressed: cart.isEmpty
                        ? null
                        : () async {
                            final done = await showPaymentSummary(context);
                            if (done == null || !context.mounted) return;
                            await showPaymentSuccess(context, done);
                            if (inSheet && context.mounted) {
                              Navigator.pop(context);
                            }
                          },
                    child: Text('Bayar ${formatRupiah(totals.total)}'),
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

class _CartLineTile extends ConsumerWidget {
  const _CartLineTile({required this.line, required this.result});
  final CartLine line;
  final LineResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final notifier = ref.read(cartProvider.notifier);
    return Dismissible(
      key: ValueKey(line.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: theme.colorScheme.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: Icon(Icons.delete, color: theme.colorScheme.onErrorContainer),
      ),
      onDismissed: (_) => notifier.remove(line.id),
      child: InkWell(
        onTap: () => _editLine(context, ref),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(line.name, style: theme.textTheme.titleSmall),
                    if (line.detailText.isNotEmpty)
                      Text(line.detailText, style: theme.textTheme.bodySmall),
                    if (line.note.isNotEmpty)
                      Text(
                        'Catatan: ${line.note}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    if (result.discount > 0)
                      Text(
                        'Diskon -${formatRupiah(result.discount)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    Text(
                      '${formatRupiah(line.unitPrice)} x ${line.qty}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatRupiah(result.net),
                    style: theme.textTheme.titleSmall,
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton.outlined(
                        key: Key('qty_minus_${line.id}'),
                        tooltip: 'Kurangi',
                        constraints: const BoxConstraints.tightFor(
                          width: 48,
                          height: 48,
                        ),
                        onPressed: () => notifier.setQty(line.id, line.qty - 1),
                        icon: Icon(
                          line.qty == 1 ? Icons.delete_outline : Icons.remove,
                        ),
                      ),
                      SizedBox(
                        width: 32,
                        child: Text('${line.qty}', textAlign: TextAlign.center),
                      ),
                      IconButton.outlined(
                        key: Key('qty_plus_${line.id}'),
                        tooltip: 'Tambah',
                        constraints: const BoxConstraints.tightFor(
                          width: 48,
                          height: 48,
                        ),
                        onPressed: () => notifier.setQty(line.id, line.qty + 1),
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editLine(BuildContext context, WidgetRef ref) async {
    final noteCtrl = TextEditingController(text: line.note);
    final notifier = ref.read(cartProvider.notifier);
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(line.name),
        content: TextField(
          controller: noteCtrl,
          decoration: const InputDecoration(labelText: 'Catatan'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'diskon'),
            child: const Text('Diskon item'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 48)),
            onPressed: () => Navigator.pop(ctx, 'simpan'),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    final note = noteCtrl.text.trim();
    noteCtrl.dispose();
    if (action == null) return;
    notifier.updateLine(line.id, note: note);
    if (action == 'diskon' && context.mounted) {
      final r = await showDiscountDialog(
        context,
        title: 'Diskon ${line.name}',
        current: line.discount,
      );
      if (r != null) {
        notifier.updateLine(
          line.id,
          discount: r.discount,
          clearDiscount: r.discount == null,
        );
      }
    }
  }
}
