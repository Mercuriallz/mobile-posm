import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../app/providers.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../core/ids.dart';
import '../../core/money/rupiah.dart';
import '../../data/api/payment_dtos.dart';

enum QrisPhase { idle, creating, waiting, saving, expired }

/// Pembayaran QRIS dinamis: buat tagihan di server, tampilkan QR, polling status tiap 2,5 detik.
///
/// Aturan uang yang dijaga di sini:
/// - Id tagihan dibuat sekali per percobaan dan dipakai ulang saat mengulang pembuatan (server idempoten menurut id),
///   jadi jaringan putus di tengah tidak melahirkan dua tagihan.
/// - Begitu server menyatakan PAID, [onPaid] dipanggil. Bila penyimpanan order gagal, id tagihan TETAP dipegang dan
///   tombol "Simpan ulang" mencoba lagi. Pembayaran yang sudah lunas tidak boleh hilang hanya karena penyimpanan gagal.
class QrisPanel extends ConsumerStatefulWidget {
  const QrisPanel({
    super.key,
    required this.total,
    required this.onPaid,
    required this.onBusyChanged,
    this.pollInterval = const Duration(milliseconds: 2500),
  });

  final int total;

  /// Menyimpan order dengan tagihan [qrisIntentId] yang sudah PAID. Melempar bila gagal.
  final Future<void> Function(String qrisIntentId) onPaid;

  /// true selama ada tagihan aktif/penyimpanan berjalan: sheet tidak boleh ditutup begitu saja.
  final ValueChanged<bool> onBusyChanged;
  final Duration pollInterval;

  @override
  ConsumerState<QrisPanel> createState() => _QrisPanelState();
}

class _QrisPanelState extends ConsumerState<QrisPanel> {
  QrisPhase _phase = QrisPhase.idle;
  String? _intentId;
  QrisIntentDto? _intent;
  String? _error;
  String? _paidIntentId;
  Timer? _timer;
  bool _polling = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _set(QrisPhase p, {String? error}) {
    if (!mounted) return;
    setState(() {
      _phase = p;
      _error = error;
    });
    widget.onBusyChanged(
      p == QrisPhase.creating ||
          p == QrisPhase.waiting ||
          p == QrisPhase.saving,
    );
  }

  Future<void> _start() async {
    final session = await ref.read(sessionProvider.future);
    final outletId = session.outletId;
    if (outletId == null) {
      _set(QrisPhase.idle, error: 'Perangkat belum aktif. Masuk ulang.');
      return;
    }
    // Id baru hanya untuk percobaan baru; mengulang pembuatan yang gagal memakai id yang sama.
    _intentId ??= newId();
    _set(QrisPhase.creating);
    try {
      final intent = await ref
          .read(paymentsApiProvider)
          .createQris(id: _intentId!, outletId: outletId, amount: widget.total);
      if (!mounted) return;
      _intent = intent;
      _set(QrisPhase.waiting);
      _timer?.cancel();
      _timer = Timer.periodic(widget.pollInterval, (_) => _poll());
      if (intent.status == QrisStatus.paid) unawaited(_poll());
    } on AppException catch (e) {
      _set(
        QrisPhase.idle,
        error: e.isNetwork
            ? 'QRIS butuh koneksi internet. Periksa jaringan lalu coba lagi, atau bayar tunai.'
            : e.userMessage,
      );
    }
  }

  Future<void> _poll() async {
    final id = _intentId;
    if (_polling || id == null || _phase != QrisPhase.waiting) return;
    _polling = true;
    try {
      final s = await ref.read(paymentsApiProvider).qrisStatus(id);
      if (!mounted || _phase != QrisPhase.waiting) return;
      switch (s.status) {
        case QrisStatus.paid:
          _timer?.cancel();
          _paidIntentId = id;
          await _save();
        case QrisStatus.expired:
          _timer?.cancel();
          _set(QrisPhase.expired);
        case QrisStatus.pending:
          if (_error != null && mounted) setState(() => _error = null);
      }
    } on AppException catch (e) {
      // Jaringan sempat putus: tetap menunggu dan coba lagi di tik berikutnya.
      if (mounted && e.isNetwork) {
        setState(() => _error = 'Menunggu koneksi untuk memeriksa pembayaran…');
      }
    } finally {
      _polling = false;
    }
  }

  Future<void> _save() async {
    final id = _paidIntentId;
    if (id == null) return;
    _set(QrisPhase.saving);
    try {
      await widget.onPaid(id);
      // Sheet ditutup oleh pemanggil setelah order tersimpan.
    } on Object catch (e) {
      // Sudah lunas tapi order belum tersimpan: pertahankan id, biarkan kasir mencoba lagi.
      if (mounted) {
        setState(() {
          _phase = QrisPhase.saving;
          _error =
              'Pembayaran sudah diterima, tetapi transaksi gagal disimpan: $e';
        });
      }
    }
  }

  void _newAttempt() {
    _timer?.cancel();
    _intentId = null;
    _intent = null;
    _paidIntentId = null;
    _set(QrisPhase.idle);
  }

  Future<void> _simulate() async {
    final id = _intentId;
    if (id == null) return;
    try {
      await ref.read(paymentsApiProvider).sandboxPay(id);
      await _poll();
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.userMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDev = ref.watch(appConfigProvider).flavor == Flavor.dev;
    final saving = _phase == QrisPhase.saving;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_phase == QrisPhase.idle || _phase == QrisPhase.creating) ...[
          Text(
            'Pelanggan memindai QR dari aplikasi bank atau e-wallet. '
            'Butuh koneksi internet.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('qris_create'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            onPressed: _phase == QrisPhase.creating ? null : _start,
            icon: _phase == QrisPhase.creating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.qr_code_2),
            label: Text('Tampilkan QRIS ${formatRupiah(widget.total)}'),
          ),
        ],
        if (_phase == QrisPhase.waiting && _intent != null) ...[
          Center(
            child: Container(
              key: const Key('qris_qr'),
              padding: const EdgeInsets.all(12),
              color: Colors.white,
              child: QrImageView(
                data: _intent!.qrString,
                size: 240,
                backgroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Menunggu pembayaran ${formatRupiah(widget.total)}…',
            key: const Key('qris_waiting'),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Jangan tutup layar ini sebelum pembayaran selesai.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          if (isDev)
            TextButton(
              key: const Key('qris_simulate'),
              onPressed: _simulate,
              child: const Text('Simulasi bayar (dev)'),
            ),
          TextButton(
            key: const Key('qris_cancel'),
            onPressed: _newAttempt,
            child: const Text('Batalkan QRIS'),
          ),
        ],
        if (saving) ...[
          const Center(child: CircularProgressIndicator()),
          const SizedBox(height: 12),
          Text(
            _error == null ? 'Pembayaran diterima. Menyimpan transaksi…' : '',
            key: const Key('qris_saving'),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          if (_error != null)
            FilledButton(
              key: const Key('qris_retry_save'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: _save,
              child: const Text('Simpan ulang'),
            ),
        ],
        if (_phase == QrisPhase.expired) ...[
          Text(
            'QR kedaluwarsa sebelum dibayar.',
            key: const Key('qris_expired'),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('qris_new'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            onPressed: _newAttempt,
            child: const Text('Buat QR baru'),
          ),
        ],
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error!,
              key: const Key('qris_error'),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
      ],
    );
  }
}
