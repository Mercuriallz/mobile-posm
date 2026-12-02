import 'package:drift/drift.dart';

import '../data/api/dtos.dart';
import '../data/api/sync_dtos.dart';
import '../data/db/app_database.dart';
import '../data/repositories/session_repository.dart';
import '../domain/transaction_calculator.dart';

/// Menulis hasil bootstrap/pull ke Drift. Semua operasi idempoten: upsert menimpa baris,
/// delete = soft delete (staf: hapus baris) dan aman untuk baris yang tidak ada.
class MasterDataStore {
  MasterDataStore(this._db);
  final AppDatabase _db;

  /// Snapshot penuh: data master lokal diganti seluruhnya (transaksi/outbox tidak disentuh).
  Future<void> applyBootstrap(BootstrapSnapshot snap) async {
    await _db.transaction(() async {
      await _db.delete(_db.categories).go();
      await _db.delete(_db.products).go();
      await _db.delete(_db.variants).go();
      await _db.delete(_db.modifierGroups).go();
      await _db.delete(_db.modifierOptions).go();
      await _db.delete(_db.productModifierGroups).go();
      await _db.delete(_db.outletPrices).go();
      await _db.delete(_db.staffMembers).go();
      for (final entity in kSyncEntities) {
        for (final row
            in snap.byEntity[entity] ?? const <Map<String, dynamic>>[]) {
          await _upsert(entity, row);
        }
      }
      await _setCursor(snap.cursor);
    });
  }

  /// Terapkan satu halaman perubahan berurutan `seq`, lalu simpan kursor dalam transaksi yang sama.
  Future<void> applyChanges(
    List<SyncChange> changes, {
    required int nextCursor,
  }) async {
    final ordered = [...changes]..sort((a, b) => a.seq.compareTo(b.seq));
    await _db.transaction(() async {
      for (final c in ordered) {
        if (c.isDelete) {
          await _delete(c.entity, c.data['id'] as String);
        } else {
          await _upsert(c.entity, c.data);
        }
      }
      await _setCursor(nextCursor);
    });
  }

  Future<void> _setCursor(int cursor) => _db
      .into(_db.kvEntries)
      .insertOnConflictUpdate(
        KvEntriesCompanion.insert(
          key: SessionRepository.kSyncCursor,
          value: cursor.toString(),
        ),
      );

  Future<void> _upsert(String entity, Map<String, dynamic> j) async {
    switch (entity) {
      case 'outlet':
        final o = OutletDto.fromJson(j);
        await _db
            .into(_db.localOutlets)
            .insertOnConflictUpdate(
              LocalOutletsCompanion.insert(
                id: o.id,
                code: o.code,
                name: o.name,
                address: Value(o.address),
                phone: Value(o.phone),
                timezone: Value(o.timezone),
                taxBps: Value(percentToBps(o.settings.taxPercent ?? 0)),
                taxInclusive: Value(o.settings.taxInclusive ?? false),
                serviceBps: Value(percentToBps(o.settings.servicePercent ?? 0)),
              ),
            );
      case 'staff':
        await _db
            .into(_db.staffMembers)
            .insertOnConflictUpdate(
              StaffMembersCompanion.insert(
                id: j['id'] as String,
                name: j['name'] as String,
                role: j['role'] as String,
                isActive: Value(j['isActive'] as bool? ?? true),
                pinHash: Value(j['pinHash'] as String?),
              ),
            );
      case 'category':
        final c = CategoryDto.fromJson(j);
        await _db
            .into(_db.categories)
            .insertOnConflictUpdate(
              CategoriesCompanion.insert(
                id: c.id,
                name: c.name,
                sortOrder: Value(c.sortOrder),
                version: Value(c.version),
                deletedAt: Value(c.deletedAt),
              ),
            );
      case 'product':
        final p = ProductDto.fromJson(j);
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
      case 'variant':
        final v = VariantDto.fromJson(j);
        await _db
            .into(_db.variants)
            .insertOnConflictUpdate(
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
            );
      case 'modifierGroup':
        final g = ModifierGroupDto.fromJson(j);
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
      case 'modifierOption':
        final o = ModifierOptionDto.fromJson(j);
        await _db
            .into(_db.modifierOptions)
            .insertOnConflictUpdate(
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
            );
      case 'productModifierGroup':
        await _db
            .into(_db.productModifierGroups)
            .insertOnConflictUpdate(
              ProductModifierGroupsCompanion.insert(
                id: j['id'] as String,
                productId: j['productId'] as String,
                groupId: j['groupId'] as String,
                sortOrder: Value((j['sortOrder'] as num?)?.toInt() ?? 0),
                version: Value((j['version'] as num?)?.toInt() ?? 1),
              ),
            );
      case 'outletPrice':
        final o = OutletPriceDto.fromJson(j);
        await _db
            .into(_db.outletPrices)
            .insertOnConflictUpdate(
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
            );
      default:
        // Entitas baru dari server yang belum dikenal aplikasi: abaikan (kursor tetap maju).
        break;
    }
  }

  Future<void> _delete(String entity, String id) async {
    final now = DateTime.now();
    switch (entity) {
      case 'staff':
        await (_db.delete(
          _db.staffMembers,
        )..where((t) => t.id.equals(id))).go();
      case 'category':
        await (_db.update(_db.categories)..where((t) => t.id.equals(id))).write(
          CategoriesCompanion(deletedAt: Value(now)),
        );
      case 'product':
        await (_db.update(_db.products)..where((t) => t.id.equals(id))).write(
          ProductsCompanion(deletedAt: Value(now)),
        );
      case 'variant':
        await (_db.update(_db.variants)..where((t) => t.id.equals(id))).write(
          VariantsCompanion(deletedAt: Value(now)),
        );
      case 'modifierGroup':
        await (_db.update(_db.modifierGroups)..where((t) => t.id.equals(id)))
            .write(ModifierGroupsCompanion(deletedAt: Value(now)));
      case 'modifierOption':
        await (_db.update(_db.modifierOptions)..where((t) => t.id.equals(id)))
            .write(ModifierOptionsCompanion(deletedAt: Value(now)));
      case 'productModifierGroup':
        await (_db.update(_db.productModifierGroups)
              ..where((t) => t.id.equals(id)))
            .write(ProductModifierGroupsCompanion(deletedAt: Value(now)));
      case 'outletPrice':
        await (_db.update(_db.outletPrices)..where((t) => t.id.equals(id)))
            .write(OutletPricesCompanion(deletedAt: Value(now)));
      default:
        // 'outlet' (outlet aktif dihapus) ditangani di level sesi; selain itu abaikan.
        break;
    }
  }
}
