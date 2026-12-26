import 'package:drift/drift.dart';

import '../../domain/modifier_rules.dart';
import '../api/dtos.dart';
import '../db/app_database.dart';
import 'catalog_models.dart';

/// Satu-satunya pintu UI ke data katalog. UI tidak memanggil API; hanya membaca
/// Drift lewat repository ini. Penulisan hanya dilakukan oleh sinkronisasi.
class CatalogRepository {
  CatalogRepository(this._db);
  final AppDatabase _db;

  // ---------------------------------------------------------------- Baca (stream)

  Stream<List<Category>> watchCategories() {
    return (_db.select(_db.categories)
          ..where((c) => c.deletedAt.isNull())
          ..orderBy([
            (c) => OrderingTerm.asc(c.sortOrder),
            (c) => OrderingTerm.asc(c.name),
          ]))
        .watch();
  }

  /// Produk yang bisa dijual di [outletId], reaktif terhadap perubahan tabel terkait.
  Stream<List<SellableProduct>> watchSellable({
    required String outletId,
    String? categoryId,
    String query = '',
    bool includeUnavailable = false,
  }) {
    // Pemicu: query ringan yang membaca semua tabel terkait agar stream menyala ulang.
    final trigger = _db.customSelect(
      // SQL harus unik: drift berbagi satu stream untuk query yang teksnya sama (readsFrom ikut yang pertama).
      'SELECT 1 AS trigger_catalog',
      readsFrom: {
        _db.products,
        _db.variants,
        _db.outletPrices,
        _db.modifierGroups,
        _db.productModifierGroups,
      },
    );
    return trigger.watch().asyncMap(
      (_) => loadSellable(
        outletId: outletId,
        categoryId: categoryId,
        query: query,
        includeUnavailable: includeUnavailable,
      ),
    );
  }

  Future<List<SellableProduct>> loadSellable({
    required String outletId,
    String? categoryId,
    String query = '',
    bool includeUnavailable = false,
  }) async {
    final q = query.trim().toLowerCase();
    final products =
        await (_db.select(_db.products)
              ..where((p) => p.deletedAt.isNull() & p.isActive.equals(true))
              ..orderBy([(p) => OrderingTerm.asc(p.name)]))
            .get();
    final variants = await (_db.select(
      _db.variants,
    )..where((v) => v.deletedAt.isNull() & v.isActive.equals(true))).get();
    final overrides = await (_db.select(
      _db.outletPrices,
    )..where((o) => o.deletedAt.isNull() & o.outletId.equals(outletId))).get();
    final links = await (_db.select(
      _db.productModifierGroups,
    )..where((l) => l.deletedAt.isNull())).get();

    final variantsByProduct = <String, List<Variant>>{};
    for (final v in variants) {
      variantsByProduct.putIfAbsent(v.productId, () => []).add(v);
    }
    final overrideByKey = <String, OutletOverride>{
      for (final o in overrides)
        '${o.productId}|${o.variantId ?? ''}': OutletOverride(
          price: o.price,
          isAvailable: o.isAvailable,
        ),
    };
    final modifierProducts = {for (final l in links) l.productId};

    final out = <SellableProduct>[];
    for (final p in products) {
      if (categoryId != null && p.categoryId != categoryId) continue;
      if (q.isNotEmpty &&
          !(p.name.toLowerCase().contains(q) ||
              (p.sku?.toLowerCase() == q) ||
              (p.barcode?.toLowerCase() == q))) {
        continue;
      }
      final productOverride = overrideByKey['${p.id}|'];
      final vs = variantsByProduct[p.id] ?? const <Variant>[];
      if (productOverride?.isAvailable == false) {
        if (includeUnavailable) {
          out.add(
            SellableProduct(
              id: p.id,
              name: p.name,
              categoryId: p.categoryId,
              imageUrl: p.imageUrl,
              price: productOverride?.price ?? p.price,
              hasVariants: vs.isNotEmpty,
              hasModifiers: modifierProducts.contains(p.id),
              isAvailable: false,
            ),
          );
        }
        continue;
      }
      if (vs.isEmpty) {
        final r = CatalogPricing.forProduct(
          basePrice: p.price,
          productOverride: productOverride,
        );
        if (!r.isAvailable) continue;
        out.add(
          SellableProduct(
            id: p.id,
            name: p.name,
            categoryId: p.categoryId,
            imageUrl: p.imageUrl,
            price: r.price,
            hasVariants: false,
            hasModifiers: modifierProducts.contains(p.id),
          ),
        );
      } else {
        final prices = <int>[];
        for (final v in vs) {
          final r = CatalogPricing.forVariant(
            variantPrice: v.price,
            variantOverride: overrideByKey['${p.id}|${v.id}'],
            productOverride: productOverride,
          );
          if (r.isAvailable) prices.add(r.price);
        }
        if (prices.isEmpty) continue;
        prices.sort();
        out.add(
          SellableProduct(
            id: p.id,
            name: p.name,
            categoryId: p.categoryId,
            imageUrl: p.imageUrl,
            price: prices.first,
            maxPrice: prices.last == prices.first ? null : prices.last,
            hasVariants: true,
            hasModifiers: modifierProducts.contains(p.id),
          ),
        );
      }
    }
    // Yang ditandai habis diletakkan di akhir.
    return [
      ...out.where((p) => p.isAvailable),
      ...out.where((p) => !p.isAvailable),
    ];
  }

