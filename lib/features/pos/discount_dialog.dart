import 'package:flutter/material.dart';

import '../../core/money/rupiah.dart';
import '../../domain/transaction_calculator.dart';

/// Hasil dialog diskon: null = batal, [DiscountChoice.clear] = hapus diskon.
class DiscountChoice {
  const DiscountChoice(this.discount);
  final Discount? discount; // null = hapus
}

Future<DiscountChoice?> showDiscountDialog(
  BuildContext context, {
  required String title,
  Discount? current,
}) {
  return showDialog<DiscountChoice>(
    context: context,
    builder: (_) => _DiscountDialog(title: title, current: current),
  );
}

class _DiscountDialog extends StatefulWidget {
  const _DiscountDialog({required this.title, this.current});
  final String title;
  final Discount? current;

  @override
  State<_DiscountDialog> createState() => _DiscountDialogState();
}

class _DiscountDialogState extends State<_DiscountDialog> {
  late DiscountType _type = widget.current?.type ?? DiscountType.amount;
  late final TextEditingController _value;

  @override
  void initState() {
    super.initState();
    final c = widget.current;
    // Persen disimpan basis poin; tampilkan sebagai persen bulat/desimal 2 digit.
    _value = TextEditingController(
      text: c == null
          ? ''
          : (c.type == DiscountType.amount
                ? c.value.toString()
                : _bpsToText(c.value)),
    );
  }

  static String _bpsToText(int bps) => bps % 100 == 0
      ? '${bps ~/ 100}'
      : '${bps ~/ 100},${(bps % 100).toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  Discount? _build() {
    final text = _value.text.trim();
    if (text.isEmpty) return null;
    if (_type == DiscountType.amount) {
      final v = parseRupiah(text);
      return v == 0 ? null : Discount.amount(v);
    }
    final normalized = text.replaceAll(',', '.');
    final pct = double.tryParse(normalized);
    if (pct == null || pct <= 0) return null;
    return Discount.percent(percentToBps(pct > 100 ? 100 : pct));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SegmentedButton<DiscountType>(
            segments: const [
              ButtonSegment(value: DiscountType.amount, label: Text('Rp')),
              ButtonSegment(value: DiscountType.percent, label: Text('%')),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() => _type = s.first),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('discount_value'),
            controller: _value,
            autofocus: true,
            keyboardType: TextInputType.numberWithOptions(
              decimal: _type == DiscountType.percent,
            ),
            decoration: InputDecoration(
              labelText: _type == DiscountType.amount
                  ? 'Nominal diskon'
                  : 'Persen diskon',
              prefixText: _type == DiscountType.amount ? 'Rp ' : null,
              suffixText: _type == DiscountType.percent ? '%' : null,
            ),
          ),
        ],
      ),
      actions: [
        if (widget.current != null)
          TextButton(
            onPressed: () => Navigator.pop(context, const DiscountChoice(null)),
            child: const Text('Hapus diskon'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('discount_apply'),
          style: FilledButton.styleFrom(minimumSize: const Size(96, 48)),
          onPressed: () => Navigator.pop(context, DiscountChoice(_build())),
          child: const Text('Terapkan'),
        ),
      ],
    );
  }
}
