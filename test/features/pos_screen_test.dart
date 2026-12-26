import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/app/providers.dart';
import 'package:mobile_pos/core/config/app_config.dart';
import 'package:mobile_pos/data/api/dtos.dart';
import 'package:mobile_pos/data/api/payment_dtos.dart';
import 'package:mobile_pos/data/api/sync_dtos.dart';
import 'package:mobile_pos/data/api/token_storage.dart';
import 'package:mobile_pos/data/db/app_database.dart';
import 'package:mobile_pos/data/repositories/catalog_models.dart';
import 'package:mobile_pos/data/repositories/session_repository.dart';
import 'package:mobile_pos/features/pos/pos_screen.dart';

import '../support/fakes.dart';

const _outlet = OutletDto(
  id: 'o1',
  code: 'KOPI',
  name: 'Kopi Senja Pusat',
  settings: OutletSettingsDto(
    taxPercent: 11,
    taxInclusive: false,
    servicePercent: 0,
  ),
);

Future<AppDatabase> _seededDb() async {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      appConfigProvider.overrideWithValue(
        const AppConfig(flavor: Flavor.dev, baseUrl: 'http://x'),
      ),
    ],
  );
  final repo = container.read(catalogRepositoryProvider);
  await repo.replaceCategories(const [CategoryDto(id: 'c1', name: 'Minuman')]);
  await repo.upsertProductDetail(
    const ProductDto(id: 'p-air', name: 'Air Mineral', price: 5000),
  );
  await repo.upsertProductDetail(
    ProductDto(
      id: 'p-kopi',
      categoryId: 'c1',
      name: 'Es Kopi Susu',
      price: 18000,
      variants: const [
        VariantDto(
          id: 'v1',
          productId: 'p-kopi',
          name: 'Reguler',
          price: 18000,
        ),
        VariantDto(
          id: 'v2',
          productId: 'p-kopi',
          name: 'Large',
          price: 23000,
          sortOrder: 1,
        ),
      ],
      modifierGroups: const [
        ProductModifierGroupDto(
          id: 'l1',
          productId: 'p-kopi',
          groupId: 'g1',
          group: ModifierGroupDto(
            id: 'g1',
            name: 'Level Gula',
            required: true,
            minSelect: 1,
            maxSelect: 1,
            options: [
              ModifierOptionDto(id: 'o-normal', groupId: 'g1', name: 'Normal'),
              ModifierOptionDto(
                id: 'o-less',
                groupId: 'g1',
                name: 'Less sugar',
              ),
            ],
          ),
        ),
      ],
    ),
  );
  final session = container.read(sessionRepositoryProvider);
  await session.activate(
    outlet: _outlet,
    deviceName: 'Kasir 1',
    device: const DeviceDto(
      id: 'dev-1',
      code: 'D1',
      name: 'Kasir 1',
      outletId: 'o1',
    ),
  );
  await session.setCurrentUser(
    const LocalUser(id: 'u-kasir', name: 'Kasir Uji', role: 'CASHIER'),
  );
  // Shift terbuka: tanpa ini layar kasir menampilkan gerbang "Buka shift".
  await container
      .read(shiftRepositoryProvider)
      .open(openingCash: 100000, userId: 'u-kasir');
  container.dispose();
  return db;
}

