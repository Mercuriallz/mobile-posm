import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Categories,
    Products,
    Variants,
    ModifierGroups,
    ModifierOptions,
    ProductModifierGroups,
    OutletPrices,
    LocalOutlets,
    KvEntries,
    StaffMembers,
    Orders,
    OrderItems,
    OrderItemModifiers,
    Payments,
    Shifts,
    CashMovements,
    Outbox,
    RejectedEvents,
    Refunds,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Database file di perangkat.
  factory AppDatabase.open() => AppDatabase(driftDatabase(name: 'mobile_pos'));

  /// Untuk test: SQLite di memori.
  factory AppDatabase.forTesting(QueryExecutor e) => AppDatabase(e);

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createIndexes();
      await _createRefundIndexes();
    },
    onUpgrade: (m, from, to) async {
      // Setiap kenaikan schemaVersion WAJIB punya langkah + test migrasi.
      if (from < 2) {
        await m.createTable(staffMembers);
        await m.createTable(orders);
        await m.createTable(orderItems);
        await m.createTable(orderItemModifiers);
        await m.createTable(payments);
        await m.createTable(shifts);
        await m.createTable(cashMovements);
        await m.createTable(outbox);
        await m.createTable(rejectedEvents);
        await _createIndexes();
      }
      if (from < 3) {
        // Tahap 5: pembayaran non-tunai (QRIS/EDC) dan refund.
        // Dari v1, tabel payments baru saja dibuat di langkah atas dengan kolom terbaru: jangan tambah dua kali.
        if (from >= 2) {
          await m.addColumn(payments, payments.qrisIntentId);
          await m.addColumn(payments, payments.reference);
        }
        await m.createTable(refunds);
        await _createRefundIndexes();
      }
      if (from < 4) {
        // Struk cetak: header, penutup, dan logo outlet.
        await m.addColumn(localOutlets, localOutlets.receiptHeader);
        await m.addColumn(localOutlets, localOutlets.receiptFooter);
        await m.addColumn(localOutlets, localOutlets.logoUrl);
        // Kursor dihapus supaya sinkron berikutnya mengambil ulang data master (outlet belum tentu berubah
        // di server, jadi tanpa ini kolom baru tetap kosong). Transaksi dan antrean kirim tidak tersentuh.
        await customStatement(
          "DELETE FROM kv_entries WHERE key = 'sync_cursor'",
        );
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_products_category ON products (category_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_variants_product ON variants (product_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_options_group ON modifier_options (group_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_pmg_product ON product_modifier_groups (product_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_orders_shift ON orders (shift_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_order_items_order ON order_items (order_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_payments_order ON payments (order_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_outbox_status ON outbox (status, seq)',
    );

    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_outlet_prices_outlet ON outlet_prices (outlet_id, product_id)',
    );
  }

  Future<void> _createRefundIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_refunds_shift ON refunds (shift_id)',
    );
    // Satu order paling banyak satu refund (refund penuh).
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_refunds_order ON refunds (order_id)',
    );
  }
}
