import 'dart:async';

import '../data/api/endpoints.dart';
import '../data/repositories/session_repository.dart';
import 'master_data_store.dart';

/// Hasil sinkron untuk ditampilkan di Pengaturan.
class SyncReport {
  const SyncReport({
    required this.changes,
    required this.bootstrapped,
    required this.finishedAt,
  });

  /// Jumlah baris perubahan yang diterapkan (pada bootstrap: jumlah baris snapshot).
  final int changes;
  final bool bootstrapped;
  final DateTime finishedAt;
}

/// Sinkron master data: GET /sync/bootstrap bila belum ada kursor, selanjutnya
/// GET /sync/pull?cursor= berhalaman sampai `hasMore == false`. Kursor disimpan di kv lokal
/// dalam transaksi yang sama dengan penerapan data, jadi proses yang terputus aman diulang.
class CatalogSync {
  CatalogSync({
    required this.api,
    required this.store,
    required this.session,
    this.pageSize = 500,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final SyncApi api;
  final MasterDataStore store;
  final SessionRepository session;
  final int pageSize;
  final DateTime Function() _clock;

  Future<SyncReport>? _running;

  /// Hanya satu sinkron berjalan; pemanggil lain menunggu hasil yang sama.
  Future<SyncReport> run() =>
      _running ??= _run().whenComplete(() => _running = null);

  Future<SyncReport> _run() async {
    final outletId = await session.activeOutletId();
    if (outletId == null) throw StateError('Perangkat belum diaktifkan');
    var cursor = await session.syncCursor();
    var applied = 0;
    var bootstrapped = false;
    if (cursor == null) {
      final snap = await api.bootstrap(outletId);
      await store.applyBootstrap(snap);
      applied = snap.byEntity.values.fold(0, (s, l) => s + l.length);
      cursor = snap.cursor;
      bootstrapped = true;
    }
    while (true) {
      final page = await api.pull(
        outletId: outletId,
        cursor: cursor!,
        limit: pageSize,
      );
      if (page.changes.isNotEmpty || page.nextCursor != cursor) {
        await store.applyChanges(page.changes, nextCursor: page.nextCursor);
        applied += page.changes.length;
      }
      cursor = page.nextCursor;
      if (!page.hasMore) break;
    }
    final now = _clock();
    await session.markCatalogSynced(now);
    return SyncReport(
      changes: applied,
      bootstrapped: bootstrapped,
      finishedAt: now,
    );
  }
}
