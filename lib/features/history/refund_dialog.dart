import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/errors/app_exception.dart';
import '../../core/ids.dart';
import '../../core/money/rupiah.dart';
import '../../data/db/app_database.dart';

/// Refund penuh sebuah order. Wajib alasan dan PIN manajer (FR-25); PIN diperiksa server, jadi butuh koneksi
/// dan order harus sudah tersinkron. Mengembalikan true bila refund berhasil.
Future<bool> showRefundDialog(BuildContext context, Order order) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => RefundDialog(order: order),
  );
  return ok ?? false;
}

class RefundDialog extends ConsumerStatefulWidget {
  const RefundDialog({super.key, required this.order});
  final Order order;

  @override
  ConsumerState<RefundDialog> createState() => _RefundDialogState();
}

class _RefundDialogState extends ConsumerState<RefundDialog> {
  final _pin = TextEditingController();
  final _reason = TextEditingController();
  List<StaffMember> _approvers = const [];
  String? _approverId;
  // Satu kunci per aksi refund. Diulang karena timeout = respons pertama diputar ulang (tidak refund dua kali).
  String _key = newId();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    ref.read(sessionRepositoryProvider).approvers().then((list) {
      if (!mounted) return;
      setState(() {
        _approvers = list;
        _approverId = list.isEmpty ? null : list.first.id;
      });
    });
  }

  @override
  void dispose() {
    _pin.dispose();
    _reason.dispose();
    super.dispose();
  }

  bool get _valid =>
      _approverId != null &&
      RegExp(r'^\d{4,6}$').hasMatch(_pin.text) &&
      _reason.text.trim().isNotEmpty;

  Future<void> _submit() async {
    if (!_valid || _busy) return;
    final orders = ref.read(orderRepositoryProvider);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (await orders.isPendingSync(widget.order.id)) {
        ref.read(pushControllerProvider.notifier).kick();
        setState(
          () => _error = 'Transaksi ini belum terkirim ke server. Tunggu sinkron selesai lalu coba lagi.',
        );
        return;
      }
      // Query langsung (bukan nilai stream) supaya shift aktif tidak bisa terlewat; shiftId menentukan kas shift mana yang berkurang.
      final shift = await ref.read(shiftRepositoryProvider).openShift();
      final result = await ref
          .read(paymentsApiProvider)
          .refundOrder(
            orderId: widget.order.id,
            approverId: _approverId!,
            pin: _pin.text,
            reason: _reason.text.trim(),
            shiftId: shift?.id,
            idempotencyKey: _key,
          );
      await orders.recordRefund(
        refundId: result.id,
        orderId: widget.order.id,
        shiftId: shift?.id,
        amount: result.amount,
        cashAmount: result.cashAmount,
        reason: _reason.text.trim(),
        approvedById: _approverId!,
      );
      if (mounted) Navigator.pop(context, true);
    } on AppException catch (e) {
      // Kegagalan pasti (PIN salah, sudah di-refund, ...) = percobaan baru berikutnya butuh kunci baru,
      // karena server menyimpan jawaban 4xx per kunci. Jaringan/5xx memakai kunci yang sama.
      if (!e.isNetwork && (e.statusCode ?? 0) < 500 && e.statusCode != 409) {
        _key = newId();
      }
      if (e.code == 'ORDER_NOT_REFUNDABLE') {
        // Server sudah mencatat refund (mis. dari perangkat lain): selaraskan tampilan lokal.
        await orders.recordRefund(
          refundId: newId(),
          orderId: widget.order.id,
          shiftId: null,
          amount: widget.order.total,
          cashAmount: 0,
          reason: 'Sudah di-refund (disinkronkan)',
          approvedById: _approverId ?? '',
        );
      }
      if (mounted) {
        setState(() {
          _error = e.isNetwork
              ? 'Refund butuh koneksi internet. Periksa jaringan lalu coba lagi.'
              : e.code == 'NOT_FOUND'
              ? 'Transaksi belum ada di server. Tunggu sinkron selesai lalu coba lagi.'
              : e.userMessage;
          if (e.code == 'APPROVAL_INVALID') _pin.clear();
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text('Refund ${widget.order.receiptNo}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Uang ${formatRupiah(widget.order.total)} dikembalikan ke pelanggan dan stok dikembalikan. '
              'Tidak bisa dibatalkan.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            if (_approvers.isEmpty)
              Text(
                'Tidak ada manajer yang bisa menyetujui di outlet ini.',
                key: const Key('refund_no_approver'),
                style: TextStyle(color: theme.colorScheme.error),
              )
            else
              DropdownButtonFormField<String>(
                key: const Key('refund_approver'),
                initialValue: _approverId,
                decoration: const InputDecoration(labelText: 'Disetujui oleh'),
                items: [
                  for (final a in _approvers)
                    DropdownMenuItem(value: a.id, child: Text(a.name)),
                ],
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _approverId = v),
              ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('refund_pin'),
              controller: _pin,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'PIN manajer',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('refund_reason'),
              controller: _reason,
              maxLength: 300,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Alasan'),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  key: const Key('refund_error'),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('refund_submit'),
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.error,
          ),
          onPressed: _valid && !_busy ? _submit : null,
          child: _busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Refund'),
        ),
      ],
    );
  }
}
