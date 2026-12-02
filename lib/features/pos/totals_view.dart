import 'package:flutter/material.dart';

import '../../core/money/rupiah.dart';
import '../../domain/transaction_calculator.dart';

/// Rincian total: subtotal, diskon, service, pajak, pembulatan, total.
class TotalsView extends StatelessWidget {
  const TotalsView({super.key, required this.totals, this.dense = false});
  final CalcResult totals;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget row(String label, int amount, {Key? key, bool negative = false}) =>
        Padding(
          padding: EdgeInsets.symmetric(vertical: dense ? 1 : 3),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label),
              Text(
                negative ? '-${formatRupiah(amount)}' : formatRupiah(amount),
                key: key,
              ),
            ],
          ),
        );
    return Column(
      children: [
        row('Subtotal', totals.subtotal, key: const Key('subtotal')),
        if (totals.discountTotal > 0)
          row(
            'Diskon',
            totals.discountTotal,
            negative: true,
            key: const Key('diskon'),
          ),
        if (totals.service > 0)
          row('Service', totals.service, key: const Key('service')),
        if (totals.tax > 0)
          row(
            totals.taxInclusive ? 'Pajak (sudah termasuk)' : 'Pajak',
            totals.tax,
            key: const Key('pajak'),
          ),
        if (totals.rounding != 0)
          row('Pembulatan', totals.rounding, key: const Key('pembulatan')),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Total', style: theme.textTheme.titleLarge),
            Text(
              formatRupiah(totals.total),
              key: const Key('total'),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
