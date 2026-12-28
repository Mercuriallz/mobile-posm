import 'dart:async';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config/app_config.dart';
import '../core/errors/app_exception.dart';
import '../core/jwt.dart';
import '../data/api/api_client.dart';
import '../data/api/dtos.dart';
import '../data/api/endpoints.dart';
import '../data/api/token_storage.dart';
import '../data/db/app_database.dart';
import '../data/repositories/catalog_models.dart';
import '../data/repositories/catalog_repository.dart';
import '../data/repositories/order_repository.dart';
import '../data/repositories/outbox_repository.dart';
import '../data/repositories/session_repository.dart';
import '../data/repositories/shift_repository.dart';
import '../domain/shift_summary.dart';
import '../features/printer/printer.dart';
import '../sync/catalog_sync.dart';
import '../sync/master_data_store.dart';
import '../sync/outbox_worker.dart';

// ---------------------------------------------------------------- Infrastruktur (di-override saat bootstrap/test)

final appConfigProvider = Provider<AppConfig>(
  (ref) => throw UnimplementedError('appConfigProvider belum di-override'),
);

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => SecureTokenStorage(),
);

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient.create(
    config: ref.watch(appConfigProvider),
    storage: ref.watch(tokenStorageProvider),
    onSessionExpired: () => ref.read(sessionProvider.notifier).handleExpired(),
  );
});

final backendApiProvider = Provider<BackendApi>(
  (ref) => BackendApi(ref.watch(apiClientProvider).dio),
);

/// API sinkron (di-override di test dengan fake).
final paymentsApiProvider = Provider<PaymentsApi>(
  (ref) => ref.watch(backendApiProvider),
);

/// Membuka tautan di aplikasi luar (WhatsApp). Diganti di tes.
final externalLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

final receiptPrinterProvider = Provider<ReceiptPrinter>(
  (ref) => BluetoothReceiptPrinter(),
);

/// Isi berkas logo outlet. Disimpan di cache disk, jadi tetap tercetak saat offline setelah sekali diunduh.
final logoLoaderProvider = Provider<Future<Uint8List?> Function(String url)>(
  (ref) => (url) async {
    try {
      final file = await DefaultCacheManager().getSingleFile(url);
      return await file.readAsBytes();
    } on Object {
      return null;
    }
  },
);

final savedPrinterProvider = FutureProvider<PrinterDevice?>((ref) async {
  final p = await ref.watch(sessionRepositoryProvider).printer();
  return p == null ? null : PrinterDevice(address: p.address, name: p.name);
});

final stockApiProvider = Provider<StockApi>(
  (ref) => ref.watch(backendApiProvider),
);

/// Status stok per `productId|variantId`, diambil setelah sinkron/kirim. Di memori saja: saat offline nilai
/// terakhir tetap dipakai, dan kosong setelah aplikasi dibuka ulang tanpa koneksi.
class StockStatusController extends Notifier<Map<String, StockLevel>> {
  @override
  Map<String, StockLevel> build() => const {};

  /// Tidak pernah melempar: label stok hanya pelengkap, kasir tidak boleh terganggu.
  Future<void> refresh() async {
    try {
      final outletId = await ref
          .read(sessionRepositoryProvider)
          .activeOutletId();
      if (outletId == null) return;
      final next = await ref.read(stockApiProvider).productStatus(outletId);
      if (ref.mounted) state = next;
    } on Object {
      // Biarkan nilai terakhir.
    }
  }
}

final stockStatusProvider =
    NotifierProvider<StockStatusController, Map<String, StockLevel>>(
      StockStatusController.new,
    );

final syncApiProvider = Provider<SyncApi>(
  (ref) => ref.watch(backendApiProvider),
);

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepository(ref.watch(databaseProvider)),
);

final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => SessionRepository(ref.watch(databaseProvider)),
);

final outboxRepositoryProvider = Provider<OutboxRepository>(
  (ref) => OutboxRepository(ref.watch(databaseProvider)),
);

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => OrderRepository(
    ref.watch(databaseProvider),
    ref.watch(outboxRepositoryProvider),
  ),
);