  /// Terapkan hasil "tandai habis" dari server tanpa menunggu pull berikutnya.
  Future<void> applyAvailability(OutletPriceDto o) async {
    await _db.transaction(() async {
      await (_db.update(_db.outletPrices)..where(
            (t) =>
                t.outletId.equals(o.outletId) &
                t.productId.equals(o.productId) &
                t.variantId.isNull() &
                t.id.equals(o.id).not() &
                t.deletedAt.isNull(),
          ))
          .write(OutletPricesCompanion(deletedAt: Value(DateTime.now())));
      await _db
          .into(_db.outletPrices)
          .insertOnConflictUpdate(
            OutletPricesCompanion.insert(
              id: o.id,
              outletId: o.outletId,
              productId: o.productId,
              price: Value(o.price),
              isAvailable: Value(o.isAvailable),
              version: Value(o.version),
              deletedAt: const Value(null),
            ),
          );
    });
  }

  /// Detail untuk sheet konfigurasi (varian efektif + grup modifier aktif).
  Future<ProductDetailView?> productDetail({
    required String productId,
    required String outletId,
  }) async {
    final p =
        await (_db.select(_db.products)
              ..where((t) => t.id.equals(productId) & t.deletedAt.isNull()))
            .getSingleOrNull();
    if (p == null) return null;
    final overrides =
        await (_db.select(_db.outletPrices)..where(
              (o) =>
                  o.deletedAt.isNull() &
                  o.outletId.equals(outletId) &
                  o.productId.equals(productId),
            ))
            .get();
    final byKey = {
      for (final o in overrides)
        o.variantId ?? '': OutletOverride(
          price: o.price,
          isAvailable: o.isAvailable,
        ),
    };
    final vs =
        await (_db.select(_db.variants)
              ..where(
                (v) =>
                    v.productId.equals(productId) &
                    v.deletedAt.isNull() &
                    v.isActive.equals(true),
              )
              ..orderBy([
                (v) => OrderingTerm.asc(v.sortOrder),
                (v) => OrderingTerm.asc(v.id),
              ]))
            .get();
    final variantOptions = <VariantOption>[];
    for (final v in vs) {
      final r = CatalogPricing.forVariant(
        variantPrice: v.price,
        variantOverride: byKey[v.id],
        productOverride: byKey[''],
      );
      if (r.isAvailable) {
        variantOptions.add(
          VariantOption(id: v.id, name: v.name, price: r.price),
        );
      }
    }
    final base = CatalogPricing.forProduct(
      basePrice: p.price,
      productOverride: byKey[''],
    );

    final links =
        await (_db.select(_db.productModifierGroups)
              ..where(
                (l) => l.productId.equals(productId) & l.deletedAt.isNull(),
              )
              ..orderBy([
                (l) => OrderingTerm.asc(l.sortOrder),
                (l) => OrderingTerm.asc(l.id),
              ]))
            .get();
    final groups = <ModifierGroupView>[];
    for (final l in links) {
      final g =
          await (_db.select(_db.modifierGroups)
                ..where((t) => t.id.equals(l.groupId) & t.deletedAt.isNull()))
              .getSingleOrNull();
      if (g == null) continue;
      final opts =
          await (_db.select(_db.modifierOptions)
                ..where(
                  (o) =>
                      o.groupId.equals(g.id) &
                      o.deletedAt.isNull() &
                      o.isActive.equals(true),
                )
                ..orderBy([
                  (o) => OrderingTerm.asc(o.sortOrder),
                  (o) => OrderingTerm.asc(o.id),
                ]))
              .get();
      groups.add(
        ModifierGroupView(
          id: g.id,
          name: g.name,
          rule: ModifierGroupRule(
            required: g.required,
            minSelect: g.minSelect,
            maxSelect: g.maxSelect,
          ),
          options: [
            for (final o in opts)
              ModifierOptionView(
                id: o.id,
                name: o.name,
                priceDelta: o.priceDelta,
              ),
          ],
        ),
      );
    }
    return ProductDetailView(
      id: p.id,
      name: p.name,
      basePrice: base.price,
      variants: variantOptions,
      modifierGroups: groups,
    );
  }

