import 'package:drift/drift.dart';

import '../../domain/transaction_calculator.dart';
import '../api/dtos.dart';
import '../api/sync_dtos.dart';
import '../db/app_database.dart';

/// Konfigurasi outlet aktif yang dipakai kalkulator (disimpan lokal agar jalan offline).
/// Baris cache outlet dari respons server; dipakai aktivasi dan sinkron.
LocalOutletsCompanion outletCompanion(OutletDto o) =>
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
      receiptHeader: Value(o.settings.receiptHeader),
      receiptFooter: Value(o.settings.receiptFooter),
      logoUrl: Value(o.settings.logoUrl),
    );

class OutletConfig {
  const OutletConfig({
    required this.id,
    required this.name,
    this.code = '',
    required this.taxBps,
    required this.taxInclusive,
    required this.serviceBps,
    this.address,
    this.phone,
    this.receiptHeader,
    this.receiptFooter,
    this.logoUrl,
  });
  final String? address;
  final String? phone;
  final String? receiptHeader;
  final String? receiptFooter;
  final String? logoUrl;
  final String id;
  final String name;

  /// Kode outlet (dipakai pada nomor struk).
  final String code;
  final int taxBps;
  final bool taxInclusive;
  final int serviceBps;
}

class LocalUser {
  const LocalUser({required this.id, required this.name, required this.role});
  final String id;
  final String name;
  final String role;

  bool get isOwnerOrManager => role == 'OWNER' || role == 'MANAGER';
}

/// Outlet aktif, nama perangkat, dan waktu sinkron terakhir (kv lokal, non-rahasia).
class SessionRepository {
  SessionRepository(this._db);
  final AppDatabase _db;

  static const kActiveOutlet = 'active_outlet_id';
  static const kDeviceName = 'device_name';
  static const kLastCatalogSync = 'last_catalog_sync';
  static const kDeviceId = 'device_id';
  static const kDeviceCode = 'device_code';
  static const kSyncCursor = 'sync_cursor';
  static const kUserId = 'session_user_id';
  static const kUserName = 'session_user_name';
  static const kUserRole = 'session_user_role';

