import 'dart:async';

import '../core/errors/app_exception.dart';
import '../data/api/endpoints.dart';
import '../data/api/sync_dtos.dart';
import '../data/repositories/outbox_repository.dart';

class FlushReport {
  const FlushReport({
    this.accepted = 0,
    this.alreadyProcessed = 0,
    this.rejected = 0,
    this.remaining = 0,
    this.error,
    this.skipped = false,
  });

  final int accepted;
  final int alreadyProcessed;
  final int rejected;

  /// Event yang masih antre setelah flush.
  final int remaining;

  /// Kegagalan yang menghentikan flush (jaringan/5xx/429/lainnya); event tetap di antrean.
  final Object? error;

  /// true bila tidak dikerjakan (perangkat belum aktif / sudah ada flush berjalan).
  final bool skipped;

  int get sent => accepted + alreadyProcessed + rejected;
  bool get ok => error == null && !skipped;
}

/// Mengirim outbox FIFO (batch <= 100) ke POST /sync/push.
/// Aturan: accepted/already_processed -> hapus; rejected -> pindah ke tabel 'ditolak' lalu hapus;
/// error apa pun (jaringan, 5xx, 429, 401, ...) -> event TETAP di antrean dan flush berhenti
/// (urutan FIFO dijaga: event berikutnya tidak boleh mendahului yang gagal).
class OutboxWorker {
  OutboxWorker({
    required this.api,
    required this.outbox,
    required this.deviceId,
    this.batchSize = 100,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final SyncApi api;
  final OutboxRepository outbox;
  final Future<String?> Function() deviceId;
  final int batchSize;
  final DateTime Function() _clock;

  Future<FlushReport>? _running;

  Future<FlushReport> flush() {
    final running = _running;
    if (running != null) return running;
    return _running = _flush().whenComplete(() => _running = null);
  }

  /// Jeda sebelum percobaan ulang ke-[failures]: 5 dtk, 10, 20, ... maksimal 5 menit.
  static Duration backoff(int failures) {
    if (failures <= 0) return Duration.zero;
    final secs = 5 * (1 << (failures - 1).clamp(0, 10));
    return Duration(seconds: secs > 300 ? 300 : secs);
  }

  Future<FlushReport> _flush() async {
    final dev = await deviceId();
    if (dev == null) {
      return FlushReport(skipped: true, remaining: await outbox.pendingCount());
    }
    var accepted = 0, dup = 0, rejected = 0;
    while (true) {
      final batch = await outbox.nextBatch(limit: batchSize);
      if (batch.isEmpty) break;
      final ids = [for (final q in batch) q.event.id];
      final List<PushResult> results;
      try {
        results = await api.push(
          deviceId: dev,
          events: [for (final q in batch) q.event],
        );
      } on AppException catch (e) {
        await outbox.recordFailure(
          ids,
          '${e.code}${e.statusCode != null ? ' ${e.statusCode}' : ''}: ${e.message}',
        );
        return FlushReport(
          accepted: accepted,
          alreadyProcessed: dup,
          rejected: rejected,
          remaining: await outbox.pendingCount(),
          error: e,
        );
      } on Object catch (e) {
        await outbox.recordFailure(ids, e.toString());
        return FlushReport(
          accepted: accepted,
          alreadyProcessed: dup,
          rejected: rejected,
          remaining: await outbox.pendingCount(),
          error: e,
        );
      }
      final done = <String>[];
      for (var i = 0; i < batch.length && i < results.length; i++) {
        final r = results[i];
        switch (r.status) {
          case PushStatus.accepted:
            accepted++;
            done.add(batch[i].event.id);
          case PushStatus.alreadyProcessed:
            dup++;
            done.add(batch[i].event.id);
          case PushStatus.rejected:
            rejected++;
            await outbox.moveToRejected(
              batch[i],
              reason: r.reason,
              message: r.message,
              at: _clock(),
            );
          case PushStatus.unknown:
            // Status tak dikenal: jangan buang event; berhenti agar tidak berputar.
            await outbox.recordFailure([
              batch[i].event.id,
            ], 'Status tidak dikenal dari server');
            if (done.isNotEmpty) await outbox.remove(done);
            return FlushReport(
              accepted: accepted,
              alreadyProcessed: dup,
              rejected: rejected,
              remaining: await outbox.pendingCount(),
              error: StateError('Status push tidak dikenal'),
            );
        }
      }
      if (done.isNotEmpty) await outbox.remove(done);
      if (results.length < batch.length) {
        // Server menjawab lebih sedikit dari yang dikirim: sisanya tetap antre.
        return FlushReport(
          accepted: accepted,
          alreadyProcessed: dup,
          rejected: rejected,
          remaining: await outbox.pendingCount(),
          error: StateError('Respons push tidak lengkap'),
        );
      }
    }
    return FlushReport(
      accepted: accepted,
      alreadyProcessed: dup,
      rejected: rejected,
      remaining: 0,
    );
  }
}
