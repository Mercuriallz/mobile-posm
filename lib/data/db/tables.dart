import 'package:drift/drift.dart';

// Skema SQLite lokal. Uang = integer rupiah. Katalog read-only di perangkat; soft delete via deletedAt.
// Nama tabel SQL mengikuti PRD: categories, products, variants, modifier_groups,
// modifier_options, product_modifier_groups, outlet_prices.

class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Products extends Table {
  TextColumn get id => text()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  TextColumn get sku => text().nullable()();
  TextColumn get barcode => text().nullable()();
  IntColumn get price => integer()();
  TextColumn get imageUrl => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Variants extends Table {
  TextColumn get id => text()();
  TextColumn get productId => text()();
  TextColumn get name => text()();
  TextColumn get sku => text().nullable()();
  TextColumn get barcode => text().nullable()();
  IntColumn get price => integer()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class ModifierGroups extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  BoolColumn get required => boolean().withDefault(const Constant(false))();
  IntColumn get minSelect => integer().withDefault(const Constant(0))();
  IntColumn get maxSelect => integer().withDefault(const Constant(1))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class ModifierOptions extends Table {
  TextColumn get id => text()();
  TextColumn get groupId => text()();
  TextColumn get name => text()();
  IntColumn get priceDelta => integer().withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class ProductModifierGroups extends Table {
  TextColumn get id => text()();
  TextColumn get productId => text()();
  TextColumn get groupId => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class OutletPrices extends Table {
  TextColumn get id => text()();
  TextColumn get outletId => text()();
  TextColumn get productId => text()();
  TextColumn get variantId => text().nullable()();

  /// null = pakai harga dasar.
  IntColumn get price => integer().nullable()();
  BoolColumn get isAvailable => boolean().withDefault(const Constant(true))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Salinan lokal outlet (cache dari GET /outlets) agar pajak/service tersedia offline.
/// Persentase disimpan basis poin (11% = 1100).
class LocalOutlets extends Table {
  TextColumn get id => text()();
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get address => text().nullable()();
  TextColumn get phone => text().nullable()();
  TextColumn get timezone =>
      text().withDefault(const Constant('Asia/Jakarta'))();
  IntColumn get taxBps => integer().withDefault(const Constant(0))();
  BoolColumn get taxInclusive => boolean().withDefault(const Constant(false))();
  IntColumn get serviceBps => integer().withDefault(const Constant(0))();

  // Untuk struk cetak (v4).
  TextColumn get receiptHeader => text().nullable()();
  TextColumn get receiptFooter => text().nullable()();
  TextColumn get logoUrl => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Penyimpanan kunci-nilai non-rahasia (outlet aktif, nama perangkat, waktu sinkron terakhir).
class KvEntries extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

// ---------------------------------------------------------------- Tahap 3: staf, transaksi, shift, outbox

/// Staf outlet (dari sinkron). `pinHash` argon2id disimpan untuk verifikasi PIN offline di masa depan;
/// saat ini login PIN tetap online (POST /auth/pin-login).
class StaffMembers extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get role => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get pinHash => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Order selesai (dibuat di perangkat). Uang = integer rupiah.
class Orders extends Table {
  TextColumn get id => text()();
  TextColumn get receiptNo => text()();
  TextColumn get shiftId => text().nullable()();
  TextColumn get cashierId => text()();
  IntColumn get subtotal => integer()();
  IntColumn get discountTotal => integer()();
  IntColumn get serviceTotal => integer()();
  IntColumn get taxTotal => integer()();
  BoolColumn get taxInclusive => boolean()();
  IntColumn get roundingTotal => integer()();
  IntColumn get total => integer()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get completedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class OrderItems extends Table {
  TextColumn get id => text()();
  TextColumn get orderId => text().references(Orders, #id)();
  TextColumn get productId => text()();
  TextColumn get variantId => text().nullable()();
  TextColumn get name => text()();
  TextColumn get variantName => text().nullable()();
  IntColumn get unitPrice => integer()();
  IntColumn get qty => integer()();
  IntColumn get discount => integer()();
  IntColumn get lineTotal => integer()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class OrderItemModifiers extends Table {
  IntColumn get rowId => integer().autoIncrement()();
  TextColumn get orderItemId => text().references(OrderItems, #id)();
  TextColumn get optionId => text().nullable()();
  TextColumn get name => text()();
  IntColumn get priceDelta => integer()();
}

class Payments extends Table {
  TextColumn get id => text()();
  TextColumn get orderId => text().references(Orders, #id)();
  TextColumn get method => text()();
  IntColumn get amount => integer()();
  IntColumn get cashReceived => integer().nullable()();
  IntColumn get changeGiven => integer().nullable()();

  /// QRIS: tagihan di server yang sudah lunas dan dipakai membayar order ini.
  TextColumn get qrisIntentId => text().nullable()();

  /// CARD/OTHER: nomor approval EDC atau referensi manual.
  TextColumn get reference => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Shifts extends Table {
  TextColumn get id => text()();
  TextColumn get openedById => text()();
  DateTimeColumn get openedAt => dateTime()();
  IntColumn get openingCash => integer()();
  TextColumn get closedById => text().nullable()();
  DateTimeColumn get closedAt => dateTime().nullable()();
  IntColumn get closingCash => integer().nullable()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class CashMovements extends Table {
  TextColumn get id => text()();
  TextColumn get shiftId => text().references(Shifts, #id)();
  TextColumn get userId => text()();

  /// 'IN' | 'OUT'
  TextColumn get type => text()();
  IntColumn get amount => integer()();
  TextColumn get reason => text()();
  DateTimeColumn get occurredAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Antrean event keluar. `seq` menjaga urutan FIFO. Baris dihapus setelah server menjawab
/// accepted/already_processed/rejected.
class Outbox extends Table {
  IntColumn get seq => integer().autoIncrement()();
  TextColumn get id => text().unique()();
  TextColumn get type => text()();
  TextColumn get payload => text()();
  TextColumn get occurredAt => text()();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
}

/// Event yang ditolak server; disimpan agar bisa ditinjau di Pengaturan (tidak hilang diam-diam).
class RejectedEvents extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  TextColumn get reason => text().nullable()();
  TextColumn get message => text().nullable()();
  TextColumn get payload => text()();
  DateTimeColumn get rejectedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Refund penuh sebuah order (dicatat lokal setelah server menerima refund).
/// `cashAmount` = uang tunai yang keluar dari laci; dipakai ringkasan kas shift tempat refund dibayar.
class Refunds extends Table {
  TextColumn get id => text()();
  TextColumn get orderId => text().references(Orders, #id)();

  /// Shift yang aktif saat uang dikembalikan (bukan shift penjualan).
  TextColumn get shiftId => text().nullable()();
  IntColumn get amount => integer()();
  IntColumn get cashAmount => integer()();
  TextColumn get reason => text()();
  TextColumn get approvedById => text()();
  DateTimeColumn get refundedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
