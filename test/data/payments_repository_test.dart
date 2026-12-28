import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/data/db/app_database.dart';
import 'package:mobile_pos/data/repositories/order_repository.dart';
import 'package:mobile_pos/data/repositories/outbox_repository.dart';
import 'package:mobile_pos/data/repositories/session_repository.dart';
import 'package:mobile_pos/data/repositories/shift_repository.dart';
import 'package:mobile_pos/domain/completed_order.dart';
import 'package:mobile_pos/domain/transaction_calculator.dart';

void main() {
  late AppDatabase db;
  late OutboxRepository outbox;
  late OrderRepository orders;
  late ShiftRepository shifts;
  var n = 0;
  String gen() => 'id-${n++}';

  setUp(() {
    n = 0;
    db = AppDatabase.forTesting(NativeDatabase.memory());
    outbox = OutboxRepository(db);
    orders = OrderRepository(db, outbox, idGenerator: gen);
    shifts = ShiftRepository(db, outbox, idGenerator: gen);
  });
  tearDown(() => db.close());

  final calc = TransactionCalculator.calculate(
    const CalcInput(lines: [CalcLine(unitPrice: 5000, qty: 2)], taxBps: 1100),
  ); // total 11.100
  // Id baris harus unik per order.
  var lineSeq = 0;
  List<OrderLineInput> lines() => [
    OrderLineInput(
      id: 'line-${lineSeq++}',
      productId: 'p',
      name: 'Air',
      unitPrice: 5000,
      qty: 2,
    ),
  ];

  Future<CompletedOrder> payQris(String intent, {String shiftId = 's'}) =>
      orders.createQrisOrder(
        lines: lines(),
        calc: calc,
        qrisIntentId: intent,
        cashierId: 'u',
        shiftId: shiftId,
        outletCode: 'KEDA',
        deviceId: 'dev',
        deviceCode: 'D1',
      );

  Future<CompletedOrder> payCash({String shiftId = 's'}) => orders.createCashOrder(
    lines: lines(),
    calc: calc,
    cashReceived: 20000,
    cashierId: 'u',
    shiftId: shiftId,
    outletCode: 'KEDA',
    deviceId: 'dev',
    deviceCode: 'D1',
  );

  group('order QRIS', () {
    test('tersimpan lokal dengan qrisIntentId dan event outbox memuatnya; nomor struk lanjut berurutan', () async {
      final cash = await payCash();
      final q = await payQris('intent-1');
      expect(cash.receiptNo, 'KEDA-D1-0001');
      expect(q.receiptNo, 'KEDA-D1-0002');

      final pay = await (db.select(db.payments)
            ..where((p) => p.orderId.equals(q.orderId)))
          .getSingle();
      expect(pay.method, 'QRIS');
      expect(pay.qrisIntentId, 'intent-1');
      expect(pay.cashReceived, isNull);

      final batch = await outbox.nextBatch();
      final ev = batch.last.event;
      expect(ev.type, 'order.completed');
      final payments = ev.payload['payments'] as List;
      expect((payments.single as Map)['qrisIntentId'], 'intent-1');
    });
  });

  group('refund lokal', () {
    test('recordRefund menandai order, idempoten per order', () async {
      final o = await payCash();
      expect(await orders.isRefunded(o.orderId), isFalse);
      await orders.recordRefund(
        refundId: 'r1',
        orderId: o.orderId,
        shiftId: 's2',
        amount: 11100,
        cashAmount: 11100,
        reason: 'Salah pesan',
        approvedById: 'mgr',
      );
      // Kirim ulang (mis. dialog diulang) tidak menggandakan dan tidak error.
      await orders.recordRefund(
        refundId: 'r2',
        orderId: o.orderId,
        shiftId: 's2',
        amount: 11100,
        cashAmount: 11100,
        reason: 'Salah pesan',
        approvedById: 'mgr',
      );
      expect(await orders.isRefunded(o.orderId), isTrue);
      expect(await db.select(db.refunds).get(), hasLength(1));
      expect(await orders.watchRefundedOrderIds().first, {o.orderId});
    });

    test('cashPaidOf: tunai = jumlah pembayaran CASH, QRIS = 0', () async {
      final c = await payCash();
      final q = await payQris('i');
      expect(await orders.cashPaidOf(c.orderId), calc.total);
      expect(await orders.cashPaidOf(q.orderId), 0);
    });

    test('ringkasan shift: refund dihitung di shift tempat uang dikembalikan, bukan shift penjualan', () async {
      final s1 = await shifts.open(openingCash: 100000, userId: 'u');
      final o = await payCash(shiftId: s1.id);
      // Shift 1 ditutup, shift 2 dibuka; refund dibayar di shift 2.
      await shifts.close(shiftId: s1.id, userId: 'u', countedCash: 111100);
      final s2 = await shifts.open(openingCash: 50000, userId: 'u');
      await orders.recordRefund(
        refundId: 'r1',
        orderId: o.orderId,
        shiftId: s2.id,
        amount: calc.total,
        cashAmount: await orders.cashPaidOf(o.orderId),
        reason: 'Salah pesan',
        approvedById: 'mgr',
      );

      final sum1 = await shifts.summary(s1.id);
      expect(sum1.expectedCash, 111100); // laci shift 1 tidak berubah
      expect(sum1.difference, 0);
      expect(sum1.refundCount, 0);
      expect(sum1.totalSales, calc.total);

      final sum2 = await shifts.summary(s2.id);
      expect(sum2.refundCount, 1);
      expect(sum2.refundCash, calc.total);
      expect(sum2.expectedCash, 50000 - calc.total);
      expect(sum2.netSales, -calc.total);
    });

    test('watchSummary menyala ulang saat refund dicatat', () async {
      final s = await shifts.open(openingCash: 0, userId: 'u');
      final o = await payCash(shiftId: s.id);
      final stream = shifts.watchSummary(s.id);
      final seen = <int>[];
      final sub = stream.listen((x) => seen.add(x!.refundCash));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await orders.recordRefund(
        refundId: 'r1',
        orderId: o.orderId,
        shiftId: s.id,
        amount: calc.total,
        cashAmount: calc.total,
        reason: 'x',
        approvedById: 'm',
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await sub.cancel();
      expect(seen.last, calc.total);
    });
  });

  group('isPendingSync', () {
    test('true selama order.completed masih di outbox, false setelah dikirim, tidak tertukar order lain', () async {
      final a = await payCash();
      final b = await payCash();
      expect(await orders.isPendingSync(a.orderId), isTrue);
      expect(await orders.isPendingSync('tidak-ada'), isFalse);

      final batch = await outbox.nextBatch();
      final aEvent = batch.firstWhere(
        (q) => (jsonDecode(jsonEncode(q.event.payload)) as Map)['orderId'] == a.orderId,
      );
      await outbox.remove([aEvent.event.id]);
      expect(await orders.isPendingSync(a.orderId), isFalse);
      expect(await orders.isPendingSync(b.orderId), isTrue);
    });
  });

  group('penyetuju refund', () {
    test('hanya manajer/pemilik aktif, urut nama', () async {
      final session = SessionRepository(db);
      await db.batch((b) {
        b.insertAll(db.staffMembers, [
          StaffMembersCompanion.insert(id: 'k', name: 'Kasir', role: 'CASHIER'),
          StaffMembersCompanion.insert(id: 'm2', name: 'Zed', role: 'MANAGER'),
          StaffMembersCompanion.insert(id: 'm1', name: 'Ana', role: 'MANAGER'),
        ]);
      });
      await db.customStatement(
        "INSERT INTO staff_members (id, name, role, is_active) VALUES ('mx', 'Off', 'MANAGER', 0)",
      );
      final list = await session.approvers();
      expect(list.map((s) => s.id), ['m1', 'm2']);
    });
  });

  group('migrasi skema v2 -> v3', () {
    test('menambah kolom pembayaran dan tabel refund tanpa menghapus data lama', () async {
      final old = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (raw) {
            raw.execute('''
              CREATE TABLE payments (
                id TEXT NOT NULL PRIMARY KEY, order_id TEXT NOT NULL, method TEXT NOT NULL,
                amount INTEGER NOT NULL, cash_received INTEGER NULL, change_given INTEGER NULL)''');
            raw.execute(
              "INSERT INTO payments (id, order_id, method, amount) VALUES ('p-lama','o-lama','CASH',5000)",
            );
            raw.execute(
              'CREATE TABLE local_outlets (id TEXT NOT NULL PRIMARY KEY)',
            );
            raw.execute(
              'CREATE TABLE kv_entries (key TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL)',
            );
            raw.execute('PRAGMA user_version = 2');
          },
        ),
      );
      addTearDown(old.close);

      final rows = await old.select(old.payments).get();
      expect(rows.single.id, 'p-lama');
      expect(rows.single.qrisIntentId, isNull);
      expect(rows.single.reference, isNull);

      // Tabel refund ada dan satu-order-satu-refund ditegakkan oleh indeks unik
      // (FK dimatikan: DB minimal ini sengaja tidak punya tabel orders).
      await old.customStatement('PRAGMA foreign_keys = OFF');
      await old.customStatement(
        "INSERT INTO refunds (id, order_id, amount, cash_amount, reason, approved_by_id, refunded_at) VALUES ('r1','o-lama',1,1,'x','m',0)",
      );
      await expectLater(
        old.customStatement(
          "INSERT INTO refunds (id, order_id, amount, cash_amount, reason, approved_by_id, refunded_at) VALUES ('r2','o-lama',1,1,'x','m',0)",
        ),
        throwsA(anything),
      );
      final idx = await old.customSelect(
        "SELECT name FROM sqlite_master WHERE type='index' AND name LIKE 'idx_refunds_%'",
      ).get();
      expect(idx.map((r) => r.read<String>('name')).toSet(), {'idx_refunds_shift', 'idx_refunds_order'});
    });
  });

  test('migrasi v3 -> v4: kolom struk outlet ditambah, kursor sinkron dihapus agar diambil ulang', () async {
    final old = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            'CREATE TABLE local_outlets (id TEXT NOT NULL PRIMARY KEY)',
          );
          raw.execute(
            'CREATE TABLE kv_entries (key TEXT NOT NULL PRIMARY KEY, value TEXT NOT NULL)',
          );
          raw.execute(
            "INSERT INTO kv_entries VALUES ('sync_cursor','9'), ('device_id','d1')",
          );
          raw.execute('PRAGMA user_version = 3');
        },
      ),
    );
    addTearDown(old.close);
    final keys = await old.select(old.kvEntries).get();
    expect(keys.map((k) => k.key), ['device_id']);
    await old.customStatement(
      'SELECT receipt_header, receipt_footer, logo_url FROM local_outlets',
    );
  });
}
