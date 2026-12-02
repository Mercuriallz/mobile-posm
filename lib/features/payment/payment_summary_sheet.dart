import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/money/rupiah.dart';
import '../../domain/completed_order.dart';
import '../../domain/transaction_calculator.dart';
import '../pos/cart_state.dart';
import '../pos/totals_view.dart';

/// Pembayaran tunai. Mengembalikan [CompletedOrder] bila order tersimpan, null bila dibatalkan.
Future<CompletedOrder?> showPaymentSummary(BuildContext context) {
  return showModalBottomSheet<CompletedOrder>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const PaymentSummarySheet(),
  );
}

/// Dialog sukses singkat setelah order tersimpan lokal.
Future<void> showPaymentSuccess(BuildContext context, CompletedOrder order) {
  final theme = Theme.of(context);
  final change = order.payments.first.changeGiven ?? 0;
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      icon: Icon(Icons.check_circle, size: 56, color: Colors.green.shade700),
      title: const Text('Transaksi berhasil', key: Key('payment_success')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            order.receiptNo,
            key: const Key('success_receipt'),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text('Total ${formatRupiah(order.total)}'),
          Text(
            'Kembalian ${formatRupiah(change)}',
            key: const Key('success_change'),
          ),
          const SizedBox(height: 8),
          Text(
            'Tersimpan di perangkat dan dikirim otomatis saat online.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        FilledButton(
          key: const Key('new_transaction'),
          style: FilledButton.styleFrom(minimumSize: const Size(160, 52)),
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Transaksi baru'),
        ),
      ],
    ),
  );
}

class PaymentSummarySheet extends ConsumerStatefulWidget {
  const PaymentSummarySheet({super.key});

  @override
  ConsumerState<PaymentSummarySheet> createState() =>
      _PaymentSummarySheetState();
}

class _PaymentSummarySheetState extends ConsumerState<PaymentSummarySheet> {
  final _cash = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _cash.dispose();
    super.dispose();
  }

  Future<void> _finish(int total, int tendered) async {
    if (_busy) return;
    final session = await ref.read(sessionProvider.future);
    final outlet = ref.read(activeOutletProvider).value;
    final shift = ref.read(openShiftProvider).value;
    final cart = ref.read(cartProvider);
    if (session.deviceId == null ||
        session.deviceCode == null ||
        outlet == null ||
        session.user == null) {
      setState(() => _error = 'Perangkat atau kasir belum siap. Masuk ulang.');
      return;
    }
    if (shift == null) {
      setState(() => _error = 'Buka shift terlebih dahulu.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final order = await ref
          .read(orderRepositoryProvider)
          .createCashOrder(
            lines: cart.toOrderLines(),
            calc: ref.read(cartTotalsProvider),
            cashReceived: tendered,
            cashierId: session.user!.id,
            shiftId: shift.id,
            outletCode: outlet.code,
            deviceId: session.deviceId!,
            deviceCode: session.deviceCode!,
          );
      ref.read(cartProvider.notifier).clear();
      ref.read(pushControllerProvider.notifier).kick();
      if (mounted) Navigator.pop(context, order);
    } on Object catch (e) {
      if (mounted) setState(() => _error = 'Gagal menyimpan transaksi: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totals = ref.watch(cartTotalsProvider);
    final theme = Theme.of(context);
    final tendered = parseRupiah(_cash.text);
    final cash = CashCalculator.compute(
      total: totals.total,
      tendered: tendered,
    );
    final canFinish =
        !_busy &&
        totals.total >= 0 &&
        ref.watch(cartProvider).lines.isNotEmpty &&
        cash.isEnough;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Pembayaran tunai', style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            TotalsView(totals: totals),
            const Divider(height: 32),
            Text('Uang diterima', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final amount in CashCalculator.quickAmounts(totals.total))
                  SizedBox(
                    height: 56,
                    child: OutlinedButton(
                      key: Key('quick_$amount'),
                      onPressed: () =>
                          setState(() => _cash.text = amount.toString()),
                      child: Text(
                        amount == totals.total
                            ? 'Uang pas'
                            : formatRupiah(amount),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('cash_input'),
              controller: _cash,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Uang diterima',
                prefixText: 'Rp ',
              ),
            ),
            const SizedBox(height: 12),
            if (tendered > 0)
              Text(
                cash.isEnough
                    ? 'Kembalian ${formatRupiah(cash.change)}'
                    : 'Kurang ${formatRupiah(cash.shortfall)}',
                key: const Key('cash_result'),
                style: theme.textTheme.titleLarge?.copyWith(
                  color: cash.isEnough
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  key: const Key('pay_error'),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('pay_finish'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: canFinish
                  ? () => _finish(totals.total, tendered)
                  : null,
              child: _busy
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    )
                  : const Text('Selesai'),
            ),
          ],
        ),
      ),
    );
  }
}
