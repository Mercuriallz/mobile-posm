import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/errors/app_exception.dart';
import '../../core/ids.dart';
import 'receipt_text.dart';

/// Kirim struk digital. Nomor HP: WhatsApp di perangkat dibuka lewat wa.me dengan teks struk dari data lokal.
/// Email: lewat server, jadi butuh koneksi dan order harus sudah sampai di server (bila masih antre di outbox,
/// dialog memicu pengiriman dan menunggu sebentar).
Future<void> showSendReceiptDialog(
  BuildContext context, {
  required String orderId,
  required String receiptNo,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => SendReceiptDialog(orderId: orderId, receiptNo: receiptNo),
  );
}

class SendReceiptDialog extends ConsumerStatefulWidget {
  const SendReceiptDialog({
    super.key,
    required this.orderId,
    required this.receiptNo,
    this.syncWait = const Duration(seconds: 8),
  });

  final String orderId;
  final String receiptNo;

  /// Batas menunggu order tersinkron sebelum menyerah dengan pesan jelas.
  final Duration syncWait;

  @override
  ConsumerState<SendReceiptDialog> createState() => _SendReceiptDialogState();
}

class _SendReceiptDialogState extends ConsumerState<SendReceiptDialog> {
  final _target = TextEditingController();
  // Satu kunci per aksi: mengulang karena timeout memutar ulang respons pertama, tidak mengirim dua pesan.
  String _key = newId();
  bool _busy = false;
  String? _error;
  String? _doneMessage;

  @override
  void dispose() {
    _target.dispose();
    super.dispose();
  }

  Future<bool> _waitSynced() async {
    final repo = ref.read(orderRepositoryProvider);
    if (!await repo.isPendingSync(widget.orderId)) return true;
    ref.read(pushControllerProvider.notifier).kick();
    // Dihitung per iterasi (bukan jam dinding) supaya deterministik di tes.
    const step = Duration(milliseconds: 400);
    final rounds = (widget.syncWait.inMilliseconds / step.inMilliseconds)
        .ceil();
    for (var i = 0; i < rounds; i++) {
      await Future<void>.delayed(step);
      if (!await repo.isPendingSync(widget.orderId)) return true;
    }
    return false;
  }

  Future<void> _openWhatsapp(String number) async {
    final repo = ref.read(orderRepositoryProvider);
    final order = await repo.findOrder(widget.orderId);
    final outlet = await ref
        .read(sessionRepositoryProvider)
        .watchActiveOutlet()
        .first;
    var opened = false;
    if (order != null) {
      final text = receiptText(
        outletName: outlet?.name ?? '',
        order: order,
        items: await repo.itemsOf(order.id),
        payments: await repo.paymentsOf(order.id),
        refunded: await repo.isRefunded(order.id),
      );
      try {
        opened = await ref.read(externalLauncherProvider)(
          whatsappUri(number, text),
        );
      } on Exception {
        opened = false;
      }
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (opened) {
        _doneMessage = 'WhatsApp dibuka untuk +$number. Tekan kirim di sana.';
      } else {
        _error = 'Tidak bisa membuka WhatsApp.';
      }
    });
  }

  Future<void> _send() async {
    final target = _target.text.trim();
    if (target.isEmpty || _busy) return;
    final number = whatsappNumber(target);
    if (number == null && !target.contains('@')) {
      setState(() => _error = 'Masukkan email atau nomor HP yang valid.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    if (number != null) return _openWhatsapp(number);
    try {
      if (!await _waitSynced()) {
        if (mounted) {
          setState(
            () => _error = 'Transaksi belum terkirim ke server. Pastikan online, lalu coba lagi.',
          );
        }
        return;
      }
      final r = await ref
          .read(paymentsApiProvider)
          .sendReceipt(
            orderId: widget.orderId,
            target: target,
            idempotencyKey: _key,
          );
      if (mounted) {
        setState(() => _doneMessage = 'Struk dikirim ke ${r.target}.');
      }
    } on AppException catch (e) {
      // Kegagalan pasti (validasi, dll.) = aksi baru berikutnya; kegagalan jaringan memakai kunci yang sama.
      if (!e.isNetwork && (e.statusCode ?? 0) < 500) _key = newId();
      if (mounted) {
        setState(
          () => _error = e.code == 'VALIDATION_FAILED'
              ? 'Masukkan email atau nomor HP yang valid.'
              : e.userMessage,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = _doneMessage;
    return AlertDialog(
      title: Text('Kirim struk ${widget.receiptNo}'),
      content: done != null
          ? Text(done, key: const Key('receipt_sent'))
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  key: const Key('receipt_target'),
                  controller: _target,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Nomor WhatsApp atau email',
                    hintText: '0812… atau nama@email.com',
                  ),
                  onSubmitted: (_) => _send(),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _error!,
                      key: const Key('receipt_error'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(done != null ? 'Tutup' : 'Batal'),
        ),
        if (done == null)
          FilledButton(
            key: const Key('receipt_send'),
            onPressed: _busy ? null : _send,
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Kirim'),
          ),
      ],
    );
  }
}
