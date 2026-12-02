// Uji alur nyata di simulator terhadap backend sungguhan (Tahap 3):
// login owner -> pilih outlet -> aktivasi perangkat (POST /devices/register) -> sinkron (bootstrap)
// -> pilih kasir + PIN -> buka shift -> jual Air Mineral tunai -> transaksi MUNCUL DI SERVER
// -> tutup shift -> ringkasan server cocok dengan ringkasan lokal.
//
// Jalankan (backend hidup di port 3000; akun uji owner + kasir ber-PIN sudah ada):
//   flutter test integration_test/app_flow_test.dart -d <simulator> \
//     --dart-define=TEST_IDENTIFIER=email@toko.id --dart-define=TEST_PASSWORD=... \
//     [--dart-define=TEST_CASHIER_NAME="Kasir Uji" --dart-define=TEST_CASHIER_PIN=123456]
//
// Catatan: login/pin-login dibatasi 5x/menit/IP; beri jeda ~60 dtk antar-eksekusi beruntun.
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mobile_pos/app/app.dart';
import 'package:mobile_pos/app/providers.dart';
import 'package:mobile_pos/core/config/app_config.dart';
import 'package:mobile_pos/data/api/token_storage.dart';
import 'package:mobile_pos/data/db/app_database.dart';

const _identifier = String.fromEnvironment('TEST_IDENTIFIER');
const _password = String.fromEnvironment('TEST_PASSWORD');
const _cashierName = String.fromEnvironment(
  'TEST_CASHIER_NAME',
  defaultValue: 'Kasir Uji',
);
const _cashierPin = String.fromEnvironment(
  'TEST_CASHIER_PIN',
  defaultValue: '123456',
);