  Future<int> countProducts() async {
    final c = _db.products.id.count();
    final row =
        await (_db.selectOnly(_db.products)
              ..addColumns([c])
              ..where(_db.products.deletedAt.isNull()))
            .getSingle();
    return row.read(c) ?? 0;
  }

  // ---------------------------------------------------------------- Tulis (dipakai sinkronisasi)

  /// Upsert kategori. Kategori yang tidak ada di [categories] ditandai terhapus
  /// (server tidak memberi tombstone pada daftar penuh).
  Future<void> replaceCategories(
    List<CategoryDto> categories, {
    DateTime? now,
  }) async {
    final ts = now ?? DateTime.now();
    await _db.transaction(() async {
      await _db.batch((b) {
        b.insertAllOnConflictUpdate(_db.categories, [
          for (final c in categories)
            CategoriesCompanion.insert(
              id: c.id,
              name: c.name,
              sortOrder: Value(c.sortOrder),
              version: Value(c.version),
              deletedAt: Value(c.deletedAt),
            ),
        ]);
      });
      await (_db.update(_db.categories)..where(
            (t) =>
                t.id.isNotIn(categories.map((c) => c.id)) &
                t.deletedAt.isNull(),
          ))
          .write(CategoriesCompanion(deletedAt: Value(ts)));
    });
  }