final shiftRepositoryProvider = Provider<ShiftRepository>(
  (ref) => ShiftRepository(
    ref.watch(databaseProvider),
    ref.watch(outboxRepositoryProvider),
  ),
);

final catalogSyncProvider = Provider<CatalogSync>((ref) {
  return CatalogSync(
    api: ref.watch(syncApiProvider),
    store: MasterDataStore(ref.watch(databaseProvider)),
    session: ref.watch(sessionRepositoryProvider),
  );
});

final outboxWorkerProvider = Provider<OutboxWorker>((ref) {
  final session = ref.watch(sessionRepositoryProvider);
  return OutboxWorker(
    api: ref.watch(syncApiProvider),
    outbox: ref.watch(outboxRepositoryProvider),
    deviceId: session.deviceId,
  );
});

// ---------------------------------------------------------------- Sesi

class SessionState {
  const SessionState({
    required this.loggedIn,
    this.outletId,
    this.deviceId,
    this.deviceCode,
    this.deviceName,
    this.user,
  });
  final bool loggedIn;
  final String? outletId;
  final String? deviceId;
  final String? deviceCode;
  final String? deviceName;

  /// Pengguna yang sedang masuk (kasir lewat PIN, atau pemilik/manajer lewat kata sandi).
  final LocalUser? user;

  /// Perangkat sudah terdaftar di server dan terikat ke satu outlet.
  bool get activated => outletId != null && deviceId != null;
  bool get ready => loggedIn && activated;
}

/// Sesi perangkat: aktivasi (login pemilik/manajer + pilih outlet + POST /devices/register),
/// lalu kasir masuk memakai PIN (POST /auth/pin-login). Pemilik/manajer boleh masuk dengan kata sandi.
class SessionController extends AsyncNotifier<SessionState> {
  @override
  Future<SessionState> build() async {
    final tokens = await ref.read(tokenStorageProvider).read();
    return _load(loggedIn: tokens != null);
  }

  Future<SessionState> _load({required bool loggedIn}) async {
    final repo = ref.read(sessionRepositoryProvider);
    return SessionState(
      loggedIn: loggedIn,
      outletId: await repo.activeOutletId(),
      deviceId: await repo.deviceId(),
      deviceCode: await repo.deviceCode(),
      deviceName: await repo.deviceName(),
      user: loggedIn ? await repo.currentUser() : null,
    );
  }

  /// Login pemilik/manajer dengan kata sandi. Bila perangkat sudah aktif, akun harus
  /// terdaftar di outlet perangkat ini (staf lokal); bila belum, lanjut memilih outlet.
  Future<void> login({
    required String identifier,
    required String password,
  }) async {
    final api = ref.read(backendApiProvider);
    final storage = ref.read(tokenStorageProvider);
    final repo = ref.read(sessionRepositoryProvider);
    final tokens = await api.login(identifier: identifier, password: password);
    final claims = JwtClaims.tryParse(tokens.accessToken);
    final activated =
        await repo.deviceId() != null && await repo.activeOutletId() != null;
    if (activated) {
      final staff = claims == null ? null : await repo.staffById(claims.userId);
      if (claims == null || staff == null) {
        throw const AppException(
          code: 'FORBIDDEN',
          message: 'Akun tidak terdaftar di outlet ini',
        );
      }
      await storage.write(
        TokenPair(
          accessToken: tokens.accessToken,
          refreshToken: tokens.refreshToken,
        ),
      );
      await repo.setCurrentUser(
        LocalUser(id: staff.id, name: staff.name, role: claims.topRole),
      );
    } else {
      await storage.write(
        TokenPair(
          accessToken: tokens.accessToken,
          refreshToken: tokens.refreshToken,
        ),
      );
      await repo.clearActivation();
      if (claims != null) {
        await repo.setCurrentUser(
          LocalUser(id: claims.userId, name: identifier, role: claims.topRole),
        );
      }
    }
    state = AsyncData(await _load(loggedIn: true));
  }

