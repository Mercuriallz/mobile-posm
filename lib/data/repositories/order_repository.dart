import 'package:drift/drift.dart';

import '../../core/ids.dart';
import '../../domain/completed_order.dart';
import '../../domain/transaction_calculator.dart';
import '../db/app_database.dart';
import 'outbox_repository.dart';

class OrderRepository {
  OrderRepository(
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

  static String receiptCounterKey(String deviceId) => 'receipt_seq_$deviceId';

  /// Buat order tunai: nomor struk, baris order, pembayaran, dan event outbox
  /// ditulis dalam SATU transaksi database. Gagal di tengah = tidak ada yang tersimpan
  /// (urutan nomor struk tidak bolong), dan penutupan paksa tidak bisa menghasilkan order tanpa event.
  Future<CompletedOrder> createCashOrder({
    required List<OrderLineInput> lines,
    required CalcResult calc,
    required int cashReceived,
    required String cashierId,
    required String? shiftId,
    required String outletCode,
    required String deviceId,
    required String deviceCode,
    String? note,
  }) {
    return _db.transaction(() async {
      final key = receiptCounterKey(deviceId);
      final row = await (_db.select(
        _db.kvEntries,
      )..where((t) => t.key.equals(key))).getSingleOrNull();
      final seq = (int.tryParse(row?.value ?? '') ?? 0) + 1;
      await _db
          .into(_db.kvEntries)
          .insertOnConflictUpdate(
            KvEntriesCompanion.insert(key: key, value: seq.toString()),
          );

      final now = _clock();
      final order = CompletedOrder.cash(
        orderId: _newId(),
        paymentId: _newId(),
        receiptNo: formatReceiptNo(
          outletCode: outletCode,
          deviceCode: deviceCode,
          sequence: seq,
        ),
        shiftId: shiftId,
        cashierId: cashierId,
        occurredAt: now,
        lines: lines,
        calc: calc,
        cashReceived: cashReceived,
        note: note,
      );
      await _insert(order);
      await _outbox.enqueue(
        id: _newId(),
        type: 'order.completed',
        payload: order.toPayload(),
        occurredAt: now,
      );
      return order;
    });
  }

  Future<void> _insert(CompletedOrder o) async {
    await _db
        .into(_db.orders)
        .insert(
          OrdersCompanion.insert(
            id: o.orderId,
            receiptNo: o.receiptNo,
            shiftId: Value(o.shiftId),
            cashierId: o.cashierId,
            subtotal: o.subtotal,
            discountTotal: o.discountTotal,
            serviceTotal: o.serviceTotal,
            taxTotal: o.taxTotal,
            taxInclusive: o.taxInclusive,
            roundingTotal: o.roundingTotal,
            total: o.total,
            note: Value(o.note),
            completedAt: o.occurredAt,
          ),
        );
    for (final it in o.items) {
      await _db
          .into(_db.orderItems)
          .insert(
            OrderItemsCompanion.insert(
              id: it.input.id,
              orderId: o.orderId,
              productId: it.input.productId,
              variantId: Value(it.input.variantId),
              name: it.input.name,
              variantName: Value(it.input.variantName),
              unitPrice: it.input.unitPrice,
              qty: it.input.qty,
              discount: it.discount,
              lineTotal: it.lineTotal,
              note: Value(it.input.note.isEmpty ? null : it.input.note),
            ),
          );
      for (final m in it.input.modifiers) {
        await _db
            .into(_db.orderItemModifiers)
            .insert(
              OrderItemModifiersCompanion.insert(
                orderItemId: it.input.id,
                optionId: Value(m.optionId),
                name: m.name,
                priceDelta: m.priceDelta,
              ),
            );
      }
    }
    for (final p in o.payments) {
      await _db
          .into(_db.payments)
          .insert(
            PaymentsCompanion.insert(
              id: p.id,
              orderId: o.orderId,
              method: p.method,
              amount: p.amount,
              cashReceived: Value(p.cashReceived),
              changeGiven: Value(p.changeGiven),
            ),
          );
    }
  }

  Stream<List<Order>> watchOrdersForShift(String shiftId) =>
      (_db.select(_db.orders)
            ..where((t) => t.shiftId.equals(shiftId))
            ..orderBy([(t) => OrderingTerm.desc(t.completedAt)]))
          .watch();

  Future<int> countOrders() async {
    final c = _db.orders.id.count();
    final row = await (_db.selectOnly(_db.orders)..addColumns([c])).getSingle();
    return row.read(c) ?? 0;
  }
}
