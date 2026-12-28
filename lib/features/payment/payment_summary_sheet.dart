import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/money/rupiah.dart';
import '../../domain/completed_order.dart';
import '../../domain/transaction_calculator.dart';
import '../pos/cart_state.dart';
import '../pos/totals_view.dart';
import '../printer/printer_actions.dart';
import '../receipt/send_receipt_dialog.dart';
import 'qris_panel.dart';

/// Pembayaran tunai atau QRIS. Mengembalikan [CompletedOrder] bila order tersimpan, null bila dibatalkan.
Future<CompletedOrder?> showPaymentSummary(BuildContext context) {
  return showModalBottomSheet<CompletedOrder>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    // Saat QRIS menunggu, sheet ditutup lewat tombol "Batalkan QRIS", bukan gestur yang tak sengaja.
    enableDrag: false,
    builder: (_) => const SafeArea(top: false, child: PaymentSummarySheet()),
  );
}

/// Dialog sukses singkat setelah order tersimpan lokal.
Future<void> showPaymentSuccess(BuildContext context, CompletedOrder order) {
  final theme = Theme.of(context);
  final pay = order.payments.first;
  final isQris = pay.method == 'QRIS';
  final change = pay.changeGiven ?? 0;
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
          if (isQris)
            const Text('Dibayar QRIS', key: Key('success_qris'))
          else
            Text(
              'Kembalian ${formatRupiah(change)}',
              key: const Key('success_change'),
            ),
          const SizedBox(height: 8),
          Text(
            'Tersimpan di perangkat dan dikirim otomatis saat online.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 240,
            child: PrintReceiptButton(orderId: order.orderId),
          ),
        ],
      ),
      actions: [
        TextButton.icon(
          key: const Key('send_receipt'),
          onPressed: () => showSendReceiptDialog(
            ctx,
            orderId: order.orderId,
            receiptNo: order.receiptNo,
          ),
          icon: const Icon(Icons.send),
          label: const Text('Kirim struk'),
        ),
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
  bool _qris = false;
  // true selama QRIS punya tagihan aktif: mencegah sheet tertutup dan uang pelanggan "menggantung".
  bool _qrisBusy = false;
  String? _error;

  @override
  void dispose() {
    _cash.dispose();
    super.dispose();
  }

  /// Order QRIS disimpan setelah server menyatakan tagihan PAID. Melempar bila gagal (panel menawarkan "Simpan ulang").
  Future<void> _finishQris(String qrisIntentId) async {
    final session = await ref.read(sessionProvider.future);
    final outlet = ref.read(activeOutletProvider).value;
    final shift = ref.read(openShiftProvider).value;
    final cart = ref.read(cartProvider);
    if (session.deviceId == null ||
        session.deviceCode == null ||
        outlet == null ||
        session.user == null ||
        shift == null) {
      throw StateError('Perangkat, kasir, atau shift belum siap');
    }
    final order = await ref
        .read(orderRepositoryProvider)
        .createQrisOrder(
          lines: cart.toOrderLines(),
          calc: ref.read(cartTotalsProvider),
          qrisIntentId: qrisIntentId,
          cashierId: session.user!.id,
          shiftId: shift.id,
          outletCode: outlet.code,
          deviceId: session.deviceId!,
          deviceCode: session.deviceCode!,
        );
    ref.read(cartProvider.notifier).clear();
    ref.read(pushControllerProvider.notifier).kick();
    if (mounted) Navigator.pop(context, order);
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
    return PopScope(
      canPop: !_qrisBusy,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Pembayaran', style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              SegmentedButton<bool>(
                key: const Key('method_toggle'),
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Tunai', key: Key('method_cash')),
                    icon: Icon(Icons.payments_outlined),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('QRIS', key: Key('method_qris')),
                    icon: Icon(Icons.qr_code_2),
                  ),
                ],
                selected: {_qris},
                onSelectionChanged: _qrisBusy
                    ? null
                    : (v) => setState(() {
                        _qris = v.first;
                        _error = null;
                      }),
              ),
              const SizedBox(height: 12),
              TotalsView(totals: totals),
              const Divider(height: 32),
              if (_qris)
                QrisPanel(
                  total: totals.total,
                  onPaid: _finishQris,
                  onBusyChanged: (busy) {
                    if (_qrisBusy != busy) setState(() => _qrisBusy = busy);
                  },
                )
              else ...[
                Text('Uang diterima', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final amount in CashCalculator.quickAmounts(
                      totals.total,
                    ))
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
            ],
          ),
        ),
      ),
    );
  }
}
