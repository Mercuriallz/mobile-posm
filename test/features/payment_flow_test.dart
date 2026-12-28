import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/app/providers.dart';
import 'package:mobile_pos/core/config/app_config.dart';
import 'package:mobile_pos/core/errors/app_exception.dart';
import 'package:mobile_pos/core/widgets/ui.dart';
import 'package:mobile_pos/data/api/dtos.dart';
import 'package:mobile_pos/data/api/payment_dtos.dart';
import 'package:mobile_pos/data/api/sync_dtos.dart';
import 'package:mobile_pos/data/api/token_storage.dart';
import 'package:mobile_pos/data/db/app_database.dart';
import 'package:mobile_pos/data/repositories/session_repository.dart';
import 'package:mobile_pos/domain/completed_order.dart';
import 'package:mobile_pos/domain/transaction_calculator.dart';
import 'package:mobile_pos/features/history/refund_dialog.dart';
import 'package:mobile_pos/features/history/shift_history_screen.dart';
import 'package:mobile_pos/features/payment/qris_panel.dart';
import 'package:mobile_pos/features/printer/printer.dart';
import 'package:mobile_pos/features/printer/printer_actions.dart';
import 'package:mobile_pos/features/receipt/send_receipt_dialog.dart';

import '../support/fakes.dart';

const _outlet = OutletDto(
  id: 'o1',
  code: 'KOPI',
  name: 'Kopi Senja Pusat',
  settings: OutletSettingsDto(
    taxPercent: 0,
    taxInclusive: false,
    servicePercent: 0,
  ),
);

const _badPin = AppException(
  code: 'APPROVAL_INVALID',
  message: 'PIN penyetuju salah',
  statusCode: 403,
);

Future<AppDatabase> _seed() async {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      appConfigProvider.overrideWithValue(
        const AppConfig(flavor: Flavor.dev, baseUrl: 'http://x'),
      ),
    ],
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
  await db.batch((b) {
    b.insertAll(db.staffMembers, [
      StaffMembersCompanion.insert(id: 'k', name: 'Kasir Uji', role: 'CASHIER'),
      StaffMembersCompanion.insert(
        id: 'm1',
        name: 'Bu Manajer',
        role: 'MANAGER',
      ),
    ]);
  });
  await container
      .read(shiftRepositoryProvider)
      .open(openingCash: 0, userId: 'u-kasir');
  container.dispose();
  return db;
}

Future<CompletedOrder> _order(AppDatabase db) async {
  final container = ProviderContainer(
    overrides: [databaseProvider.overrideWithValue(db)],
  );
  final calc = TransactionCalculator.calculate(
    const CalcInput(lines: [CalcLine(unitPrice: 5000, qty: 2)]),
  );
  final o = await container
      .read(orderRepositoryProvider)
      .createCashOrder(
        lines: const [
          OrderLineInput(
            id: 'line-1',
            productId: 'p',
            name: 'Air',
            unitPrice: 5000,
            qty: 2,
          ),
        ],
        calc: calc,
        cashReceived: 10000,
        cashierId: 'u-kasir',
        shiftId:
            (await container.read(shiftRepositoryProvider).openShift())!.id,
        outletCode: 'KOPI',
        deviceId: 'dev-1',
        deviceCode: 'D1',
      );
  container.dispose();
  return o;
}

/// Tandai order sudah sampai di server (hapus dari outbox).
Future<void> _markSynced(AppDatabase db) => db.delete(db.outbox).go();

final launched = <Uri>[];

Widget _app(AppDatabase db, FakePaymentsApi api, Widget home) {
  final storage = MemoryTokenStorage();
  return ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      appConfigProvider.overrideWithValue(
        const AppConfig(flavor: Flavor.dev, baseUrl: 'http://x'),
      ),
      tokenStorageProvider.overrideWithValue(storage),
      paymentsApiProvider.overrideWithValue(api),
      externalLauncherProvider.overrideWithValue((uri) async {
        launched.add(uri);
        return true;
      }),
      connectivityCheckProvider.overrideWithValue(
        () async => [ConnectivityResult.wifi],
      ),
      connectivityStreamProvider.overrideWithValue(const Stream.empty()),
    ],
    child: MaterialApp(home: Scaffold(body: home)),
  );
}

