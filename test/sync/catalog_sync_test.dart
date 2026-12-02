import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/data/api/dtos.dart';
import 'package:mobile_pos/data/api/sync_dtos.dart';
import 'package:mobile_pos/data/db/app_database.dart';
import 'package:mobile_pos/data/repositories/catalog_repository.dart';
import 'package:mobile_pos/data/repositories/session_repository.dart';
import 'package:mobile_pos/sync/catalog_sync.dart';
import 'package:mobile_pos/sync/master_data_store.dart';

import '../support/fakes.dart';

const outletId = 'out-1';

Map<String, dynamic> outletRow({num tax = 11}) => {
  'id': outletId,
  'code': 'KEDA',
  'name': 'Kedai',
  'address': null,
  'phone': null,
  'timezone': 'Asia/Jakarta',
  'settings': {'taxPercent': tax, 'taxInclusive': false},
  'deletedAt': null,
  'version': 2,
};

Map<String, dynamic> productRow(String id, String name, int price) => {
  'id': id,
  'categoryId': 'c1',
  'name': name,
  'description': null,
  'sku': null,
  'barcode': null,
  'price': price,
  'cost': 0,
  'imageUrl': null,
  'isActive': true,
  'deletedAt': null,
  'version': 1,
};

SyncChange change(
  String entity,
  String op,
  int seq,
  Map<String, dynamic> data,
) => SyncChange(entity: entity, op: op, seq: seq, data: data);