  /// Aktivasi: daftarkan perangkat ke outlet terpilih, simpan id + kode, sinkron awal (bootstrap),
  /// lalu keluarkan sesi pemilik supaya kasir masuk dengan PIN. Bila sinkron awal gagal (mis. offline),
  /// sesi pemilik dipertahankan dan POS mengulang sinkron saat dibuka.
  Future<void> activate({
    required OutletDto outlet,
    required String deviceName,
  }) async {
    final api = ref.read(backendApiProvider);
    final repo = ref.read(sessionRepositoryProvider);
    final device = await api.registerDevice(
      outletId: outlet.id,
      name: deviceName,
    );
    await repo.activate(outlet: outlet, deviceName: deviceName, device: device);
    var synced = true;
    try {
      await ref.read(catalogSyncProvider).run();
    } on AppException {
      synced = false;
    }
    if (synced) {
      await ref.read(tokenStorageProvider).clear();
      await repo.clearCurrentUser();
    }
    state = AsyncData(await _load(loggedIn: !synced));
  }

  /// Kasir masuk dengan PIN (perlu koneksi: verifikasi PIN offline belum tersedia).
  Future<void> pinLogin({required String userId, required String pin}) async {
    final repo = ref.read(sessionRepositoryProvider);
    final deviceId = await repo.deviceId();
    if (deviceId == null) {
      throw const AppException(
        code: 'UNKNOWN',
        message: 'Perangkat belum aktif',
      );
    }
    final tokens = await ref
        .read(backendApiProvider)
        .pinLogin(deviceId: deviceId, userId: userId, pin: pin);
    final staff = await repo.staffById(userId);
    final claims = JwtClaims.tryParse(tokens.accessToken);
    await ref
        .read(tokenStorageProvider)
        .write(
          TokenPair(
            accessToken: tokens.accessToken,
            refreshToken: tokens.refreshToken,
          ),
        );
    await repo.setCurrentUser(
      LocalUser(
        id: userId,
        name: staff?.name ?? '',
        role: staff?.role ?? claims?.topRole ?? 'CASHIER',
      ),
    );
    state = AsyncData(await _load(loggedIn: true));
  }

  /// Aktivasi ulang (ganti outlet/perangkat). Hanya pemilik/manajer, dan hanya bila tidak ada
  /// event yang belum terkirim serta tidak ada shift terbuka (data transaksi tidak boleh yatim).
  Future<void> changeOutlet() async {
    final repo = ref.read(sessionRepositoryProvider);
    final user = await repo.currentUser();
    if (user == null || !user.isOwnerOrManager) {
      throw const AppException(
        code: 'FORBIDDEN',
        message: 'Hanya pemilik/manajer yang bisa mengganti outlet',
      );
    }
    if (await ref.read(outboxRepositoryProvider).pendingCount() > 0) {
      throw const AppException(
        code: 'UNKNOWN',
        message: 'Masih ada transaksi belum terkirim. Kirim dulu sebelum mengganti outlet.',
      );
    }
    if (await ref.read(shiftRepositoryProvider).openShift() != null) {
      throw const AppException(
        code: 'UNKNOWN',
        message: 'Tutup shift terlebih dahulu.',
      );
    }
    await repo.clearActivation();
    state = AsyncData(await _load(loggedIn: true));
  }

  /// Keluar dari sesi (perangkat tetap aktif). Mencoba mengirim antrean dulu; gagal tidak menghalangi.
  Future<void> logout() async {
    try {
      await ref
          .read(outboxWorkerProvider)
          .flush()
          .timeout(const Duration(seconds: 8));
    } on Object {
      // Offline: antrean tetap tersimpan dan dikirim saat berikutnya.
    }
    final storage = ref.read(tokenStorageProvider);
    final tokens = await storage.read();
    if (tokens != null) {
      try {
        await ref.read(backendApiProvider).logout(tokens.refreshToken);
      } on AppException {
        // Offline: tetap keluar secara lokal.
      }
    }
    await storage.clear();
    final repo = ref.read(sessionRepositoryProvider);
    await repo.clearCurrentUser();
    final cur = state.value;
    if (cur != null && !cur.activated) await repo.clearActivation();
    state = AsyncData(await _load(loggedIn: false));
  }

