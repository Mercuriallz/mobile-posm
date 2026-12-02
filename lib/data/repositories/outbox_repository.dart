import 'dart:convert';

import 'package:drift/drift.dart';

import '../api/sync_dtos.dart';
import '../db/app_database.dart';

/// Antrean event keluar (outbox) + karantina lokal untuk event yang ditolak server.
class OutboxRepository {
  OutboxRepository(this._db);
  final AppDatabase _db;

  /// Tambah event. Panggil DI DALAM transaksi yang sama dengan penulisan datanya.
  Future<void> enqueue({
    required String id,
    required String type,
    required Map<String, dynamic> payload,
    required DateTime occurredAt,
  }) {
    return _db
        .into(_db.outbox)
        .insert(
          OutboxCompanion.insert(
            id: id,
            type: type,
            payload: jsonEncode(payload),
            occurredAt: occurredAt.toUtc().toIso8601String(),
          ),
        );
  }

  /// Batch FIFO (urut `seq`), paling banyak [limit] (server membatasi 100).
  Future<List<QueuedEvent>> nextBatch({int limit = 100}) async {
    final rows =
        await (_db.select(_db.outbox)
              ..where((t) => t.status.equals('pending'))
              ..orderBy([(t) => OrderingTerm.asc(t.seq)])
              ..limit(limit))
            .get();
    return [for (final r in rows) QueuedEvent(seq: r.seq, event: _toEvent(r))];
  }

  PushEvent _toEvent(OutboxData r) => PushEvent(
    id: r.id,
    type: r.type,
    payload: Map<String, dynamic>.from(jsonDecode(r.payload) as Map),
    occurredAt: r.occurredAt,
  );

  Future<int> pendingCount() async {
    final c = _db.outbox.seq.count();
    final row = await (_db.selectOnly(_db.outbox)..addColumns([c])).getSingle();
    return row.read(c) ?? 0;
  }

  Stream<int> watchPendingCount() {
    final c = _db.outbox.seq.count();
    return (_db.selectOnly(
      _db.outbox,
    )..addColumns([c])).watchSingle().map((r) => r.read(c) ?? 0);
  }

  /// Hapus dari antrean (accepted / already_processed).
  Future<void> remove(List<String> eventIds) =>
      (_db.delete(_db.outbox)..where((t) => t.id.isIn(eventIds))).go();

  /// Tolak: pindahkan ke tabel `rejected_events` lalu hapus dari antrean (satu transaksi).
  Future<void> moveToRejected(
    QueuedEvent q, {
    String? reason,
    String? message,
    required DateTime at,
  }) {
    return _db.transaction(() async {
      await _db
          .into(_db.rejectedEvents)
          .insertOnConflictUpdate(
            RejectedEventsCompanion.insert(
              id: q.event.id,
              type: q.event.type,
              reason: Value(reason),
              message: Value(message),
              payload: jsonEncode(q.event.payload),
              rejectedAt: at,
            ),
          );
      await (_db.delete(
        _db.outbox,
      )..where((t) => t.id.equals(q.event.id))).go();
    });
  }

  /// Gagal kirim (jaringan/5xx/429): tetap di antrean, hitung percobaan.
  Future<void> recordFailure(List<String> eventIds, String error) async {
    await (_db.customUpdate(
      'UPDATE outbox SET attempts = attempts + 1, last_error = ? WHERE id IN (${List.filled(eventIds.length, '?').join(',')})',
      variables: [
        Variable<String>(error),
        for (final id in eventIds) Variable<String>(id),
      ],
      updates: {_db.outbox},
    ));
  }

  Stream<List<RejectedEvent>> watchRejected() => (_db.select(
    _db.rejectedEvents,
  )..orderBy([(t) => OrderingTerm.desc(t.rejectedAt)])).watch();

  Future<List<RejectedEvent>> rejected() =>
      (_db.select(_db.rejectedEvents)).get();
}

class QueuedEvent {
  const QueuedEvent({required this.seq, required this.event});
  final int seq;
  final PushEvent event;
}
