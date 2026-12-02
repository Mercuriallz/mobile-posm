import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_pos/data/api/dtos.dart';
import 'package:mobile_pos/data/db/app_database.dart';
import 'package:mobile_pos/data/repositories/catalog_repository.dart';
import 'package:mobile_pos/data/repositories/session_repository.dart';

const outletA = 'outlet-a';
const outletB = 'outlet-b';

ProductDto product({
  String id = 'p1',
  int price = 18000,
  List<VariantDto> variants = const [],
  List<ProductModifierGroupDto> groups = const [],
  List<OutletPriceDto> prices = const [],
  bool isActive = true,
}) => ProductDto(
  id: id,
  categoryId: 'c1',
  name: 'Es Kopi Susu',
  price: price,
  isActive: isActive,
  variants: variants,
  modifierGroups: groups,
  outletPrices: prices,
);

ModifierGroupDto group({List<ModifierOptionDto>? options}) => ModifierGroupDto(
  id: 'g1',
  name: 'Level Gula',
  required: true,
  minSelect: 1,
  maxSelect: 1,
  options:
      options ??
      const [
        ModifierOptionDto(id: 'o1', groupId: 'g1', name: 'Normal'),
        ModifierOptionDto(id: 'o2', groupId: 'g1', name: 'Less sugar'),
      ],
);

