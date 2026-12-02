import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/data/db/app_database.dart';
import 'package:mobile_pos/data/repositories/order_repository.dart';
import 'package:mobile_pos/data/repositories/outbox_repository.dart';
import 'package:mobile_pos/data/repositories/shift_repository.dart';
import 'package:mobile_pos/domain/completed_order.dart';
import 'package:mobile_pos/domain/shift_summary.dart';
import 'package:mobile_pos/domain/transaction_calculator.dart';

void main() {
  late AppDatabase db;
  late OutboxRepository outbox;
  var n = 0;
  String gen() => 'id-${n++}';

  setUp(() {
    n = 0;
    db = AppDatabase.forTesting(NativeDatabase.memory());
    outbox = OutboxRepository(db);
  });
  tearDown(() => db.close());

  final calc = TransactionCalculator.calculate(
    const CalcInput(lines: [CalcLine(unitPrice: 5000, qty: 2)], taxBps: 1100),
  ); // total 11.100
  const lines = [
    OrderLineInput(
      id: 'line',
      productId: 'p',
      name: 'Air',
      unitPrice: 5000,
      qty: 2,
    ),
  ];

  Future<CompletedOrder> pay(
    OrderRepository repo, {
    int cash = 20000,
    String? shiftId = 's',
  }) => repo.createCashOrder(
    lines: lines,
    calc: calc,
    cashReceived: cash,
    cashierId: 'u',
    shiftId: shiftId,
    outletCode: 'KEDA',
    deviceId: 'dev',
    deviceCode: 'D1',
  );

  test('nomor struk berurutan per perangkat, tanpa bolong; order + outbox satu transaksi', () async {
    final repo = OrderRepository(db, outbox);
    final a = await pay(repo);
    final lines2 = [
      const OrderLineInput(
        id: 'line2',
        productId: 'p',
        name: 'Air',
        unitPrice: 5000,
        qty: 2,
      ),
    ];
    final b = await repo.createCashOrder(
      lines: lines2,
      calc: calc,
      cashReceived: 11100,
      cashierId: 'u',
      shiftId: 's',
      outletCode: 'KEDA',
      deviceId: 'dev',
      deviceCode: 'D1',
    );
    expect([a.receiptNo, b.receiptNo], ['KEDA-D1-0001', 'KEDA-D1-0002']);
    expect(await db.select(db.orders).get(), hasLength(2));
    expect(await db.select(db.payments).get(), hasLength(2));
    final q = await outbox.nextBatch();
    expect(q.map((e) => e.event.type), ['order.completed', 'order.completed']);
    expect(q.first.event.payload['receiptNo'], 'KEDA-D1-0001');
    expect(q.first.event.payload['total'], 11100);
    // Perangkat lain punya urutan sendiri.
    final other = await repo.createCashOrder(
      lines: [
        const OrderLineInput(
          id: 'x',
          productId: 'p',
          name: 'Air',
          unitPrice: 5000,
          qty: 2,
        ),
      ],
      calc: calc,
      cashReceived: 11100,
      cashierId: 'u',
      shiftId: 's',
      outletCode: 'KEDA',
      deviceId: 'dev2',
      deviceCode: 'D2',
    );
    expect(other.receiptNo, 'KEDA-D2-0001');
  });

  test('gagal di tengah transaksi: tidak ada order, tidak ada outbox, nomor TIDAK terpakai', () async {
    // Event dengan id 'dup' sudah ada di outbox -> enqueue (langkah TERAKHIR) gagal setelah counter naik
    // dan order + pembayaran sudah ditulis; semuanya harus di-rollback.
    await outbox.enqueue(
      id: 'dup',
      type: 'shift.opened',
      payload: {},
      occurredAt: DateTime.utc(2026),
    );
    final repo = OrderRepository(db, outbox, idGenerator: () => 'dup');
    await expectLater(pay(repo), throwsA(anything));
    expect(await db.select(db.orders).get(), isEmpty);
    expect(await outbox.pendingCount(), 1); // hanya baris 'dup' awal
    final counter = await (db.select(
      db.kvEntries,
    )..where((t) => t.key.equals('receipt_seq_dev'))).getSingleOrNull();
    expect(counter, isNull);

    final ok = OrderRepository(db, outbox);
    expect((await pay(ok)).receiptNo, 'KEDA-D1-0001');
  });

  test(
    'uang kurang: tidak menyimpan apa pun dan nomor tidak terpakai',
    () async {
      final repo = OrderRepository(db, outbox);
      await expectLater(pay(repo, cash: 100), throwsStateError);
      expect(await db.select(db.orders).get(), isEmpty);
      expect((await pay(repo)).receiptNo, 'KEDA-D1-0001');
    },
  );

  group('shift', () {
    test('buka -> jual -> kas masuk/keluar -> tutup: ringkasan lokal & event outbox', () async {
      final shifts = ShiftRepository(db, outbox, idGenerator: gen);
      final orders = OrderRepository(db, outbox, idGenerator: gen);
      final s = await shifts.open(openingCash: 100000, userId: 'u');
      await expectLater(
        shifts.open(openingCash: 1, userId: 'u'),
        throwsStateError,
      );

      await pay(orders, cash: 20000, shiftId: s.id); // tunai 11.100
      await shifts.addMovement(
        shiftId: s.id,
        userId: 'u',
        isIn: true,
        amount: 5000,
        reason: 'Tambah receh',
      );
      await shifts.addMovement(
        shiftId: s.id,
        userId: 'u',
        isIn: false,
        amount: 3000,
        reason: 'Beli es batu',
      );
      await expectLater(
        shifts.addMovement(
          shiftId: s.id,
          userId: 'u',
          isIn: false,
          amount: 3000,
          reason: '  ',
        ),
        throwsArgumentError,
      );

      final live = await shifts.summary(s.id);
      expect(live.cashSales, 11100);
      expect(live.expectedCash, 100000 + 11100 + 5000 - 3000);
      expect(live.difference, isNull);

      final closed = await shifts.close(
        shiftId: s.id,
        userId: 'u',
        countedCash: 112000,
        note: 'aman',
      );
      expect(closed.expectedCash, 113100);
      expect(closed.difference, 112000 - 113100);
      expect(await shifts.openShift(), isNull);
      await expectLater(
        shifts.close(shiftId: s.id, userId: 'u', countedCash: 1),
        throwsStateError,
      );

      final types = (await outbox.nextBatch())
          .map((e) => e.event.type)
          .toList();
      expect(types, [
        'shift.opened',
        'order.completed',
        'cash.moved',
        'cash.moved',
        'shift.closed',
      ]);
      final all = await outbox.nextBatch();
      final close = all.last.event.payload;
      expect(close['closingCash'], 112000);
      expect(close['note'], 'aman');
      expect(all[2].event.payload, containsPair('type', 'IN'));
      expect(all[3].event.payload, containsPair('type', 'OUT'));
      expect(all.first.event.payload['openingCash'], 100000);
      // Payload valid JSON round-trip.
      expect(
        jsonDecode(jsonEncode(all.map((e) => e.event.toJson()).toList())),
        isA<List<dynamic>>(),
      );
    });
  });

  group('ShiftSummary.compute', () {
    test(
      'penjualan non-tunai tidak masuk kas; selisih = hitungan - seharusnya',
      () {
        final s = ShiftSummary.compute(
          openingCash: 100000,
          orders: [
            (total: 20000, payments: [(method: 'CASH', amount: 20000)]),
            (total: 20000, payments: [(method: 'QRIS', amount: 20000)]),
          ],
          movements: [(type: 'IN', amount: 5000), (type: 'OUT', amount: 3000)],
          countedCash: 121000,
        );
        // Sama dengan contoh sync.e2e-spec: expected 122000, difference -1000.
        expect(s.cashSales, 20000);
        expect(s.expectedCash, 122000);
        expect(s.difference, -1000);
        expect(s.totalSales, 40000);
        expect(s.orderCount, 2);
      },
    );
  });
}