void main() {
  late AppDatabase db;
  late FakeSyncApi api;
  late CatalogSync sync;
  late SessionRepository session;
  late CatalogRepository catalog;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    api = FakeSyncApi();
    session = SessionRepository(db);
    catalog = CatalogRepository(db);
    await session.activate(
      outlet: const OutletDto(id: outletId, code: 'KEDA', name: 'Kedai'),
      deviceName: 'Kasir 1',
      device: const DeviceDto(
        id: 'dev',
        code: 'D1',
        name: 'Kasir 1',
        outletId: outletId,
      ),
    );
    sync = CatalogSync(
      api: api,
      store: MasterDataStore(db),
      session: session,
      clock: () => DateTime.utc(2026, 12, 2),
    );
  });
  tearDown(() => db.close());

  BootstrapSnapshot snapshot({int cursor = 10}) => BootstrapSnapshot(
    cursor: cursor,
    byEntity: {
      'outlet': [outletRow()],
      'staff': [
        {
          'id': 'u1',
          'name': 'Kasir Uji',
          'role': 'CASHIER',
          'isActive': true,
          'pinHash': r'$argon2id$x',
        },
        {
          'id': 'u0',
          'name': 'Pemilik',
          'role': 'OWNER',
          'isActive': true,
          'pinHash': null,
        },
      ],
      'category': [
        {
          'id': 'c1',
          'name': 'Minuman',
          'sortOrder': 0,
          'deletedAt': null,
          'version': 1,
        },
      ],
      'product': [
        productRow('p1', 'Air Mineral', 5000),
        productRow('p2', 'Es Kopi', 18000),
      ],
      'variant': [
        {
          'id': 'v1',
          'productId': 'p2',
          'name': 'Large',
          'sku': null,
          'barcode': null,
          'price': 23000,
          'isActive': true,
          'sortOrder': 0,
          'deletedAt': null,
          'version': 1,
        },
      ],
      'modifierGroup': [
        {
          'id': 'g1',
          'name': 'Gula',
          'required': true,
          'minSelect': 1,
          'maxSelect': 1,
          'sortOrder': 0,
          'deletedAt': null,
          'version': 1,
        },
      ],
      'modifierOption': [
        {
          'id': 'o1',
          'groupId': 'g1',
          'name': 'Normal',
          'priceDelta': 0,
          'isActive': true,
          'sortOrder': 0,
          'deletedAt': null,
          'version': 1,
        },
      ],
      'productModifierGroup': [
        {
          'id': 'l1',
          'productId': 'p2',
          'groupId': 'g1',
          'sortOrder': 0,
          'deletedAt': null,
          'version': 1,
        },
      ],
      'outletPrice': [
        {
          'id': 'op1',
          'outletId': outletId,
          'productId': 'p1',
          'variantId': null,
          'price': 6000,
          'isAvailable': true,
          'deletedAt': null,
          'version': 1,
        },
      ],
    },
  );

  test('tanpa kursor: bootstrap lalu pull dari kursor snapshot; kursor tersimpan di kv', () async {
    api.bootstrapResult = snapshot(cursor: 10);
    api.pullPages.add(
      const PullPage(changes: [], nextCursor: 10, hasMore: false),
    );
    final r = await sync.run();
    expect(r.bootstrapped, isTrue);
    expect(api.bootstrapCalls, 1);
    expect(api.pullCursors, [10]);
    expect(await session.syncCursor(), 10);
    expect(await db.select(db.staffMembers).get(), hasLength(2));
    final list = await catalog.loadSellable(outletId: outletId);
    expect(list.firstWhere((p) => p.id == 'p1').price, 6000); // harga outlet
    expect(list.firstWhere((p) => p.id == 'p2').hasModifiers, isTrue);
    final cfg = await session.watchActiveOutlet().first;
    expect(cfg!.taxBps, 1100);
  });

  test('dengan kursor: tidak bootstrap; pull berhalaman sampai hasMore=false, kursor maju per halaman', () async {
    api.bootstrapResult = snapshot(cursor: 10);
    api.pullPages.add(
      const PullPage(changes: [], nextCursor: 10, hasMore: false),
    );
    await sync.run();

    api.pullPages
      ..add(
        PullPage(
          changes: [
            change('product', 'upsert', 11, productRow('p3', 'Roti', 9000)),
          ],
          nextCursor: 11,
          hasMore: true,
        ),
      )
      ..add(
        PullPage(
          changes: [
            change('product', 'upsert', 12, productRow('p4', 'Teh', 4000)),
          ],
          nextCursor: 12,
          hasMore: false,
        ),
      );
    final r = await sync.run();
    expect(r.bootstrapped, isFalse);
    expect(api.bootstrapCalls, 1);
    expect(api.pullCursors, [10, 10, 11]);
    expect(r.changes, 2);
    expect(await session.syncCursor(), 12);
    expect(
      (await catalog.loadSellable(outletId: outletId)).map((p) => p.id),
      containsAll(['p3', 'p4']),
    );
  });

  test('upsert idempoten (baris sama dua kali) dan memperbarui; delete = soft delete & aman bila baris tak ada', () async {
    final store = MasterDataStore(db);
    final up = [change('product', 'upsert', 1, productRow('p1', 'Air', 5000))];
    await store.applyChanges(up, nextCursor: 1);
    await store.applyChanges(up, nextCursor: 1); // diulang
    expect(await db.select(db.products).get(), hasLength(1));

    await store.applyChanges([
      change('product', 'upsert', 2, productRow('p1', 'Air Putih', 5500)),
    ], nextCursor: 2);
    expect((await db.select(db.products).getSingle()).name, 'Air Putih');

    await store.applyChanges([
      change('product', 'delete', 3, {'id': 'p1'}),
      change('product', 'delete', 4, {
        'id': 'tidak-ada',
      }), // tidak ada: tidak error
      change('staff', 'upsert', 5, {
        'id': 'u1',
        'name': 'A',
        'role': 'CASHIER',
        'isActive': true,
        'pinHash': 'h',
      }),
      change('staff', 'delete', 6, {'id': 'u1'}),
      change('category', 'upsert', 7, {
        'id': 'c9',
        'name': 'X',
        'sortOrder': 0,
        'deletedAt': null,
        'version': 1,
      }),
      change('category', 'delete', 8, {'id': 'c9'}),
      change('entitasBaru', 'upsert', 9, {
        'id': 'z',
      }), // entitas tak dikenal diabaikan
    ], nextCursor: 9);
    expect((await db.select(db.products).getSingle()).deletedAt, isNotNull);
    expect(await db.select(db.staffMembers).get(), isEmpty);
    expect((await db.select(db.categories).getSingle()).deletedAt, isNotNull);
    expect(await catalog.loadSellable(outletId: outletId), isEmpty);
    expect(await session.syncCursor(), 9);
  });

  test('perubahan diterapkan menurut urutan seq walau datang acak', () async {
    final store = MasterDataStore(db);
    await store.applyChanges([
      change('product', 'delete', 3, {'id': 'p1'}),
      change('product', 'upsert', 1, productRow('p1', 'Air', 5000)),
      change('product', 'upsert', 2, productRow('p1', 'Air 2', 5000)),
    ], nextCursor: 3);
    final p = await db.select(db.products).getSingle();
    expect(p.name, 'Air 2');
    expect(p.deletedAt, isNotNull);
  });

  test('staf berubah lewat pull (PIN/aktif) dan perubahan pajak outlet ikut terapkan', () async {
    api.bootstrapResult = snapshot();
    api.pullPages
      ..add(const PullPage(changes: [], nextCursor: 10, hasMore: false))
      ..add(
        PullPage(
          changes: [
            change('staff', 'upsert', 11, {
              'id': 'u1',
              'name': 'Kasir Uji',
              'role': 'CASHIER',
              'isActive': false,
              'pinHash': 'baru',
            }),
            change('outlet', 'upsert', 12, outletRow(tax: 10)),
          ],
          nextCursor: 12,
          hasMore: false,
        ),
      );
    await sync.run();
    await sync.run();
    final u = await session.staffById('u1');
    expect(u!.isActive, isFalse);
    expect(u.pinHash, 'baru');
    expect((await session.watchActiveOutlet().first)!.taxBps, 1000);
  });

  test('bootstrap ulang mengganti data master tetapi tidak menyentuh transaksi/outbox', () async {
    api.bootstrapResult = snapshot();
    api.pullPages.add(
      const PullPage(changes: [], nextCursor: 10, hasMore: false),
    );
    await sync.run();
    await db
        .into(db.kvEntries)
        .insertOnConflictUpdate(
          KvEntriesCompanion.insert(key: 'x', value: '1'),
        );
    await MasterDataStore(db).applyBootstrap(
      BootstrapSnapshot(
        cursor: 20,
        byEntity: {
          'product': [productRow('p9', 'Baru', 1000)],
        },
      ),
    );
    expect((await db.select(db.products).get()).map((p) => p.id), ['p9']);
    expect(await db.select(db.staffMembers).get(), isEmpty);
    expect(
      (await db.select(db.kvEntries).get()).any((e) => e.key == 'x'),
      isTrue,
    );
  });
}
