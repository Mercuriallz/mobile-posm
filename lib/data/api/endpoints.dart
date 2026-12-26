import 'package:dio/dio.dart';

import '../../core/errors/app_exception.dart';
import '../repositories/catalog_models.dart';
import 'auth_interceptor.dart';
import 'dtos.dart';
import 'payment_dtos.dart';
import 'sync_dtos.dart';

/// Pembungkus tipis endpoint yang SUDAH ADA di backend (Tahap 1-2).
/// Semua DioException diubah menjadi [AppException].
/// Tahap 3: registrasi perangkat, login PIN, /sync/bootstrap, /sync/pull, /sync/push.
/// Sebagian API yang dipakai mesin sinkron (supaya test cukup memalsukan ini).
abstract interface class SyncApi {
  Future<BootstrapSnapshot> bootstrap(String outletId);
  Future<PullPage> pull({
    required String outletId,
    required int cursor,
    int limit,
  });
  Future<List<PushResult>> push({
    required String deviceId,
    required List<PushEvent> events,
  });
}

/// Endpoint Tahap 5 yang butuh koneksi (QRIS, refund, struk). Dipisah supaya UI/test cukup memalsukan ini.
///
/// [idempotencyKey] wajib untuk refund dan kirim struk: pakai SATU kunci per aksi pengguna dan pakai ulang saat
/// mengulang karena timeout/jaringan putus (server memutar ulang respons pertama, tidak menjalankan dua kali).
abstract interface class PaymentsApi {
  /// POST /payments/qris. Idempoten menurut [id]: kirim ulang id yang sama mengembalikan tagihan yang sama.
  Future<QrisIntentDto> createQris({
    required String id,
    required String outletId,
    required int amount,
  });

  /// GET /payments/:id/status.
  Future<QrisIntentDto> qrisStatus(String id);

  /// POST /payments/:id/sandbox-pay: hanya server dengan provider sandbox di luar produksi (selain itu 404).
  /// Dipakai tombol simulasi di flavor dev untuk melunasi QRIS tanpa uang sungguhan.
  Future<QrisIntentDto> sandboxPay(String id);

  /// POST /orders/:id/refund. [pin] milik [approverId] (manajer) diperiksa server.
  Future<RefundResultDto> refundOrder({
    required String orderId,
    required String approverId,
    required String pin,
    required String reason,
    required String idempotencyKey,
    String? shiftId,
  });

  /// POST /receipts/:orderId/send. [target] = email atau nomor HP.
  Future<ReceiptSendDto> sendReceipt({
    required String orderId,
    required String target,
    required String idempotencyKey,
  });
}

/// Status stok per produk dan "tandai habis". Butuh koneksi.
abstract interface class StockApi {
  /// GET /stocks/product-status. Kunci: `productId|variantId` (variantId kosong = ringkasan produk).
  Future<Map<String, StockLevel>> productStatus(String outletId);

  /// PUT /products/:id/availability.
  Future<OutletPriceDto> setAvailability({
    required String productId,
    required String outletId,
    required bool isAvailable,
  });
}

