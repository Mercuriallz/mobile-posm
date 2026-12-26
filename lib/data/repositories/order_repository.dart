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
  }) => _createOrder(
    deviceId: deviceId,
    build: (orderId, paymentId, receiptNo, now) => CompletedOrder.cash(
      orderId: orderId,
      paymentId: paymentId,
      receiptNo: receiptNo,
      shiftId: shiftId,
      cashierId: cashierId,
      occurredAt: now,
      lines: lines,
      calc: calc,
      cashReceived: cashReceived,
      note: note,
    ),
    outletCode: outletCode,
    deviceCode: deviceCode,
  );

  /// Buat order yang dibayar QRIS. [qrisIntentId] HARUS tagihan yang sudah PAID di server
  /// (server menolak event dengan tagihan belum lunas, nominal beda, atau yang sudah dipakai order lain).
  /// Seperti order tunai: nomor struk, baris, pembayaran, dan event outbox dalam satu transaksi.
  Future<CompletedOrder> createQrisOrder({
    required List<OrderLineInput> lines,
    required CalcResult calc,
    required String qrisIntentId,
    required String cashierId,
    required String? shiftId,
    required String outletCode,
    required String deviceId,
    required String deviceCode,
    String? note,
  }) => _createOrder(
    deviceId: deviceId,
    build: (orderId, paymentId, receiptNo, now) => CompletedOrder.qris(
      orderId: orderId,
      paymentId: paymentId,
      receiptNo: receiptNo,
      shiftId: shiftId,
      cashierId: cashierId,
      occurredAt: now,
      lines: lines,
      calc: calc,
      qrisIntentId: qrisIntentId,
      note: note,
    ),
    outletCode: outletCode,
    deviceCode: deviceCode,
  );

  /// Satu transaksi: nomor struk berikutnya + order + event outbox.
  Future<CompletedOrder> _createOrder({
    required String deviceId,
    required String outletCode,
    required String deviceCode,
    required CompletedOrder Function(
      String orderId,
      String paymentId,
      String receiptNo,
      DateTime now,
    )
    build,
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
      final order = build(
        _newId(),
        _newId(),
        formatReceiptNo(
          outletCode: outletCode,
          deviceCode: deviceCode,
          sequence: seq,
        ),
        now,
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
              qrisIntentId: Value(p.qrisIntentId),
              reference: Value(p.reference),
            ),
          );
    }
  }

  Stream<List<Order>> watchOrdersForShift(String shiftId) =>
      (_db.select(_db.orders)
            ..where((t) => t.shiftId.equals(shiftId))
            ..orderBy([(t) => OrderingTerm.desc(t.completedAt)]))
          .watch();

  Future<Order?> findOrder(String orderId) => (_db.select(
    _db.orders,
  )..where((t) => t.id.equals(orderId))).getSingleOrNull();

  /// Baris order beserta modifiernya (untuk teks struk).
  Future<List<(OrderItem, List<OrderItemModifier>)>> itemsOf(
    String orderId,
  ) async {
    final items = await (_db.select(
      _db.orderItems,
    )..where((t) => t.orderId.equals(orderId))).get();
    final mods = await (_db.select(
      _db.orderItemModifiers,
    )..where((t) => t.orderItemId.isIn(items.map((i) => i.id)))).get();
    return [
      for (final i in items)
        (i, mods.where((m) => m.orderItemId == i.id).toList()),
    ];
  }

  Future<List<Payment>> paymentsOf(String orderId) =>
      (_db.select(_db.payments)..where((t) => t.orderId.equals(orderId))).get();

  /// Uang tunai yang masuk laci dari order ini (jumlah pembayaran CASH, tanpa kembalian).
  Future<int> cashPaidOf(String orderId) async =>
      (await paymentsOf(orderId))
          .where((p) => p.method == 'CASH')
          .fold<int>(0, (s, p) => s + p.amount);

  /// Id order yang sudah di-refund (untuk menandai daftar riwayat).
  Stream<Set<String>> watchRefundedOrderIds() => _db
      .select(_db.refunds)
      .watch()
      .map((rows) => {for (final r in rows) r.orderId});

  Future<bool> isRefunded(String orderId) async =>
      await (_db.select(
        _db.refunds,
      )..where((t) => t.orderId.equals(orderId))).getSingleOrNull() !=
      null;

  /// True bila event `order.completed` order ini masih menunggu dikirim (belum ada di server).
  /// Refund dan kirim struk butuh order sudah tersinkron, jadi UI memakai ini untuk memberi pesan yang jelas.
  Future<bool> isPendingSync(String orderId) async {
    final rows =
        await (_db.select(_db.outbox)..where(
              (t) =>
                  t.type.equals('order.completed') &
                  t.payload.like('%$orderId%'),
            ))
            .get();
    return rows.any((r) => r.payload.contains('"orderId":"$orderId"'));
  }

  /// Catat refund yang sudah diterima server, supaya riwayat dan kas shift ikut berubah.
  /// [shiftId] = shift aktif saat uang dikembalikan. Idempoten per order (refund penuh, satu kali).
  Future<void> recordRefund({
    required String refundId,
    required String orderId,
    required String? shiftId,
    required int amount,
    required int cashAmount,
    required String reason,
    required String approvedById,
  }) async {
    await _db
        .into(_db.refunds)
        .insert(
          RefundsCompanion.insert(
            id: refundId,
            orderId: orderId,
            shiftId: Value(shiftId),
            amount: amount,
            cashAmount: cashAmount,
            reason: reason,
            approvedById: approvedById,
            refundedAt: _clock(),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  Future<int> countOrders() async {
    final c = _db.orders.id.count();
    final row = await (_db.selectOnly(_db.orders)..addColumns([c])).getSingle();
    return row.read(c) ?? 0;
  }
}
