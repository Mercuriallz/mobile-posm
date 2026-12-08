// Uji kontrak Tahap 5 terhadap backend SUNGGUHAN (opt-in; dilewati bila BACKEND_URL kosong).
// Memakai BackendApi asli: QRIS (sandbox) -> push order QRIS -> struk -> refund (PIN manajer) -> idempotensi.
//
//   flutter test test/contract/backend_payments_contract_test.dart \
//     --dart-define=BACKEND_URL=http://localhost:3000 \
//     --dart-define=TEST_IDENTIFIER=owner@demo.pos.test --dart-define=TEST_PASSWORD=demo12345
//
// Backend harus memakai provider sandbox di luar produksi. Tiap eksekusi membuat staf/perangkat/produk baru
// (nama acak) di usaha uji; login/pin-login dibatasi 5x/menit/IP.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/core/config/app_config.dart';
import 'package:mobile_pos/core/errors/app_exception.dart';
import 'package:mobile_pos/core/ids.dart';
import 'package:mobile_pos/data/api/api_client.dart';
import 'package:mobile_pos/data/api/endpoints.dart';
import 'package:mobile_pos/data/api/payment_dtos.dart';
import 'package:mobile_pos/data/api/sync_dtos.dart';
import 'package:mobile_pos/data/api/token_storage.dart';
import 'package:mobile_pos/domain/completed_order.dart';
import 'package:mobile_pos/domain/transaction_calculator.dart';

const _url = String.fromEnvironment('BACKEND_URL');
const _identifier = String.fromEnvironment('TEST_IDENTIFIER');
const _password = String.fromEnvironment('TEST_PASSWORD');

