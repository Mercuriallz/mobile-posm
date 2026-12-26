import 'package:drift/drift.dart';

import '../../core/ids.dart';
import '../../domain/shift_summary.dart';
import '../db/app_database.dart';
import 'outbox_repository.dart';

class ShiftRepository {
  ShiftRepository(
    this._db,
    this._outbox, {
    String Function()? idGenerator,
    DateTime Function()? clock,
  }) : _newId = idGenerator ?? newId,
       _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final OutboxRepository _outbox;
  final String Function() _newId;
  final DateTime Function() _clock;

  Stream<Shift?> watchOpenShift() =>
      (_db.select(_db.shifts)
            ..where((t) => t.closedAt.isNull())
            ..orderBy([(t) => OrderingTerm.desc(t.openedAt)])
            ..limit(1))
          .watchSingleOrNull();

  Future<Shift?> openShift() =>
      (_db.select(_db.shifts)
            ..where((t) => t.closedAt.isNull())
            ..orderBy([(t) => OrderingTerm.desc(t.openedAt)])
            ..limit(1))
          .getSingleOrNull();

  /// Buka shift (modal awal tunai) + event `shift.opened`, satu transaksi.
  Future<Shift> open({required int openingCash, required String userId}) async {
    if (openingCash < 0) {
      throw ArgumentError.value(
        openingCash,
        'openingCash',
        'Tidak boleh negatif',
      );
    }
    return _db.transaction(() async {
      if (await openShift() != null) throw StateError('Shift masih terbuka');
      final now = _clock();
      final id = _newId();
      await _db
          .into(_db.shifts)
          .insert(
            ShiftsCompanion.insert(
              id: id,
              openedById: userId,
              openedAt: now,
              openingCash: openingCash,
            ),
          );
      await _outbox.enqueue(
        id: _newId(),
        type: 'shift.opened',
        payload: {
          'shiftId': id,
          'openedById': userId,
          'openedAt': now.toUtc().toIso8601String(),
          'openingCash': openingCash,
        },
        occurredAt: now,
      );
      return (_db.select(
        _db.shifts,
      )..where((t) => t.id.equals(id))).getSingle();
    });
  }

  /// Kas masuk/keluar dengan alasan + event `cash.moved`.
  Future<void> addMovement({
    required String shiftId,
    required String userId,
    required bool isIn,
    required int amount,
    required String reason,
  }) async {
    if (amount < 1) throw ArgumentError.value(amount, 'amount', 'Harus >= 1');
    final r = reason.trim();
    if (r.isEmpty) {
      throw ArgumentError.value(reason, 'reason', 'Alasan wajib diisi');
    }
    return _db.transaction(() async {
      final now = _clock();
      final id = _newId();
      final type = isIn ? 'IN' : 'OUT';
      await _db
          .into(_db.cashMovements)
          .insert(
            CashMovementsCompanion.insert(
              id: id,
              shiftId: shiftId,
              userId: userId,
              type: type,
              amount: amount,
              reason: r,
              occurredAt: now,
            ),
          );
      await _outbox.enqueue(
        id: _newId(),
        type: 'cash.moved',
        payload: {
          'movementId': id,
          'shiftId': shiftId,
          'userId': userId,
          'type': type,
          'amount': amount,
          'reason': r,
          'occurredAt': now.toUtc().toIso8601String(),
        },
        occurredAt: now,
      );
    });
  }

  /// Ringkasan LOKAL (dari order & kas lokal). [countedCash] opsional untuk menghitung selisih.
  Future<ShiftSummary> summary(String shiftId, {int? countedCash}) async {
    final shift = await (_db.select(
      _db.shifts,
    )..where((t) => t.id.equals(shiftId))).getSingle();
    final orders = await (_db.select(
      _db.orders,
    )..where((t) => t.shiftId.equals(shiftId))).get();
    final ids = orders.map((o) => o.id).toList();
    final pays = ids.isEmpty
        ? <Payment>[]
        : await (_db.select(
            _db.payments,
          )..where((p) => p.orderId.isIn(ids))).get();
    final moves = await (_db.select(
      _db.cashMovements,
    )..where((m) => m.shiftId.equals(shiftId))).get();
    final refunds = await (_db.select(
      _db.refunds,
    )..where((r) => r.shiftId.equals(shiftId))).get();
    return ShiftSummary.compute(
      openingCash: shift.openingCash,
      orders: [
        for (final o in orders)
          (
            total: o.total,
            payments: [
              for (final p in pays.where((p) => p.orderId == o.id))
                (method: p.method, amount: p.amount),
            ],
          ),
      ],
      movements: [for (final m in moves) (type: m.type, amount: m.amount)],
      refunds: [
        for (final r in refunds) (amount: r.amount, cashAmount: r.cashAmount),
      ],
      countedCash: countedCash ?? shift.closingCash,
    );
  }

  Stream<ShiftSummary?> watchSummary(String shiftId) {
    final trigger = _db.customSelect(
      // SQL harus unik: drift berbagi satu stream untuk query yang teksnya sama (readsFrom ikut yang pertama).
      'SELECT 1 AS trigger_shift',
      readsFrom: {
        _db.shifts,
        _db.orders,
        _db.payments,
        _db.cashMovements,
        _db.refunds,
      },
    );
    return trigger.watch().asyncMap((_) => summary(shiftId));
  }

  /// Tutup shift: simpan uang hitungan + event `shift.closed`. Mengembalikan ringkasan lokal akhir.
  Future<ShiftSummary> close({
    required String shiftId,
    required String userId,
    required int countedCash,
    String? note,
  }) async {
    if (countedCash < 0) {
      throw ArgumentError.value(
        countedCash,
        'countedCash',
        'Tidak boleh negatif',
      );
    }
    return _db.transaction(() async {
      final shift = await (_db.select(
        _db.shifts,
      )..where((t) => t.id.equals(shiftId))).getSingle();
      if (shift.closedAt != null) throw StateError('Shift sudah ditutup');
      final now = _clock();
      final n = note?.trim();
      await (_db.update(_db.shifts)..where((t) => t.id.equals(shiftId))).write(
        ShiftsCompanion(
          closedAt: Value(now),
          closedById: Value(userId),
          closingCash: Value(countedCash),
          note: Value(n == null || n.isEmpty ? null : n),
        ),
      );
      await _outbox.enqueue(
        id: _newId(),
        type: 'shift.closed',
        payload: {
          'shiftId': shiftId,
          'closedById': userId,
          'closedAt': now.toUtc().toIso8601String(),
          'closingCash': countedCash,
          if (n != null && n.isNotEmpty) 'note': n,
        },
        occurredAt: now,
      );
      return summary(shiftId, countedCash: countedCash);
    });
  }
}