void main() {
  late AppDatabase db;
  late CatalogRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = CatalogRepository(db);
  });
  tearDown(() => db.close());

  test('upsert kategori + soft delete yang hilang dari snapshot', () async {
    await repo.replaceCategories(const [
      CategoryDto(id: 'c1', name: 'Minuman', sortOrder: 2),
      CategoryDto(id: 'c2', name: 'Makanan', sortOrder: 1),
    ]);
    expect((await repo.watchCategories().first).map((c) => c.name), [
      'Makanan',
      'Minuman',
    ]);

    await repo.replaceCategories(const [
      CategoryDto(id: 'c1', name: 'Minuman Dingin', sortOrder: 2),
    ]);
    final cats = await repo.watchCategories().first;
    expect(cats.map((c) => c.name), ['Minuman Dingin']);
    // Baris tidak dihapus fisik, hanya ditandai.
    final raw = await db.select(db.categories).get();
    expect(raw.length, 2);
    expect(raw.firstWhere((c) => c.id == 'c2').deletedAt, isNotNull);
  });

  test('upsert produk idempoten dan memperbarui harga dasar', () async {
    await repo.upsertProductDetail(product());
    await repo.upsertProductDetail(product(price: 20000));
    expect((await db.select(db.products).get()).length, 1);
    final list = await repo.loadSellable(outletId: outletA);
    expect(list.single.price, 20000);
  });

  test('harga outlet: override per outlet, price null = harga dasar', () async {
    await repo.upsertProductDetail(
      product(
        prices: const [
          OutletPriceDto(
            id: 'op1',
            outletId: outletA,
            productId: 'p1',
            price: 19000,
          ),
          OutletPriceDto(
            id: 'op2',
            outletId: outletB,
            productId: 'p1',
          ), // price null
        ],
      ),
    );
    expect((await repo.loadSellable(outletId: outletA)).single.price, 19000);
    expect((await repo.loadSellable(outletId: outletB)).single.price, 18000);
    expect(
      (await repo.loadSellable(outletId: 'outlet-lain')).single.price,
      18000,
    );
  });

  test('isAvailable=false menyembunyikan produk hanya di outlet itu', () async {
    await repo.upsertProductDetail(
      product(
        prices: const [
          OutletPriceDto(
            id: 'op1',
            outletId: outletA,
            productId: 'p1',
            isAvailable: false,
          ),
        ],
      ),
    );
    expect(await repo.loadSellable(outletId: outletA), isEmpty);
    expect(await repo.loadSellable(outletId: outletB), hasLength(1));
  });

  test('varian: harga efektif + varian tidak tersedia disembunyikan', () async {
    await repo.upsertProductDetail(
      product(
        variants: const [
          VariantDto(id: 'v1', productId: 'p1', name: 'Reguler', price: 18000),
          VariantDto(
            id: 'v2',
            productId: 'p1',
            name: 'Large',
            price: 23000,
            sortOrder: 1,
          ),
        ],
        prices: const [
          OutletPriceDto(
            id: 'op1',
            outletId: outletA,
            productId: 'p1',
            variantId: 'v1',
            price: 17000,
          ),
          OutletPriceDto(
            id: 'op2',
            outletId: outletA,
            productId: 'p1',
            variantId: 'v2',
            isAvailable: false,
          ),
        ],
      ),
    );
    final a = (await repo.loadSellable(outletId: outletA)).single;
    expect(a.hasVariants, isTrue);
    expect(a.price, 17000);
    expect(a.maxPrice, isNull); // hanya satu varian tersedia
    final detailA = await repo.productDetail(
      productId: 'p1',
      outletId: outletA,
    );
    expect(detailA!.variants.map((v) => v.name), ['Reguler']);

    final b = (await repo.loadSellable(outletId: outletB)).single;
    expect(b.price, 18000);
    expect(b.maxPrice, 23000);
  });

  test('semua varian tidak tersedia -> produk disembunyikan', () async {
    await repo.upsertProductDetail(
      product(
        variants: const [
          VariantDto(id: 'v1', productId: 'p1', name: 'Reguler', price: 18000),
        ],
        prices: const [
          OutletPriceDto(
            id: 'op1',
            outletId: outletA,
            productId: 'p1',
            variantId: 'v1',
            isAvailable: false,
          ),
        ],
      ),
    );
    expect(await repo.loadSellable(outletId: outletA), isEmpty);
  });

  test(
    'modifier: grup, opsi, tautan tersimpan; opsi yang hilang di-soft-delete',
    () async {
      final link = ProductModifierGroupDto(
        id: 'l1',
        productId: 'p1',
        groupId: 'g1',
        group: group(),
      );
      await repo.upsertProductDetail(product(groups: [link]));
      var d = await repo.productDetail(productId: 'p1', outletId: outletA);
      expect(d!.modifierGroups.single.options.map((o) => o.name), [
        'Normal',
        'Less sugar',
      ]);
      expect(d.modifierGroups.single.rule.effectiveMin, 1);
      expect(
        (await repo.loadSellable(outletId: outletA)).single.hasModifiers,
        isTrue,
      );

      final link2 = ProductModifierGroupDto(
        id: 'l1',
        productId: 'p1',
        groupId: 'g1',
        group: group(
          options: const [
            ModifierOptionDto(id: 'o1', groupId: 'g1', name: 'Normal'),
          ],
        ),
      );
      await repo.upsertProductDetail(product(groups: [link2]));
      d = await repo.productDetail(productId: 'p1', outletId: outletA);
      expect(d!.modifierGroups.single.options.map((o) => o.name), ['Normal']);

      // Tautan dilepas -> produk tidak lagi punya modifier.
      await repo.upsertProductDetail(product());
      expect(
        (await repo.productDetail(
          productId: 'p1',
          outletId: outletA,
        ))!.modifierGroups,
        isEmpty,
      );
    },
  );

  test('outlet_prices yang dihapus di server ditandai deletedAt', () async {
    await repo.upsertProductDetail(
      product(
        prices: const [
          OutletPriceDto(
            id: 'op1',
            outletId: outletA,
            productId: 'p1',
            price: 19000,
          ),
        ],
      ),
    );
    await repo.upsertProductDetail(product()); // override dicabut
    expect((await repo.loadSellable(outletId: outletA)).single.price, 18000);
    expect(
      (await db.select(db.outletPrices).get()).single.deletedAt,
      isNotNull,
    );
  });

  test(
    'produk hilang dari daftar server -> soft delete beserta anak',
    () async {
      await repo.upsertProductDetail(
        product(
          variants: const [
            VariantDto(
              id: 'v1',
              productId: 'p1',
              name: 'Reguler',
              price: 18000,
            ),
          ],
        ),
      );
      await repo.upsertProductDetail(product(id: 'p2'));
      await repo.softDeleteProductsNotIn({'p2'});
      final list = await repo.loadSellable(outletId: outletA);
      expect(list.map((p) => p.id), ['p2']);
      expect((await db.select(db.variants).get()).single.deletedAt, isNotNull);
    },
  );

  test('produk nonaktif tidak tampil; pencarian nama/SKU', () async {
    await repo.upsertProductDetail(product(id: 'p1'));
    await repo.upsertProductDetail(product(id: 'p2', isActive: false));
    expect((await repo.loadSellable(outletId: outletA)).map((p) => p.id), [
      'p1',
    ]);
    expect(
      await repo.loadSellable(outletId: outletA, query: 'kopi'),
      hasLength(1),
    );
    expect(await repo.loadSellable(outletId: outletA, query: 'teh'), isEmpty);
  });

  test('stream watchSellable menyala ulang saat data berubah', () async {
    final stream = repo.watchSellable(outletId: outletA);
    final emissions = <int>[];
    final sub = stream.listen((l) => emissions.add(l.length));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await repo.upsertProductDetail(product());
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await sub.cancel();
    expect(emissions.first, 0);
    expect(emissions.last, 1);
  });

  test('session: activate menyimpan pajak/service dalam basis poin', () async {
    final session = SessionRepository(db);
    await session.activate(
      outlet: const OutletDto(
        id: outletA,
        code: 'KOPI',
        name: 'Kopi Senja',
        settings: OutletSettingsDto(
          taxPercent: 11,
          taxInclusive: false,
          servicePercent: 2.5,
        ),
      ),
      deviceName: 'Kasir 1',
    );
    final cfg = await session.watchActiveOutlet().first;
    expect(cfg!.taxBps, 1100);
    expect(cfg.serviceBps, 250);
    expect(cfg.taxInclusive, isFalse);
    expect(await session.deviceName(), 'Kasir 1');
  });
}