  Future<String?> _get(String key) async {
    final row = await (_db.select(
      _db.kvEntries,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> _set(String key, String value) => _db
      .into(_db.kvEntries)
      .insertOnConflictUpdate(
        KvEntriesCompanion.insert(key: key, value: value),
      );

  Future<void> _remove(String key) =>
      (_db.delete(_db.kvEntries)..where((t) => t.key.equals(key))).go();

  static const kPrinter = 'printer';

  /// Printer struk terpilih di perangkat ini.
  Future<({String address, String name})?> printer() async {
    final v = await _get(kPrinter);
    if (v == null) return null;
    final i = v.indexOf('|');
    if (i < 0) return null;
    return (address: v.substring(0, i), name: v.substring(i + 1));
  }

  Future<void> savePrinter(String address, String name) async {
    await _db
        .into(_db.kvEntries)
        .insertOnConflictUpdate(
          KvEntriesCompanion.insert(key: kPrinter, value: '$address|$name'),
        );
  }

  Future<String?> activeOutletId() => _get(kActiveOutlet);
  Future<String?> deviceId() => _get(kDeviceId);
  Future<String?> deviceCode() => _get(kDeviceCode);

  Future<int?> syncCursor() async {
    final v = await _get(kSyncCursor);
    return v == null ? null : int.tryParse(v);
  }

  /// Pengguna yang sedang masuk di perangkat ini (null = belum ada / sudah keluar).
  Future<LocalUser?> currentUser() async {
    final id = await _get(kUserId);
    if (id == null) return null;
    return LocalUser(
      id: id,
      name: await _get(kUserName) ?? '',
      role: await _get(kUserRole) ?? '',
    );
  }

  Future<void> setCurrentUser(LocalUser u) async {
    await _db.transaction(() async {
      await _set(kUserId, u.id);
      await _set(kUserName, u.name);
      await _set(kUserRole, u.role);
    });
  }

  Future<void> clearCurrentUser() async {
    await _remove(kUserId);
    await _remove(kUserName);
    await _remove(kUserRole);
  }

  Future<String?> deviceName() => _get(kDeviceName);

  Future<DateTime?> lastCatalogSync() async {
    final v = await _get(kLastCatalogSync);
    return v == null ? null : DateTime.tryParse(v);
  }

  Future<void> markCatalogSynced(DateTime at) =>
      _set(kLastCatalogSync, at.toIso8601String());

  Stream<DateTime?> watchLastCatalogSync() =>
      (_db.select(_db.kvEntries)..where((t) => t.key.equals(kLastCatalogSync)))
          .watchSingleOrNull()
          .map((r) => r == null ? null : DateTime.tryParse(r.value));

  /// Simpan pilihan outlet + nama perangkat, dan cache pengaturan pajak/service-nya.
  Future<void> activate({
    required OutletDto outlet,
    required String deviceName,
    DeviceDto? device,
  }) async {
    await _db.transaction(() async {
      await _db
          .into(_db.localOutlets)
          .insertOnConflictUpdate(outletCompanion(outlet));
      await _set(kActiveOutlet, outlet.id);
      await _set(kDeviceName, deviceName);
      if (device != null) {
        await _set(kDeviceId, device.id);
        await _set(kDeviceCode, device.code);
      }
    });
  }

  /// Segarkan cache pengaturan outlet (mis. setelah sinkron manual).
  Future<void> refreshOutlet(OutletDto outlet) async {
    await _db
        .into(_db.localOutlets)
        .insertOnConflictUpdate(outletCompanion(outlet));
  }

  /// Staf aktif yang boleh menyetujui refund (manajer/pemilik) di outlet ini.
  Future<List<StaffMember>> approvers() =>
      (_db.select(_db.staffMembers)
            ..where((t) => t.isActive.equals(true))
            ..where((t) => t.role.isIn(const ['MANAGER', 'OWNER']))
            ..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .get();

  Future<StaffMember?> staffById(String id) => (_db.select(
    _db.staffMembers,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<List<StaffMember>> watchStaff() => (_db.select(
    _db.staffMembers,
  )..orderBy([(t) => OrderingTerm.asc(t.name)])).watch();

  Stream<OutletConfig?> watchActiveOutlet() {
    // Menyala ulang bila outlet aktif ATAU cache outlet berubah.
    final trigger = _db.customSelect(
      // SQL harus unik: drift berbagi satu stream untuk query yang teksnya sama (readsFrom ikut yang pertama).
      'SELECT 1 AS trigger_outlet',
      readsFrom: {_db.kvEntries, _db.localOutlets},
    );
    return trigger
        .watch()
        .asyncMap((_) async {
          final id = await activeOutletId();
          if (id == null) return null;
          final o = await (_db.select(
            _db.localOutlets,
          )..where((t) => t.id.equals(id))).getSingleOrNull();
          if (o == null) return null;
          return OutletConfig(
            id: o.id,
            name: o.name,
            code: o.code,
            taxBps: o.taxBps,
            taxInclusive: o.taxInclusive,
            serviceBps: o.serviceBps,
            address: o.address,
            phone: o.phone,
            receiptHeader: o.receiptHeader,
            receiptFooter: o.receiptFooter,
            logoUrl: o.logoUrl,
          );
        })
        .distinct(
          (a, b) =>
              a?.id == b?.id &&
              a?.name == b?.name &&
              a?.code == b?.code &&
              a?.taxBps == b?.taxBps &&
              a?.taxInclusive == b?.taxInclusive &&
              a?.serviceBps == b?.serviceBps,
        );
  }

  /// Lupakan aktivasi (outlet, perangkat, kursor sinkron, pengguna). Data transaksi tetap ada.
  Future<void> clearActivation() async {
    await _db.transaction(() async {
      for (final k in [
        kActiveOutlet,
        kDeviceId,
        kDeviceCode,
        kSyncCursor,
        kUserId,
        kUserName,
        kUserRole,
      ]) {
        await _remove(k);
      }
    });
  }
}
