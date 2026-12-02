import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/data/api/sync_dtos.dart';
import 'package:mobile_pos/data/db/app_database.dart';
import 'package:mobile_pos/data/repositories/order_repository.dart';
import 'package:mobile_pos/data/repositories/outbox_repository.dart';
import 'package:mobile_pos/domain/completed_order.dart';
import 'package:mobile_pos/domain/transaction_calculator.dart';
import 'package:mobile_pos/sync/outbox_worker.dart';

import '../support/fakes.dart';

void main() {
  late AppDatabase db;
  late OutboxRepository outbox;
  late FakeSyncApi api;
  late OutboxWorker worker;
  String? deviceId = 'dev';

  setUp(() {
    deviceId = 'dev';
    db = AppDatabase.forTesting(NativeDatabase.memory());
    outbox = OutboxRepository(db);
    api = FakeSyncApi();
    worker = OutboxWorker(
      api: api,
      outbox: outbox,
      deviceId: () async => deviceId,
      clock: () => DateTime.utc(2026, 12, 2),
    );
  });
  tearDown(() => db.close());

  Future<void> enqueue(int count, {int start = 0}) async {
    for (var i = start; i < start + count; i++) {
      await outbox.enqueue(
        id: 'e${i.toString().padLeft(4, '0')}',
        type: 'cash.moved',
        payload: {'n': i},
        occurredAt: DateTime.utc(2026, 12, 2),
      );
    }
  }

  test(
    'FIFO dan batas 100 per push: 250 event -> 3 push (100, 100, 50) berurutan',
    () async {
      await enqueue(250);
      final r = await worker.flush();
      expect(r.ok, isTrue);
      expect(r.accepted, 250);
      expect(api.pushed.map((b) => b.length), [100, 100, 50]);
      final ids = [for (final b in api.pushed) ...b.map((e) => e.id)];
      expect(ids, [
        for (var i = 0; i < 250; i++) 'e${i.toString().padLeft(4, '0')}',
      ]);
      expect(await outbox.pendingCount(), 0);
    },
  );

  test('accepted dan already_processed dihapus; rejected dipindah ke tabel ditolak (tidak hilang diam-diam)', () async {
    await enqueue(3);
    api.seen.add('e0001'); // sudah pernah diterima server
    api.overrides['e0002'] = const PushResult(
      status: PushStatus.rejected,
      reason: 'TOTAL_MISMATCH',
      message: 'total salah',
    );
    final r = await worker.flush();
    expect((r.accepted, r.alreadyProcessed, r.rejected), (1, 1, 1));
    expect(await outbox.pendingCount(), 0);
    final rej = await outbox.rejected();
    expect(rej.single.id, 'e0002');
    expect(rej.single.reason, 'TOTAL_MISMATCH');
    expect(rej.single.message, 'total salah');
    expect(rej.single.payload, contains('"n":2'));
  });

  for (final (name, err) in [
    ('jaringan', networkError),
    ('5xx', serverError),
    ('429', rateLimited),
  ]) {
    test(
      'error $name: event tetap di antrean, percobaan dicatat, lalu terkirim saat pulih',
      () async {
        await enqueue(2);
        api.pushError = err;
        final r = await worker.flush();
        expect(r.error, isNotNull);
        expect(r.remaining, 2);
        expect(await outbox.pendingCount(), 2);
        final rows = await db.select(db.outbox).get();
        expect(
          rows.every((e) => e.attempts == 1 && e.lastError != null),
          isTrue,
        );
        expect(await outbox.rejected(), isEmpty);

        api.pushError = null;
        final r2 = await worker.flush();
        expect(r2.ok, isTrue);
        expect(r2.accepted, 2);
        expect(await outbox.pendingCount(), 0);
      },
    );
  }

  test('kirim ulang event yang sama aman: server menjawab already_processed lalu dihapus', () async {
    await enqueue(2);
    api.seen.addAll(['e0000', 'e0001']);
    final r = await worker.flush();
    expect(r.alreadyProcessed, 2);
    expect(await outbox.pendingCount(), 0);
  });

  test(
    'gagal di batch kedua: batch pertama sudah terhapus, sisanya tetap urut',
    () async {
      await enqueue(150);
      var calls = 0;
      final flaky = _Flaky(api, failOnCall: 2, onCall: () => calls++);
      final w = OutboxWorker(
        api: flaky,
        outbox: outbox,
        deviceId: () async => 'dev',
      );
      final r = await w.flush();
      expect(r.error, isNotNull);
      expect(r.accepted, 100);
      expect(await outbox.pendingCount(), 50);
      final next = await outbox.nextBatch();
      expect(next.first.event.id, 'e0100');
      expect(calls, 2);
    },
  );

  test('perangkat belum aktif: tidak ada push', () async {
    await enqueue(1);
    deviceId = null;
    final r = await worker.flush();
    expect(r.skipped, isTrue);
    expect(api.pushed, isEmpty);
    expect(await outbox.pendingCount(), 1);
  });

  test('respons kurang dari yang dikirim: sisanya tetap antre', () async {
    await enqueue(3);
    final short = _Short(api);
    final w = OutboxWorker(
      api: short,
      outbox: outbox,
      deviceId: () async => 'dev',
    );
    final r = await w.flush();
    expect(r.error, isNotNull);
    expect(await outbox.pendingCount(), 2);
  });

  test('backoff eksponensial dengan batas 5 menit', () {
    expect(OutboxWorker.backoff(0), Duration.zero);
    expect(OutboxWorker.backoff(1), const Duration(seconds: 5));
    expect(OutboxWorker.backoff(2), const Duration(seconds: 10));
    expect(OutboxWorker.backoff(3), const Duration(seconds: 20));
    expect(OutboxWorker.backoff(20), const Duration(minutes: 5));
  });

  test('SKENARIO OFFLINE: order dibuat saat server tak terjangkau tetap tersimpan, terkirim saat server kembali', () async {
    final orders = OrderRepository(db, outbox);
    final calc = TransactionCalculator.calculate(
      const CalcInput(lines: [CalcLine(unitPrice: 5000, qty: 1)], taxBps: 1100),
    );
    api.pushError = networkError; // server mati
    for (var i = 0; i < 3; i++) {
      await orders.createCashOrder(
        lines: [
          OrderLineInput(
            id: 'line$i',
            productId: 'p',
            name: 'Air Mineral',
            unitPrice: 5000,
            qty: 1,
          ),
        ],
        calc: calc,
        cashReceived: 10000,
        cashierId: 'u',
        shiftId: 's',
        outletCode: 'KEDA',
        deviceId: 'dev',
        deviceCode: 'D1',
      );
      final r = await worker.flush(); // percobaan kirim gagal setiap kali
      expect(r.error, isNotNull);
    }
    expect(
      await db.select(db.orders).get(),
      hasLength(3),
    ); // tetap tersimpan lokal
    expect(await outbox.pendingCount(), 3);
    expect(api.pushed, isEmpty);

    api.pushError = null; // server kembali
    final r = await worker.flush();
    expect(r.accepted, 3);
    expect(await outbox.pendingCount(), 0);
    expect(api.pushed.single.map((e) => e.payload['receiptNo']), [
      'KEDA-D1-0001',
      'KEDA-D1-0002',
      'KEDA-D1-0003',
    ]);
  });
}

class _Flaky extends FakeSyncApi {
  _Flaky(this.inner, {required this.failOnCall, required this.onCall});
  final FakeSyncApi inner;
  final int failOnCall;
  final void Function() onCall;
  int _n = 0;

  @override
  Future<List<PushResult>> push({
    required String deviceId,
    required List<PushEvent> events,
  }) {
    _n++;
    onCall();
    if (_n == failOnCall) throw networkError;
    return inner.push(deviceId: deviceId, events: events);
  }
}

class _Short extends FakeSyncApi {
  _Short(this.inner);
  final FakeSyncApi inner;

  @override
  Future<List<PushResult>> push({
    required String deviceId,
    required List<PushEvent> events,
  }) async {
    final all = await inner.push(deviceId: deviceId, events: events);
    return all.take(1).toList();
  }
}