class BackendApi implements SyncApi, PaymentsApi, StockApi {
  BackendApi(this._dio);
  final Dio _dio;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }

  /// POST /auth/login. Kasir ditolak backend dengan ROLE_NOT_ALLOWED.
  Future<TokensDto> login({
    required String identifier,
    required String password,
  }) => _guard(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/auth/login',
      data: {'identifier': identifier, 'password': password},
      options: AuthInterceptor.noAuth(),
    );
    return TokensDto.fromJson(res.data!);
  });

  /// POST /auth/logout (publik; mencabut keluarga refresh token).
  Future<void> logout(String refreshToken) => _guard(() async {
    await _dio.post<dynamic>(
      '/auth/logout',
      data: {'refreshToken': refreshToken},
      options: AuthInterceptor.noAuth(),
    );
  });

  /// GET /outlets (owner: semua; manajer: hanya outlet tugasnya). Mengikuti cursor sampai habis.
  Future<List<OutletDto>> listOutlets() => _guard(() async {
    final out = <OutletDto>[];
    String? cursor;
    do {
      final res = await _dio.get<Map<String, dynamic>>(
        '/outlets',
        queryParameters: {'limit': 100, 'cursor': ?cursor},
      );
      final page = PageDto.fromJson(res.data!, OutletDto.fromJson);
      out.addAll(page.data);
      cursor = page.nextCursor;
    } while (cursor != null);
    return out;
  });

  /// GET /categories (tanpa paginasi; nextCursor selalu null).
  Future<List<CategoryDto>> listCategories() => _guard(() async {
    final res = await _dio.get<Map<String, dynamic>>('/categories');
    return PageDto.fromJson(res.data!, CategoryDto.fromJson).data;
  });

  /// GET /products, cursor `limit<=100`; produk memuat `variants`.
  Future<PageDto<ProductDto>> listProducts({String? cursor, int limit = 100}) =>
      _guard(() async {
        final res = await _dio.get<Map<String, dynamic>>(
          '/products',
          queryParameters: {'limit': limit, 'cursor': ?cursor},
        );
        return PageDto.fromJson(res.data!, ProductDto.fromJson);
      });

  /// GET /products/:id: detail dengan modifierGroups->group->options dan outletPrices.
  Future<ProductDto> getProduct(String id) => _guard(() async {
    final res = await _dio.get<Map<String, dynamic>>('/products/$id');
    return ProductDto.fromJson(res.data!);
  });

  /// POST /devices/register (owner/manajer). Mengembalikan id + kode perangkat.
  Future<DeviceDto> registerDevice({
    required String outletId,
    required String name,
  }) => _guard(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/devices/register',
      data: {'outletId': outletId, 'name': name},
    );
    return DeviceDto.fromJson(res.data!);
  });

  /// POST /auth/pin-login (publik, 5x/menit/IP). Token terikat perangkat.
  Future<TokensDto> pinLogin({
    required String deviceId,
    required String userId,
    required String pin,
  }) => _guard(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/auth/pin-login',
      data: {'deviceId': deviceId, 'userId': userId, 'pin': pin},
      options: AuthInterceptor.noAuth(),
    );
    return TokensDto.fromJson(res.data!);
  });

  @override
  Future<BootstrapSnapshot> bootstrap(String outletId) => _guard(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/sync/bootstrap',
      queryParameters: {'outletId': outletId},
    );
    return BootstrapSnapshot.fromJson(res.data!);
  });

  @override
  Future<PullPage> pull({
    required String outletId,
    required int cursor,
    int limit = 500,
  }) => _guard(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/sync/pull',
      queryParameters: {'outletId': outletId, 'cursor': cursor, 'limit': limit},
    );
    return PullPage.fromJson(res.data!);
  });

  /// POST /sync/push (<=100 event). Hasil searah dengan urutan [events].
  @override
  Future<List<PushResult>> push({
    required String deviceId,
    required List<PushEvent> events,
  }) => _guard(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/sync/push',
      data: {
        'deviceId': deviceId,
        'events': [for (final e in events) e.toJson()],
      },
    );
    return [
      for (final r in res.data!['results'] as List<dynamic>)
        PushResult.fromJson(r as Map<String, dynamic>),
    ];
  });

  @override
  Future<QrisIntentDto> createQris({
    required String id,
    required String outletId,
    required int amount,
  }) => _guard(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/payments/qris',
      data: {'id': id, 'outletId': outletId, 'amount': amount},
    );
    return QrisIntentDto.fromJson(res.data!);
  });

  @override
  Future<QrisIntentDto> qrisStatus(String id) => _guard(() async {
    final res = await _dio.get<Map<String, dynamic>>('/payments/$id/status');
    return QrisIntentDto.fromJson(res.data!);
  });

  @override
  Future<RefundResultDto> refundOrder({
    required String orderId,
    required String approverId,
    required String pin,
    required String reason,
    required String idempotencyKey,
    String? shiftId,
  }) => _guard(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/orders/$orderId/refund',
      data: {
        'approverId': approverId,
        'pin': pin,
        'reason': reason,
        'shiftId': ?shiftId,
      },
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    return RefundResultDto.fromJson(res.data!);
  });

  @override
  Future<ReceiptSendDto> sendReceipt({
    required String orderId,
    required String target,
    required String idempotencyKey,
  }) => _guard(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/receipts/$orderId/send',
      data: {'target': target},
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    return ReceiptSendDto.fromJson(res.data!);
  });

  @override
  Future<QrisIntentDto> sandboxPay(String id) => _guard(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/payments/$id/sandbox-pay',
    );
    return QrisIntentDto.fromJson(res.data!);
  });

  @override
  Future<Map<String, StockLevel>> productStatus(String outletId) =>
      _guard(() async {
        final res = await _dio.get<Map<String, dynamic>>(
          '/stocks/product-status',
          queryParameters: {'outletId': outletId},
        );
        return {
          for (final r
              in (res.data!['data'] as List<dynamic>)
                  .cast<Map<String, dynamic>>())
            '${r['productId']}|${r['variantId'] ?? ''}': r['status'] == 'OUT'
                ? StockLevel.out
                : StockLevel.low,
        };
      });

  @override
  Future<OutletPriceDto> setAvailability({
    required String productId,
    required String outletId,
    required bool isAvailable,
  }) => _guard(() async {
    final res = await _dio.put<Map<String, dynamic>>(
      '/products/$productId/availability',
      data: {'outletId': outletId, 'isAvailable': isAvailable},
    );
    return OutletPriceDto.fromJson(res.data!);
  });
}