/// Pompa frame sambil menunggu [cond] (jaringan nyata: pumpAndSettle tidak cocok).
Future<void> pumpUntil(
  WidgetTester tester,
  bool Function() cond, {
  int seconds = 30,
  String? reason,
}) async {
  for (var i = 0; i < seconds * 4 && !cond(); i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
  expect(
    cond(),
    isTrue,
    reason: reason ?? 'Kondisi tidak terpenuhi dalam $seconds dtk',
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'aktivasi -> sinkron -> PIN -> shift -> jual tunai -> server -> tutup shift',
    (tester) async {
      expect(_identifier, isNotEmpty, reason: 'TEST_IDENTIFIER wajib diisi');
      final config = AppConfig.forFlavor(Flavor.dev);
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(config),
            // Token & DB di memori supaya uji tidak mengotori Keychain/berkas perangkat.
            tokenStorageProvider.overrideWithValue(MemoryTokenStorage()),
            databaseProvider.overrideWithValue(db),
          ],
          child: const KasirApp(),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(KasirApp)),
      );

      // 1) Login salah ditolak dengan teks Indonesia.
      await tester.enterText(
        find.byKey(const Key('login_identifier')),
        _identifier,
      );
      await tester.enterText(
        find.byKey(const Key('login_password')),
        'salah-total',
      );
      await tester.tap(find.byKey(const Key('login_submit')));
      await pumpUntil(
        tester,
        () => find.byKey(const Key('login_error')).evaluate().isNotEmpty,
      );
      expect(
        find.text('Email/nomor HP atau kata sandi salah.'),
        findsOneWidget,
      );

      // 2) Login benar (field disabled saat request -> ketuk dulu sebelum enterText).
      await tester.tap(find.byKey(const Key('login_password')));
      await tester.pump();
      await tester.enterText(
        find.byKey(const Key('login_password')),
        _password,
      );
      await tester.tap(find.byKey(const Key('login_submit')));
      await pumpUntil(
        tester,
        () => find.text('Pilih outlet').evaluate().isNotEmpty,
      );

      // 3) Pilih outlet -> POST /devices/register + bootstrap -> layar pilih kasir.
      await pumpUntil(
        tester,
        () => find.byType(ListTile).evaluate().isNotEmpty,
      );
      await tester.tap(find.byType(ListTile).first);
      await pumpUntil(
        tester,
        () => find.text('Pilih kasir').evaluate().isNotEmpty,
        reason: 'Aktivasi/sinkron awal gagal',
      );
      final session = container.read(sessionProvider).value!;
      expect(session.deviceId, isNotNull);
      expect(session.deviceCode, isNotNull);
      expect(
        await db.select(db.products).get(),
        isNotEmpty,
        reason: 'bootstrap mengisi produk',
      );
      expect(await db.select(db.staffMembers).get(), isNotEmpty);
      final deviceCode = session.deviceCode!;

      // 4) Pilih kasir + PIN.
      await pumpUntil(
        tester,
        () => find.text(_cashierName).evaluate().isNotEmpty,
        reason: 'Kasir $_cashierName tidak ada di staf lokal',
      );
      await tester.tap(find.text(_cashierName));
      await tester.pumpAndSettle();
      for (final d in _cashierPin.split('')) {
        await tester.tap(find.byKey(Key('pin_key_$d')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const Key('pin_submit')));
      await pumpUntil(
        tester,
        () => find.byKey(const Key('open_shift')).evaluate().isNotEmpty,
        reason: 'PIN login gagal',
      );

      // 5) Belum bisa berjualan sebelum shift dibuka; buka shift modal 50.000.
      expect(find.text('Air Mineral'), findsNothing);
      await tester.enterText(find.byKey(const Key('opening_cash')), '50000');
      await tester.tap(find.byKey(const Key('open_shift')));
      await pumpUntil(
        tester,
        () => find.text('Air Mineral').evaluate().isNotEmpty,
      );

      // 6) Jual Air Mineral (5.000 + pajak 11% = 5.550), bayar uang pas.
      await tester.tap(find.text('Air Mineral'));
      await tester.pumpAndSettle();
      final wide =
          MediaQuery.sizeOf(tester.element(find.byType(Scaffold).first))
              .width >=
          840;
      if (!wide) {
        await tester.tap(find.byKey(const Key('open_cart')));
        await tester.pumpAndSettle();
      }
      expect(find.text('Bayar Rp 5.550'), findsOneWidget);
      await tester.tap(find.byKey(const Key('pay')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quick_5550')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pay_finish')));
      await pumpUntil(
        tester,
        () => find.byKey(const Key('payment_success')).evaluate().isNotEmpty,
      );
      final receipt = tester
          .widget<Text>(find.byKey(const Key('success_receipt')))
          .data!;
      expect(receipt, matches(RegExp('^[A-Z0-9]+-$deviceCode-0001\$')));
      await tester.tap(find.byKey(const Key('new_transaction')));
      await tester.pumpAndSettle();

      // 7) Outbox terkirim otomatis (SyncScheduler.kick) -> antrean kosong.
      int pending() => container.read(pendingCountProvider).value ?? -1;
      await pumpUntil(
        tester,
        () => pending() == 0,
        seconds: 30,
        reason: 'Outbox tidak terkirim',
      );

      // 8) Transaksi MUNCUL DI SERVER (GET /orders dengan token owner).
      final server = Dio(
        BaseOptions(baseUrl: config.apiBase, validateStatus: (_) => true),
      );
      final loginRes = await server.post<Map<String, dynamic>>(
        '/auth/login',
        data: {'identifier': _identifier, 'password': _password},
      );
      expect(
        loginRes.statusCode,
        200,
        reason: 'login owner untuk verifikasi (rate limit 5/menit?)',
      );
      server.options.headers['Authorization'] =
          'Bearer ${loginRes.data!['accessToken']}';
      final orders = await server.get<Map<String, dynamic>>(
        '/orders',
        queryParameters: {'limit': 100},
      );
      expect(orders.statusCode, 200);
      final list = (orders.data!['data'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      final mine = list.where((o) => o['receiptNo'] == receipt).toList();
      expect(mine, hasLength(1), reason: 'Order $receipt harus ada di server');
      expect(mine.single['total'], 5550);

      // 9) Tutup shift: hitung uang di laci (50.000 + 5.550 tunai = 55.550) -> pas.
      final localShift = await db.select(db.shifts).getSingle();
      await tester.tap(find.byKey(const Key('open_settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('close_shift_tile')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('closing_cash')), '55550');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('close_shift')));
      await pumpUntil(
        tester,
        () => find.byKey(const Key('sum_difference')).evaluate().isNotEmpty,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('sum_difference'))).data,
        'Pas',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('sum_expected'))).data,
        'Rp 55.550',
      );
      final local = await container
          .read(shiftRepositoryProvider)
          .summary(localShift.id);

      await pumpUntil(
        tester,
        () => pending() == 0,
        seconds: 30,
        reason: 'shift.closed tidak terkirim',
      );

      // 10) Ringkasan server cocok dengan lokal.
      final res = await server.get<Map<String, dynamic>>(
        '/shifts/${localShift.id}/summary',
      );
      expect(res.statusCode, 200, reason: '${res.data}');
      final cash = res.data!['cash'] as Map<String, dynamic>;
      expect(cash['opening'], local.openingCash);
      expect(cash['sales'], local.cashSales);
      expect(cash['in'], local.cashIn);
      expect(cash['out'], local.cashOut);
      expect(cash['expected'], local.expectedCash);
      expect(cash['counted'], local.countedCash);
      expect(cash['difference'], local.difference);
      expect(res.data!['orderCount'], local.orderCount);
      expect(res.data!['totalSales'], local.totalSales);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