Future<void> _pump(
  WidgetTester tester,
  AppDatabase db, {
  required Size size,
  bool online = true,
  FakePaymentsApi? payments,
  FakeStockApi? stock,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  final storage = MemoryTokenStorage();
  await storage.write(const TokenPair(accessToken: 'a', refreshToken: 'r'));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        appConfigProvider.overrideWithValue(
          const AppConfig(flavor: Flavor.dev, baseUrl: 'http://x'),
        ),
        tokenStorageProvider.overrideWithValue(storage),
        if (stock != null) stockApiProvider.overrideWithValue(stock),
        if (payments != null) paymentsApiProvider.overrideWithValue(payments),
        connectivityCheckProvider.overrideWithValue(
          () async => [
            online ? ConnectivityResult.wifi : ConnectivityResult.none,
          ],
        ),
        connectivityStreamProvider.overrideWithValue(const Stream.empty()),
      ],
      child: const MaterialApp(home: PosScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  late AppDatabase db;

  setUp(() async {
    db = await _seededDb();
  });
  tearDown(() async {
    await db.close();
  });

  testWidgets(
    'tablet landscape: grid + keranjang berdampingan, produk sederhana langsung masuk',
    (tester) async {
      await _pump(tester, db, size: const Size(1280, 800));
      expect(find.text('Air Mineral'), findsOneWidget);
      expect(find.text('Es Kopi Susu'), findsOneWidget);
      expect(
        find.text('Pesanan'),
        findsOneWidget,
      ); // panel keranjang tampil permanen
      expect(find.text('Online'), findsOneWidget);

      await tester.tap(find.byKey(const Key('product_p-air')));
      await tester.pumpAndSettle();
      // 5.000 + pajak 11% (550) = 5.550
      expect(find.byKey(const Key('subtotal')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('total'))).data,
        'Rp 5.550',
      );
      expect(find.text('Bayar Rp 5.550'), findsOneWidget);

      // Ketuk lagi -> qty digabung, total naik.
      await tester.tap(find.byKey(const Key('product_p-air')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('total'))).data,
        'Rp 11.100',
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'modifier wajib: tombol Tambah nonaktif sampai grup wajib dipilih',
    (tester) async {
      await _pump(tester, db, size: const Size(1280, 800));
      await tester.tap(find.byKey(const Key('product_p-kopi')));
      await tester.pumpAndSettle();

      FilledButton addButton() =>
          tester.widget<FilledButton>(find.byKey(const Key('add_to_cart')));
      expect(addButton().onPressed, isNull, reason: 'Level Gula wajib dipilih');
      expect(find.text('Pilih 1 (wajib)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('variant_v2'))); // Large 23.000
      await tester.tap(find.byKey(const Key('option_o-less')));
      await tester.pumpAndSettle();
      expect(addButton().onPressed, isNotNull);

      await tester.tap(find.byKey(const Key('add_to_cart')));
      await tester.pumpAndSettle();
      expect(find.text('Large, Less sugar'), findsOneWidget);
      // 23.000 + 11% = 25.530
      expect(
        tester.widget<Text>(find.byKey(const Key('total'))).data,
        'Rp 25.530',
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'label stok dari server hanya peringatan, produk tetap bisa dijual',
    (tester) async {
      final stock = FakeStockApi()
        ..statuses = {'p-air|': StockLevel.out, 'p-kopi|': StockLevel.low};
      await _pump(tester, db, size: const Size(1280, 800), stock: stock);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(PosScreen)),
      );
      await container.read(stockStatusProvider.notifier).refresh();
      await tester.pumpAndSettle();
      expect(find.text('Stok habis'), findsOneWidget);
      expect(find.text('Menipis'), findsOneWidget);

      await tester.tap(find.byKey(const Key('product_p-air')));
      await tester.pumpAndSettle();
      expect(find.text('Bayar Rp 5.550'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets('tandai habis (tekan lama) lalu tersedia lagi', (tester) async {
    final stock = FakeStockApi();
    await _pump(tester, db, size: const Size(1280, 800), stock: stock);

    await tester.longPress(find.byKey(const Key('product_p-air')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_availability')));
    await tester.pumpAndSettle();
    expect(stock.calls.single, (productId: 'p-air', isAvailable: false));
    expect(find.text('Habis'), findsOneWidget);

    // Ketuk produk habis: tidak masuk keranjang, ditawari mengaktifkan lagi.
    await tester.tap(find.byKey(const Key('product_p-air')));
    await tester.pumpAndSettle();
    expect(find.text('Bayar Rp 5.550'), findsNothing);
    await tester.tap(find.byKey(const Key('confirm_availability')));
    await tester.pumpAndSettle();
    expect(stock.calls.last, (productId: 'p-air', isAvailable: true));
    expect(find.text('Habis'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('tandai habis saat offline: pesan jelas, produk tidak berubah', (
    tester,
  ) async {
    final stock = FakeStockApi()..error = networkError;
    await _pump(tester, db, size: const Size(1280, 800), stock: stock);
    await tester.longPress(find.byKey(const Key('product_p-air')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_availability')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Perlu koneksi internet'), findsOneWidget);
    expect(find.text('Habis'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('filter kategori dan pencarian', (tester) async {
    await _pump(tester, db, size: const Size(1280, 800));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Minuman'));
    await tester.pumpAndSettle();
    expect(find.text('Air Mineral'), findsNothing); // tanpa kategori
    expect(find.text('Es Kopi Susu'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua'));
    await tester.enterText(find.byKey(const Key('search')), 'air');
    await tester.pumpAndSettle();
    expect(find.text('Air Mineral'), findsOneWidget);
    expect(find.text('Es Kopi Susu'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets(
    'HP portrait: bayar tunai -> order lokal + outbox + keranjang kosong + layar sukses',
    (tester) async {
      await _pump(tester, db, size: const Size(400, 800));
      expect(find.text('Pesanan'), findsNothing); // panel tersembunyi di HP
      await tester.tap(find.byKey(const Key('product_p-air')));
      await tester.pumpAndSettle();
      expect(find.text('Keranjang (1)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('open_cart')));
      await tester.pumpAndSettle();
      expect(find.text('Pesanan'), findsOneWidget);

      await tester.tap(find.byKey(const Key('pay')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('belum_tersambung')), findsNothing);
      // Selesai nonaktif sebelum uang cukup.
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('pay_finish')))
            .onPressed,
        isNull,
      );

      await tester.tap(find.text('Uang pas'));
      await tester.pumpAndSettle();
      expect(find.text('Kembalian Rp 0'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('cash_input')), '10000');
      await tester.pumpAndSettle();
      expect(find.text('Kembalian Rp 4.450'), findsOneWidget);

      await tester.tap(find.byKey(const Key('pay_finish')));
      await tester.pumpAndSettle();
      if (find.byKey(const Key('pay_error')).evaluate().isNotEmpty) {
        fail(tester.widget<Text>(find.byKey(const Key('pay_error'))).data!);
      }
      expect(find.byKey(const Key('payment_success')), findsOneWidget);
      expect(find.text('KOPI-D1-0001'), findsOneWidget);
      expect(find.byKey(const Key('success_change')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('success_change'))).data,
        'Kembalian Rp 4.450',
      );

      final orders = await db.select(db.orders).get();
      expect(orders.single.total, 5550);
      expect(orders.single.receiptNo, 'KOPI-D1-0001');
      final out = await db.select(db.outbox).get();
      expect(out.map((e) => e.type), ['shift.opened', 'order.completed']);

      await tester.tap(find.byKey(const Key('new_transaction')));
      await tester.pumpAndSettle();
      expect(find.text('Keranjang (0)'), findsOneWidget); // keranjang kosong
      expect(
        find.text('1 belum terkirim'),
        findsNothing,
      ); // chip ringkas di HP: angka saja
      expect(find.text('2'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'bayar QRIS: tagihan dibuat, QR tampil, lunas dari server -> order QRIS tersimpan dengan qrisIntentId + outbox',
    (tester) async {
      final api = FakePaymentsApi()
        ..statuses = [QrisStatus.pending, QrisStatus.paid];
      await _pump(tester, db, size: const Size(400, 800), payments: api);
      await tester.tap(find.byKey(const Key('product_p-air')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open_cart')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pay')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('method_qris')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cash_input')), findsNothing);
      expect(find.byKey(const Key('pay_finish')), findsNothing);
      await tester.tap(find.byKey(const Key('qris_create')));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('qris_qr')), findsOneWidget);
      expect(api.created.single.amount, 5550);
      // Selama menunggu, metode tidak bisa diganti dan sheet tidak bisa tertutup tak sengaja.
      expect(
        tester
            .widget<SegmentedButton<bool>>(
              find.byKey(const Key('method_toggle')),
            )
            .onSelectionChanged,
        isNull,
      );

      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pump();
      expect(find.byKey(const Key('qris_waiting')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('payment_success')), findsOneWidget);
      expect(find.byKey(const Key('success_qris')), findsOneWidget);
      expect(find.byKey(const Key('success_change')), findsNothing);
      expect(find.byKey(const Key('send_receipt')), findsOneWidget);

      final pay = (await db.select(db.payments).get()).single;
      expect(pay.method, 'QRIS');
      expect(pay.qrisIntentId, api.created.single.id);
      expect(pay.amount, 5550);
      final out = await db.select(db.outbox).get();
      expect(out.map((e) => e.type), ['shift.opened', 'order.completed']);
      expect(out.last.payload, contains(api.created.single.id));

      await tester.tap(find.byKey(const Key('new_transaction')));
      await tester.pumpAndSettle();
      expect(find.text('Keranjang (0)'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets('tanpa shift terbuka: layar Buka shift menggantikan kasir', (
    tester,
  ) async {
    await db
        .update(db.shifts)
        .write(
          ShiftsCompanion(
            closedAt: Value(DateTime.now()),
            closingCash: const Value(0),
          ),
        );
    await _pump(tester, db, size: const Size(1280, 800));
    expect(find.byKey(const Key('open_shift')), findsOneWidget);
    expect(find.byKey(const Key('product_p-air')), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets(
    'offline hanya menampilkan indikator, kasir tetap bisa menambah item',
    (tester) async {
      await _pump(tester, db, size: const Size(1280, 800), online: false);
      expect(find.text('Offline'), findsOneWidget);
      await tester.tap(find.byKey(const Key('product_p-air')));
      await tester.pumpAndSettle();
      expect(find.text('Bayar Rp 5.550'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}