void main() {
  final tag = DateTime.now().millisecondsSinceEpoch.toString().substring(6);
  late BackendApi api;
  late MemoryTokenStorage storage;
  late String outletId;
  late String deviceId;
  late String cashierId;
  late String managerId;
  late String productId;
  var seq = 0;

  final calc = TransactionCalculator.calculate(
    const CalcInput(lines: [CalcLine(unitPrice: 5000, qty: 2)]),
  ); // total 10.000 (tanpa pajak)

  CompletedOrder qrisOrder(String intentId) => CompletedOrder.qris(
    orderId: newId(),
    paymentId: newId(),
    receiptNo: 'CT$tag-${++seq}',
    shiftId: null,
    cashierId: cashierId,
    occurredAt: DateTime.now(),
    lines: [
      OrderLineInput(
        id: newId(),
        productId: productId,
        name: 'Kontrak',
        unitPrice: 5000,
        qty: 2,
      ),
    ],
    calc: calc,
    qrisIntentId: intentId,
  );

  CompletedOrder cashOrder() => CompletedOrder.cash(
    orderId: newId(),
    paymentId: newId(),
    receiptNo: 'CT$tag-${++seq}',
    shiftId: null,
    cashierId: cashierId,
    occurredAt: DateTime.now(),
    lines: [
      OrderLineInput(
        id: newId(),
        productId: productId,
        name: 'Kontrak',
        unitPrice: 5000,
        qty: 2,
      ),
    ],
    calc: calc,
    cashReceived: 20000,
  );

  Future<PushResult> push(CompletedOrder o) async {
    final r = await api.push(
      deviceId: deviceId,
      events: [
        PushEvent(
          id: newId(),
          type: 'order.completed',
          payload: o.toPayload(),
          occurredAt: o.occurredAt.toUtc().toIso8601String(),
        ),
      ],
    );
    return r.single;
  }

  Future<QrisIntentDto> paidQris() async {
    final id = newId();
    await api.createQris(id: id, outletId: outletId, amount: calc.total);
    return api.sandboxPay(id);
  }

  setUpAll(() async {
    if (_url.isEmpty) return; // opt-in: lihat komentar di atas berkas
    storage = MemoryTokenStorage();
    final client = ApiClient.create(
      config: AppConfig(flavor: Flavor.dev, baseUrl: _url),
      storage: storage,
    );
    api = BackendApi(client.dio);

    // Owner: siapkan produk, manajer, kasir, perangkat.
    final owner = await api.login(identifier: _identifier, password: _password);
    await storage.write(
      TokenPair(accessToken: owner.accessToken, refreshToken: owner.refreshToken),
    );
    outletId = (await api.listOutlets()).first.id;
    final dio = client.dio;
    productId =
        (await dio.post<Map<String, dynamic>>(
          '/products',
          data: {'name': 'Kontrak $tag', 'price': 5000},
        )).data!['id']
            as String;
    managerId =
        (await dio.post<Map<String, dynamic>>(
          '/staff',
          data: {
            'name': 'Manajer Kontrak $tag',
            'email': 'mgr-kontrak-$tag@example.com',
            'password': 'rahasia-manajer',
            'pin': '654321',
            'roles': [
              {'outletId': outletId, 'role': 'MANAGER'},
            ],
          },
        )).data!['id']
            as String;
    cashierId =
        (await dio.post<Map<String, dynamic>>(
          '/staff',
          data: {
            'name': 'Kasir Kontrak $tag',
            'email': 'kasir-kontrak-$tag@example.com',
            'pin': '123456',
            'roles': [
              {'outletId': outletId, 'role': 'CASHIER'},
            ],
          },
        )).data!['id']
            as String;
    deviceId = (await api.registerDevice(outletId: outletId, name: 'Kontrak $tag')).id;

    // Selanjutnya bertindak sebagai kasir di perangkat (token terikat perangkat).
    final cashier = await api.pinLogin(deviceId: deviceId, userId: cashierId, pin: '123456');
    await storage.write(
      TokenPair(accessToken: cashier.accessToken, refreshToken: cashier.refreshToken),
    );
  });

  const skipReason = _url == '' ? 'BACKEND_URL kosong (uji kontrak opt-in)' : null;

  group('QRIS', skip: skipReason, () {
    test('buat tagihan idempoten; PENDING -> PAID lewat sandbox; nominal dan QR benar', () async {
      final id = newId();
      final a = await api.createQris(id: id, outletId: outletId, amount: calc.total);
      final b = await api.createQris(id: id, outletId: outletId, amount: calc.total);
      expect(a.status, QrisStatus.pending);
      expect(a.amount, calc.total);
      expect(a.qrString, isNotEmpty);
      expect(b.qrString, a.qrString, reason: 'id sama -> tagihan sama');
      expect((await api.qrisStatus(id)).status, QrisStatus.pending);
      expect((await api.sandboxPay(id)).status, QrisStatus.paid);
      expect((await api.qrisStatus(id)).status, QrisStatus.paid);
    });

    test('id sama dengan nominal berbeda ditolak', () async {
      final id = newId();
      await api.createQris(id: id, outletId: outletId, amount: 1000);
      await expectLater(
        api.createQris(id: id, outletId: outletId, amount: 2000),
        throwsA(isA<AppException>().having((e) => e.statusCode, 'status', 409)),
      );
    });

    test('order QRIS diterima server bila tagihan lunas; kirim ulang already_processed', () async {
      final intent = await paidQris();
      final o = qrisOrder(intent.id);
      final ev = PushEvent(
        id: newId(),
        type: 'order.completed',
        payload: o.toPayload(),
        occurredAt: o.occurredAt.toUtc().toIso8601String(),
      );
      final r1 = (await api.push(deviceId: deviceId, events: [ev])).single;
      expect(r1.status, PushStatus.accepted, reason: '${r1.reason} ${r1.message}');
      final r2 = (await api.push(deviceId: deviceId, events: [ev])).single;
      expect(r2.status, PushStatus.alreadyProcessed);
    });

    test('order QRIS dengan tagihan belum lunas atau yang sudah dipakai ditolak', () async {
      final id = newId();
      await api.createQris(id: id, outletId: outletId, amount: calc.total);
      final unpaid = await push(qrisOrder(id));
      expect(unpaid.status, PushStatus.rejected);
      expect(unpaid.reason, 'QRIS_NOT_CONFIRMED');

      final intent = await paidQris();
      expect((await push(qrisOrder(intent.id))).status, PushStatus.accepted);
      final reuse = await push(qrisOrder(intent.id));
      expect(reuse.status, PushStatus.rejected);
      expect(reuse.reason, 'QRIS_ALREADY_USED');
    });
  });

  group('refund & struk', skip: skipReason, () {
    test('refund order QRIS: jumlah penuh, bagian tunai 0; kunci sama memutar ulang, kunci baru ditolak', () async {
      final o = qrisOrder((await paidQris()).id);
      expect((await push(o)).status, PushStatus.accepted);

      final key = newId();
      final r1 = await api.refundOrder(
        orderId: o.orderId,
        approverId: managerId,
        pin: '654321',
        reason: 'Salah pesan',
        idempotencyKey: key,
      );
      expect(r1.amount, calc.total);
      expect(r1.cashAmount, 0);

      final replay = await api.refundOrder(
        orderId: o.orderId,
        approverId: managerId,
        pin: '654321',
        reason: 'Salah pesan',
        idempotencyKey: key,
      );
      expect(replay.id, r1.id, reason: 'kunci sama -> respons pertama, bukan refund kedua');

      await expectLater(
        api.refundOrder(
          orderId: o.orderId,
          approverId: managerId,
          pin: '654321',
          reason: 'Lagi',
          idempotencyKey: newId(),
        ),
        throwsA(isA<AppException>().having((e) => e.code, 'code', 'ORDER_NOT_REFUNDABLE')),
      );
    });

    test('refund order tunai: bagian tunai = total (uang keluar laci)', () async {
      final o = cashOrder();
      expect((await push(o)).status, PushStatus.accepted);
      final r = await api.refundOrder(
        orderId: o.orderId,
        approverId: managerId,
        pin: '654321',
        reason: 'Pelanggan batal',
        idempotencyKey: newId(),
      );
      expect(r.cashAmount, calc.total);
    });

    test('PIN salah dan penyetuju kasir: APPROVAL_INVALID; order tetap bisa di-refund sesudahnya', () async {
      final o = cashOrder();
      await push(o);
      Future<void> attempt(String approver, String pin) => api.refundOrder(
        orderId: o.orderId,
        approverId: approver,
        pin: pin,
        reason: 'x',
        idempotencyKey: newId(),
      ).then((_) {});
      for (final (a, p) in [(managerId, '000000'), (cashierId, '123456')]) {
        await expectLater(
          attempt(a, p),
          throwsA(isA<AppException>().having((e) => e.code, 'code', 'APPROVAL_INVALID')),
        );
      }
      await attempt(managerId, '654321');
    });

    test('order yang belum ada di server: NOT_FOUND', () async {
      await expectLater(
        api.refundOrder(
          orderId: newId(),
          approverId: managerId,
          pin: '654321',
          reason: 'x',
          idempotencyKey: newId(),
        ),
        throwsA(isA<AppException>().having((e) => e.code, 'code', 'NOT_FOUND')),
      );
    });

    test('kirim struk: nomor HP dinormalkan; kunci wajib; target tidak valid ditolak', () async {
      final o = cashOrder();
      await push(o);
      final r = await api.sendReceipt(
        orderId: o.orderId,
        target: '0812-3456-7890',
        idempotencyKey: newId(),
      );
      expect(r.channel, 'WHATSAPP');
      expect(r.target, '6281234567890');
      final mail = await api.sendReceipt(
        orderId: o.orderId,
        target: 'Budi@Example.com',
        idempotencyKey: newId(),
      );
      expect(mail.channel, 'EMAIL');
      await expectLater(
        api.sendReceipt(orderId: o.orderId, target: 'bukan-kontak', idempotencyKey: newId()),
        throwsA(isA<AppException>().having((e) => e.statusCode, 'status', 400)),
      );
    });
  });
}