  /// Dipanggil interceptor saat refresh token ditolak server.
  void handleExpired() {
    ref.read(sessionRepositoryProvider).clearCurrentUser().then((_) async {
      state = AsyncData(await _load(loggedIn: false));
    });
  }
}

final sessionProvider = AsyncNotifierProvider<SessionController, SessionState>(
  SessionController.new,
);

// ---------------------------------------------------------------- Konektivitas (hanya petunjuk, tidak memblokir)

final connectivityStreamProvider = Provider<Stream<List<ConnectivityResult>>>(
  (ref) => Connectivity().onConnectivityChanged,
);
final connectivityCheckProvider =
    Provider<Future<List<ConnectivityResult>> Function()>(
      (ref) => Connectivity().checkConnectivity,
    );

/// true = ada jaringan (BUKAN jaminan server terjangkau). Hanya untuk indikator header.
final isOnlineProvider = StreamProvider<bool>((ref) async* {
  bool online(List<ConnectivityResult> r) =>
      r.any((e) => e != ConnectivityResult.none);
  try {
    yield online(await ref.watch(connectivityCheckProvider)());
  } on Object {
    yield true;
  }
  yield* ref.watch(connectivityStreamProvider).map(online);
});

// ---------------------------------------------------------------- Data katalog (stream dari Drift)

final activeOutletProvider = StreamProvider<OutletConfig?>(
  (ref) => ref.watch(sessionRepositoryProvider).watchActiveOutlet(),
);

final categoriesProvider = StreamProvider<List<Category>>(
  (ref) => ref.watch(catalogRepositoryProvider).watchCategories(),
);

class PosFilter {
  const PosFilter({this.categoryId, this.query = ''});
  final String? categoryId;
  final String query;

  PosFilter copyWith({
    String? categoryId,
    bool clearCategory = false,
    String? query,
  }) => PosFilter(
    categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
    query: query ?? this.query,
  );
}

class PosFilterController extends Notifier<PosFilter> {
  @override
  PosFilter build() => const PosFilter();
  // ignore: use_setters_to_change_properties
  void set(PosFilter f) => state = f;
}

final posFilterProvider = NotifierProvider<PosFilterController, PosFilter>(
  PosFilterController.new,
);

final sellableProductsProvider = StreamProvider<List<SellableProduct>>((ref) {
  final outlet = ref.watch(activeOutletProvider).value;
  final filter = ref.watch(posFilterProvider);
  if (outlet == null) return Stream.value(const <SellableProduct>[]);
  return ref
      .watch(catalogRepositoryProvider)
      .watchSellable(
        outletId: outlet.id,
        categoryId: filter.categoryId,
        query: filter.query,
        includeUnavailable: true,
      );
});

final lastCatalogSyncProvider = StreamProvider<DateTime?>(
  (ref) => ref.watch(sessionRepositoryProvider).watchLastCatalogSync(),
);

// ---------------------------------------------------------------- Status sinkron

class SyncStatus {
  const SyncStatus({this.running = false, this.error, this.report});
  final bool running;
  final String? error;
  final SyncReport? report;
}

class SyncController extends Notifier<SyncStatus> {
  @override
  SyncStatus build() => const SyncStatus();

  /// Sinkron master data (bootstrap/pull). Tidak pernah melempar: kegagalan hanya jadi pesan status
  /// supaya kasir tidak terblokir.
  Future<void> run() async {
    if (state.running) return;
    state = SyncStatus(running: true, report: state.report);
    try {
      final r = await ref.read(catalogSyncProvider).run();
      state = SyncStatus(report: r);
      unawaited(ref.read(stockStatusProvider.notifier).refresh());
      unawaited(_cacheLogo());
    } on AppException catch (e) {
      // Sesi kedaluwarsa (401 setelah refresh gagal) ditangani interceptor -> handleExpired.
      state = SyncStatus(error: e.userMessage, report: state.report);
    } on StateError catch (e) {
      state = SyncStatus(error: e.message, report: state.report);
    }
  }