Future<void> _tick(WidgetTester t, [int ms = 2500]) async {
  await t.pump(Duration(milliseconds: ms));
  await t.pump();
}

void main() {
  late AppDatabase db;
  late FakePaymentsApi api;

  setUp(() async {
    db = await _seed();
    api = FakePaymentsApi();
  });
  tearDown(() => db.close());

  group('QrisPanel', () {
    late List<String> paid;
    late List<bool> busy;
    Object? saveError;

    Future<void> pumpPanel(WidgetTester t) async {
      paid = [];
      busy = [];
      await t.pumpWidget(
        _app(
          db,
          api,
          QrisPanel(
            total: 11100,
            onBusyChanged: busy.add,
            onPaid: (id) async {
              final err = saveError;
              if (err != null) {
                saveError = null;
                throw err;
              }
              paid.add(id);
            },
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    setUp(() => saveError = null);

    testWidgets(
      'buat tagihan -> tampil QR -> polling sampai lunas -> order disimpan dengan id tagihan',
      (t) async {
        api.statuses = [
          QrisStatus.pending,
          QrisStatus.pending,
          QrisStatus.paid,
        ];
        await pumpPanel(t);
        await t.tap(find.byKey(const Key('qris_create')));
        await t.pump();
        await t.pump();

        expect(find.byKey(const Key('qris_qr')), findsOneWidget);
        expect(find.byKey(const Key('qris_waiting')), findsOneWidget);
        expect(api.created.single.outletId, 'o1');
        expect(api.created.single.amount, 11100);
        expect(paid, isEmpty);

        await _tick(t);
        await _tick(t);
        expect(paid, isEmpty, reason: 'masih pending');
        await _tick(t);
        expect(paid, [api.created.single.id]);
        expect(api.statusCalls, 3);
        await t.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'kedaluwarsa: tombol QR baru membuat tagihan dengan id berbeda',
      (t) async {
        api.statuses = [QrisStatus.expired];
        await pumpPanel(t);
        await t.tap(find.byKey(const Key('qris_create')));
        await t.pump();
        await t.pump();
        await _tick(t);
        expect(find.byKey(const Key('qris_expired')), findsOneWidget);
        expect(paid, isEmpty);

        api.statuses = [QrisStatus.pending];
        await t.tap(find.byKey(const Key('qris_new')));
        await t.pump();
        await t.tap(find.byKey(const Key('qris_create')));
        await t.pump();
        await t.pump();
        expect(api.created, hasLength(2));
        expect(api.created[0].id, isNot(api.created[1].id));
        await t.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'server tak terjangkau: pesan butuh koneksi, mengulang memakai id yang sama (satu tagihan)',
      (t) async {
        api.createError = networkError;
        await pumpPanel(t);
        await t.tap(find.byKey(const Key('qris_create')));
        await t.pump();
        await t.pump();
        expect(find.byKey(const Key('qris_error')), findsOneWidget);
        expect(tester(t, const Key('qris_error')), contains('koneksi'));
        expect(api.created, isEmpty);

        api.createError = null;
        await t.tap(find.byKey(const Key('qris_create')));
        await t.pump();
        await t.pump();
        expect(find.byKey(const Key('qris_qr')), findsOneWidget);
        expect(
          api.attemptedIds.toSet(),
          hasLength(1),
          reason: 'id sama -> server idempoten',
        );
        await t.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'jaringan putus saat polling: tetap menunggu, lalu lunas begitu jaringan pulih',
      (t) async {
        await pumpPanel(t);
        await t.tap(find.byKey(const Key('qris_create')));
        await t.pump();
        await t.pump();
        api.statusError = networkError;
        await _tick(t);
        expect(find.byKey(const Key('qris_waiting')), findsOneWidget);
        expect(paid, isEmpty);

        api.statusError = null;
        api.statuses = [QrisStatus.paid];
        await _tick(t);
        expect(paid, hasLength(1));
        await t.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'sudah lunas tapi order gagal disimpan: id tagihan dipertahankan dan "Simpan ulang" menyimpan',
      (t) async {
        saveError = StateError('disk penuh');
        api.statuses = [QrisStatus.paid];
        await pumpPanel(t);
        await t.tap(find.byKey(const Key('qris_create')));
        await t.pump();
        await t.pump();
        await _tick(t);
        await t.pump();

        expect(paid, isEmpty);
        expect(find.byKey(const Key('qris_retry_save')), findsOneWidget);
        expect(tester(t, const Key('qris_error')), contains('sudah diterima'));

        await t.tap(find.byKey(const Key('qris_retry_save')));
        await t.pump();
        await t.pump();
        expect(paid, [api.created.single.id], reason: 'id tagihan yang sama');
        await t.pumpWidget(const SizedBox());
      },
    );

    testWidgets('sibuk dilaporkan selama tagihan aktif; batalkan melepasnya', (
      t,
    ) async {
      await pumpPanel(t);
      await t.tap(find.byKey(const Key('qris_create')));
      await t.pump();
      await t.pump();
      expect(busy.last, isTrue);
      await t.tap(find.byKey(const Key('qris_cancel')));
      await t.pump();
      expect(busy.last, isFalse);
      expect(find.byKey(const Key('qris_create')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets(
      'flavor dev: tombol simulasi memanggil sandbox-pay lalu lunas',
      (t) async {
        await pumpPanel(t);
        await t.tap(find.byKey(const Key('qris_create')));
        await t.pump();
        await t.pump();
        await t.tap(find.byKey(const Key('qris_simulate')));
        await t.pump();
        await t.pump();
        await t.pump();
        expect(api.sandboxPayCalls, 1);
        expect(paid, hasLength(1));
        await t.pumpWidget(const SizedBox());
      },
    );
  });

  group('RefundDialog', () {
    late Order order;

    Future<void> open(WidgetTester t, {bool synced = true}) async {
      final o = await _order(db);
      if (synced) await _markSynced(db);
      order = (await (db.select(
        db.orders,
      )..where((x) => x.id.equals(o.orderId))).getSingle());
      await t.pumpWidget(
        _app(
          db,
          api,
          Builder(
            builder: (ctx) => TextButton(
              key: const Key('open'),
              onPressed: () async {
                final r = await showRefundDialog(ctx, order);
                resultOf = r;
              },
              child: const Text('buka'),
            ),
          ),
        ),
      );
      await t.tap(find.byKey(const Key('open')));
      await t.pumpAndSettle();
    }

    Future<void> fill(
      WidgetTester t, {
      String pin = '654321',
      String reason = 'Salah pesan',
    }) async {
      await t.enterText(find.byKey(const Key('refund_pin')), pin);
      await t.enterText(find.byKey(const Key('refund_reason')), reason);
      await t.pump();
    }

    setUp(() => resultOf = null);

    testWidgets(
      'hanya manajer yang bisa menyetujui; tombol nonaktif sampai PIN dan alasan valid',
      (t) async {
        await open(t);
        expect(find.text('Bu Manajer'), findsOneWidget);
        expect(find.text('Kasir Uji'), findsNothing);
        FilledButton submit() =>
            t.widget<FilledButton>(find.byKey(const Key('refund_submit')));
        expect(submit().onPressed, isNull);
        await fill(t, pin: '12');
        expect(submit().onPressed, isNull, reason: 'PIN kurang dari 4 digit');
        await fill(t);
        expect(submit().onPressed, isNotNull);
      },
    );

    testWidgets(
      'berhasil: server dipanggil dengan kunci, shift, PIN; refund dicatat lokal; kas shift berkurang',
      (t) async {
        api.refundCashAmount = 10000;
        await open(t);
        await fill(t);
        await t.tap(find.byKey(const Key('refund_submit')));
        await t.pumpAndSettle();

        expect(resultOf, isTrue);
        final call = api.refunds.single;
        expect(call['orderId'], order.id);
        expect(call['approverId'], 'm1');
        expect(call['pin'], '654321');
        expect(call['reason'], 'Salah pesan');
        expect(call['key'], isNotEmpty);
        expect(call['shiftId'], isNotNull);

        final rows = await db.select(db.refunds).get();
        expect(rows.single.orderId, order.id);
        expect(rows.single.cashAmount, 10000);
        expect(rows.single.shiftId, call['shiftId']);
      },
    );

    testWidgets(
      'PIN salah: pesan jelas, PIN dikosongkan, percobaan berikut memakai KUNCI BARU, tidak ada catatan lokal',
      (t) async {
        api.refundError = _badPin;
        await open(t);
        await fill(t, pin: '111111');
        await t.tap(find.byKey(const Key('refund_submit')));
        await t.pumpAndSettle();
        expect(
          tester(t, const Key('refund_error')),
          contains('PIN manajer salah'),
        );
        expect(await db.select(db.refunds).get(), isEmpty);
        expect(resultOf, isNull, reason: 'dialog tetap terbuka');

        api.refundError = null;
        await fill(t);
        await t.tap(find.byKey(const Key('refund_submit')));
        await t.pumpAndSettle();
        expect(resultOf, isTrue);
        expect(api.refunds, hasLength(2));
        expect(api.refunds[0]['key'], isNot(api.refunds[1]['key']));
      },
    );

    testWidgets(
      'jaringan putus: pesan butuh koneksi dan percobaan ulang memakai KUNCI YANG SAMA',
      (t) async {
        api.refundError = networkError;
        await open(t);
        await fill(t);
        await t.tap(find.byKey(const Key('refund_submit')));
        await t.pumpAndSettle();
        expect(tester(t, const Key('refund_error')), contains('koneksi'));
        expect(await db.select(db.refunds).get(), isEmpty);

        api.refundError = null;
        await t.tap(find.byKey(const Key('refund_submit')));
        await t.pumpAndSettle();
        expect(api.refunds, hasLength(2));
        expect(api.refunds[0]['key'], api.refunds[1]['key']);
        expect(resultOf, isTrue);
      },
    );

    testWidgets(
      'order belum tersinkron: server tidak dipanggil, pesan menunggu sinkron',
      (t) async {
        await open(t, synced: false); // outbox masih berisi order.completed
        await fill(t);
        await t.tap(find.byKey(const Key('refund_submit')));
        await t.pumpAndSettle();
        expect(api.refunds, isEmpty);
        expect(
          tester(t, const Key('refund_error')),
          contains('belum terkirim'),
        );
      },
    );

    testWidgets(
      'sudah di-refund di tempat lain (409): tampilan lokal diselaraskan tanpa mengubah kas',
      (t) async {
        api.refundError = const AppException(
          code: 'ORDER_NOT_REFUNDABLE',
          message: 'sudah',
          statusCode: 409,
        );
        await open(t);
        await fill(t);
        await t.tap(find.byKey(const Key('refund_submit')));
        await t.pumpAndSettle();
        final rows = await db.select(db.refunds).get();
        expect(rows.single.cashAmount, 0);
        expect(
          tester(t, const Key('refund_error')),
          contains('sudah di-refund'),
        );
      },
    );
  });

  group('Riwayat transaksi', () {
    testWidgets(
      'ketuk transaksi: aksi kirim struk dan refund; setelah refund ditandai dan refund dinonaktifkan',
      (t) async {
        final o = await _order(db);
        await _markSynced(db);
        await t.pumpWidget(_app(db, api, const ShiftHistoryScreen()));
        await t.pumpAndSettle();

        expect(find.byKey(Key('order_${o.receiptNo}')), findsOneWidget);
        expect(find.textContaining('Di-refund'), findsNothing);

        await t.tap(find.byKey(Key('order_${o.receiptNo}')));
        await t.pumpAndSettle();
        expect(find.byKey(const Key('action_send_receipt')), findsOneWidget);
        expect(
          t.widget<InfoTile>(find.byKey(const Key('action_refund'))).onTap,
          isNotNull,
        );
        await t.tapAt(const Offset(10, 10)); // tutup sheet
        await t.pumpAndSettle();

        await t.runAsync(
          () => db
              .into(db.refunds)
              .insert(
                RefundsCompanion.insert(
                  id: 'r1',
                  orderId: o.orderId,
                  amount: 10000,
                  cashAmount: 10000,
                  reason: 'x',
                  approvedById: 'm1',
                  refundedAt: DateTime.now(),
                ),
              ),
        );
        await t.pump(const Duration(milliseconds: 100));
        await t.pumpAndSettle();
        expect(find.textContaining('Di-refund'), findsOneWidget);
        await t.tap(find.byKey(Key('order_${o.receiptNo}')));
        await t.pumpAndSettle();
        expect(
          t.widget<InfoTile>(find.byKey(const Key('action_refund'))).onTap,
          isNull,
        );
        await t.pumpWidget(const SizedBox());
        await t.pumpAndSettle();
      },
    );
  });

  group('PrintReceiptButton', () {
    testWidgets(
      'hasil cetak tampil di tempat; gagal bisa dicoba lagi; struk memuat alamat dan penutup',
      (t) async {
        final order = await _order(db);
        await db
            .update(db.localOutlets)
            .write(
              const LocalOutletsCompanion(
                address: Value('Jl. Mawar 1'),
                receiptFooter: Value('Sampai jumpa'),
              ),
            );
        final printer = _FakePrinter()
          ..error = const PrinterException('Printer tidak tersambung.');
        await t.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWithValue(db),
              receiptPrinterProvider.overrideWithValue(printer),
              savedPrinterProvider.overrideWith(
                (ref) async => const PrinterDevice(address: 'a', name: 'RPP'),
              ),
            ],
            child: MaterialApp(
              home: Scaffold(body: PrintReceiptButton(orderId: order.orderId)),
            ),
          ),
        );
        await t.tap(find.byKey(const Key('print_receipt')));
        await t.pumpAndSettle();
        expect(
          tester(t, const Key('print_result')),
          contains('tidak tersambung'),
        );

        printer.error = null;
        await t.tap(find.byKey(const Key('print_receipt')));
        await t.pumpAndSettle();
        expect(tester(t, const Key('print_result')), 'Dicetak di RPP.');
        expect(find.text('Cetak lagi'), findsOneWidget);
        final text = String.fromCharCodes(printer.printed.single);
        expect(text, contains('Jl. Mawar 1'));
        expect(text, contains('Sampai jumpa'));
        await t.pumpWidget(const SizedBox());
        await t.pumpAndSettle();
      },
    );
  });

  group('SendReceiptDialog', () {
    late CompletedOrder order;

    setUp(launched.clear);

    Future<void> open(
      WidgetTester t, {
      bool synced = true,
      Duration syncWait = const Duration(milliseconds: 600),
    }) async {
      order = await _order(db);
      if (synced) await _markSynced(db);
      await t.pumpWidget(
        _app(
          db,
          api,
          SendReceiptDialog(
            orderId: order.orderId,
            receiptNo: order.receiptNo,
            syncWait: syncWait,
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    testWidgets(
      'nomor HP: membuka wa.me dengan teks struk, tanpa server walau belum sinkron',
      (t) async {
        await open(t, synced: false);
        await t.enterText(
          find.byKey(const Key('receipt_target')),
          '0812-3456-7890',
        );
        await t.tap(find.byKey(const Key('receipt_send')));
        await t.pumpAndSettle();
        final uri = launched.single;
        expect(uri.host, 'wa.me');
        expect(uri.path, '/6281234567890');
        final text = uri.queryParameters['text']!;
        expect(text, contains('*Kopi Senja Pusat*'));
        expect(text, contains(order.receiptNo));
        expect(text, contains('2x Air  Rp 10.000'));
        expect(text, contains('*Total: Rp 10.000*'));
        expect(api.receipts, isEmpty);
        expect(find.byKey(const Key('receipt_sent')), findsOneWidget);
      },
    );

    testWidgets('nomor terlalu pendek ditolak', (t) async {
      await open(t);
      await t.enterText(find.byKey(const Key('receipt_target')), '0812');
      await t.tap(find.byKey(const Key('receipt_send')));
      await t.pumpAndSettle();
      expect(launched, isEmpty);
      expect(tester(t, const Key('receipt_error')), contains('valid'));
    });

    testWidgets(
      'terkirim: memanggil server dengan kunci dan menampilkan tujuan yang dinormalkan',
      (t) async {
        await open(t);
        await t.enterText(find.byKey(const Key('receipt_target')), 'a@b.id');
        await t.tap(find.byKey(const Key('receipt_send')));
        await t.pumpAndSettle();
        expect(api.receipts.single['orderId'], order.orderId);
        expect(api.receipts.single['target'], 'a@b.id');
        expect(api.receipts.single['key'], isNotEmpty);
        expect(find.byKey(const Key('receipt_sent')), findsOneWidget);
      },
    );

    testWidgets(
      'order belum tersinkron dan tetap tertahan: pesan jelas, server tidak dipanggil',
      (t) async {
        await open(t, synced: false);
        await t.enterText(find.byKey(const Key('receipt_target')), 'a@b.id');
        await t.tap(find.byKey(const Key('receipt_send')));
        await t.pump();
        await t.pump(const Duration(seconds: 2));
        await t.pumpAndSettle();
        expect(api.receipts, isEmpty);
        expect(
          tester(t, const Key('receipt_error')),
          contains('belum terkirim'),
        );
      },
    );

    testWidgets(
      'jaringan putus memakai kunci sama; validasi gagal memakai kunci baru',
      (t) async {
        await open(t);
        await t.enterText(find.byKey(const Key('receipt_target')), 'a@b.id');

        api.receiptError = networkError;
        await t.tap(find.byKey(const Key('receipt_send')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const Key('receipt_send')));
        await t.pumpAndSettle();
        expect(api.receipts[0]['key'], api.receipts[1]['key']);

        api.receiptError = const AppException(
          code: 'VALIDATION_FAILED',
          message: 'x',
          statusCode: 400,
        );
        await t.tap(find.byKey(const Key('receipt_send')));
        await t.pumpAndSettle();
        expect(tester(t, const Key('receipt_error')), contains('valid'));
        api.receiptError = null;
        await t.tap(find.byKey(const Key('receipt_send')));
        await t.pumpAndSettle();
        expect(
          api.receipts[2]['key'],
          api.receipts[1]['key'],
          reason: 'percobaan ke-3 masih kunci lama (gagal jaringan)',
        );
        expect(
          api.receipts[3]['key'],
          isNot(api.receipts[2]['key']),
          reason: 'setelah gagal validasi kunci diganti',
        );
      },
    );
  });
}

bool? resultOf;

String tester(WidgetTester t, Key k) =>
    t.widget<Text>(find.byKey(k)).data ?? '';

class _FakePrinter implements ReceiptPrinter {
  Object? error;
  final printed = <List<int>>[];

  @override
  Future<List<PrinterDevice>> paired() async => const [];

  @override
  Future<void> printBytes(String address, List<int> bytes) async {
    final e = error;
    if (e != null) throw e;
    printed.add(bytes);
  }
}