  /// Simpan satu produk lengkap (hasil GET /products/:id): produk, varian, grup+opsi modifier,
  /// tautan, dan outlet_prices. Anak yang hilang dari payload ditandai terhapus.
  Future<void> upsertProductDetail(ProductDto p, {DateTime? now}) async {
    final ts = now ?? DateTime.now();
    await _db.transaction(() async {
      await _db
          .into(_db.products)
          .insertOnConflictUpdate(
            ProductsCompanion.insert(
              id: p.id,
              categoryId: Value(p.categoryId),
              name: p.name,
              description: Value(p.description),
              sku: Value(p.sku),
              barcode: Value(p.barcode),
              price: p.price,
              imageUrl: Value(p.imageUrl),
              isActive: Value(p.isActive),
              version: Value(p.version),
              deletedAt: Value(p.deletedAt),
            ),
          );

      // Varian
      await _db.batch((b) {
        b.insertAllOnConflictUpdate(_db.variants, [
          for (final v in p.variants)
            VariantsCompanion.insert(
              id: v.id,
              productId: v.productId,
              name: v.name,
              sku: Value(v.sku),
              barcode: Value(v.barcode),
              price: v.price,
              isActive: Value(v.isActive),
              sortOrder: Value(v.sortOrder),
              version: Value(v.version),
              deletedAt: Value(v.deletedAt),
            ),
        ]);
      });
      await (_db.update(_db.variants)..where(
            (t) =>
                t.productId.equals(p.id) &
                t.id.isNotIn(p.variants.map((v) => v.id)) &
                t.deletedAt.isNull(),
          ))
          .write(VariantsCompanion(deletedAt: Value(ts)));

      // Grup modifier + opsi (grup bersifat milik tenant, dipakai banyak produk: jangan dihapus
      // hanya karena lepas dari satu produk; hanya tautannya yang dilepas).
      for (final link in p.modifierGroups) {
        final g = link.group;
        await _db
            .into(_db.modifierGroups)
            .insertOnConflictUpdate(
              ModifierGroupsCompanion.insert(
                id: g.id,
                name: g.name,
                required: Value(g.required),
                minSelect: Value(g.minSelect),
                maxSelect: Value(g.maxSelect),
                sortOrder: Value(g.sortOrder),
                version: Value(g.version),
                deletedAt: Value(g.deletedAt),
              ),
            );
        await _db.batch((b) {
          b.insertAllOnConflictUpdate(_db.modifierOptions, [
            for (final o in g.options)
              ModifierOptionsCompanion.insert(
                id: o.id,
                groupId: o.groupId,
                name: o.name,
                priceDelta: Value(o.priceDelta),
                isActive: Value(o.isActive),
                sortOrder: Value(o.sortOrder),
                version: Value(o.version),
                deletedAt: Value(o.deletedAt),
              ),
          ]);
        });
        await (_db.update(_db.modifierOptions)..where(
              (t) =>
                  t.groupId.equals(g.id) &
                  t.id.isNotIn(g.options.map((o) => o.id)) &
                  t.deletedAt.isNull(),
            ))
            .write(ModifierOptionsCompanion(deletedAt: Value(ts)));
      }
      await _db.batch((b) {
        b.insertAllOnConflictUpdate(_db.productModifierGroups, [
          for (final l in p.modifierGroups)
            ProductModifierGroupsCompanion.insert(
              id: l.id,
              productId: l.productId,
              groupId: l.groupId,
              sortOrder: Value(l.sortOrder),
              version: Value(l.version),
              deletedAt: Value(l.deletedAt),
            ),
        ]);
      });
      await (_db.update(_db.productModifierGroups)..where(
            (t) =>
                t.productId.equals(p.id) &
                t.id.isNotIn(p.modifierGroups.map((l) => l.id)) &
                t.deletedAt.isNull(),
          ))
          .write(ProductModifierGroupsCompanion(deletedAt: Value(ts)));

      // Harga outlet
      await _db.batch((b) {
        b.insertAllOnConflictUpdate(_db.outletPrices, [
          for (final o in p.outletPrices)
            OutletPricesCompanion.insert(
              id: o.id,
              outletId: o.outletId,
              productId: o.productId,
              variantId: Value(o.variantId),
              price: Value(o.price),
              isAvailable: Value(o.isAvailable),
              version: Value(o.version),
              deletedAt: Value(o.deletedAt),
            ),
        ]);
      });
      await (_db.update(_db.outletPrices)..where(
            (t) =>
                t.productId.equals(p.id) &
                t.id.isNotIn(p.outletPrices.map((o) => o.id)) &
                t.deletedAt.isNull(),
          ))
          .write(OutletPricesCompanion(deletedAt: Value(ts)));
    });
  }

  /// Tandai produk (beserta anaknya) yang tidak lagi dikembalikan server sebagai terhapus.
  Future<void> softDeleteProductsNotIn(
    Set<String> keepIds, {
    DateTime? now,
  }) async {
    final ts = now ?? DateTime.now();
    await _db.transaction(() async {
      final gone =
          await (_db.select(_db.products)
                ..where((p) => p.id.isNotIn(keepIds) & p.deletedAt.isNull()))
              .map((p) => p.id)
              .get();
      if (gone.isEmpty) return;
      await (_db.update(_db.products)..where((p) => p.id.isIn(gone))).write(
        ProductsCompanion(deletedAt: Value(ts)),
      );
      await (_db.update(_db.variants)
            ..where((v) => v.productId.isIn(gone) & v.deletedAt.isNull()))
          .write(VariantsCompanion(deletedAt: Value(ts)));
      await (_db.update(_db.productModifierGroups)
            ..where((v) => v.productId.isIn(gone) & v.deletedAt.isNull()))
          .write(ProductModifierGroupsCompanion(deletedAt: Value(ts)));
      await (_db.update(_db.outletPrices)
            ..where((v) => v.productId.isIn(gone) & v.deletedAt.isNull()))
          .write(OutletPricesCompanion(deletedAt: Value(ts)));
    });
  }
}