  /// Unduh logo lebih dulu supaya sudah ada di cache saat mencetak offline.
  Future<void> _cacheLogo() async {
    final outlet = await ref
        .read(sessionRepositoryProvider)
        .watchActiveOutlet()
        .first;
    final url = outlet?.logoUrl;
    if (url != null && ref.mounted) await ref.read(logoLoaderProvider)(url);
  }
}

final syncControllerProvider = NotifierProvider<SyncController, SyncStatus>(
  SyncController.new,
);

class PushStatus {
  const PushStatus({
    this.running = false,
    this.error,
    this.lastReport,
    this.lastSuccessAt,
  });
  final bool running;
  final String? error;
  final FlushReport? lastReport;
  final DateTime? lastSuccessAt;
}

/// Pengirim outbox. Percobaan ulang memakai backoff eksponensial. `kick()` hanya bekerja setelah
/// [attach] dipanggil oleh SyncScheduler, jadi layar yang dites sendirian tidak menyalakan jaringan/timer.
class PushController extends Notifier<PushStatus> {
  bool _attached = false;
  int _failures = 0;
  DateTime? _nextAttempt;
  Timer? _retry;

  @override
  PushStatus build() {
    ref.onDispose(() => _retry?.cancel());
    return const PushStatus();
  }

  void attach() => _attached = true;

  /// Dipanggil setelah transaksi/shift disimpan: kirim segera bila bisa.
  void kick() {
    if (_attached) unawaited(flush(force: true));
  }

  /// [force] = abaikan jeda backoff (tombol "Kirim sekarang", koneksi kembali, setelah transaksi).
  Future<FlushReport> flush({bool force = false}) async {
    final session = ref.read(sessionProvider).value;
    if (session == null || !session.ready) {
      return const FlushReport(skipped: true);
    }
    final next = _nextAttempt;
    if (!force && next != null && DateTime.now().isBefore(next)) {
      return const FlushReport(skipped: true);
    }
    if (state.running) return const FlushReport(skipped: true);
    state = PushStatus(
      running: true,
      lastReport: state.lastReport,
      lastSuccessAt: state.lastSuccessAt,
    );
    final r = await ref.read(outboxWorkerProvider).flush();
    if (r.error != null) {
      _failures++;
      final wait = OutboxWorker.backoff(_failures);
      _nextAttempt = DateTime.now().add(wait);
      _retry?.cancel();
      if (_attached) _retry = Timer(wait, () => unawaited(flush()));
      state = PushStatus(
        error: _describe(r.error!),
        lastReport: r,
        lastSuccessAt: state.lastSuccessAt,
      );
    } else {
      _failures = 0;
      _nextAttempt = null;
      _retry?.cancel();
      // Penjualan yang baru terkirim mengurangi stok di server.
      if (!r.skipped) {
        unawaited(ref.read(stockStatusProvider.notifier).refresh());
      }
      state = PushStatus(
        lastReport: r,
        lastSuccessAt: r.skipped ? state.lastSuccessAt : DateTime.now(),
      );
    }
    return r;
  }

  String _describe(Object e) =>
      e is AppException ? e.userMessage : 'Gagal mengirim data.';
}

final pushControllerProvider = NotifierProvider<PushController, PushStatus>(
  PushController.new,
);

// ---------------------------------------------------------------- Data transaksi (stream dari Drift)

final staffProvider = StreamProvider<List<StaffMember>>(
  (ref) => ref.watch(sessionRepositoryProvider).watchStaff(),
);

final openShiftProvider = StreamProvider<Shift?>(
  (ref) => ref.watch(shiftRepositoryProvider).watchOpenShift(),
);

final pendingCountProvider = StreamProvider<int>(
  (ref) => ref.watch(outboxRepositoryProvider).watchPendingCount(),
);

final rejectedEventsProvider = StreamProvider<List<RejectedEvent>>(
  (ref) => ref.watch(outboxRepositoryProvider).watchRejected(),
);

final shiftSummaryProvider = StreamProvider.family<ShiftSummary?, String>(
  (ref, shiftId) => ref.watch(shiftRepositoryProvider).watchSummary(shiftId),
);
