import 'package:dio/dio.dart';

import '../../core/errors/app_exception.dart';
import 'auth_interceptor.dart';
import 'dtos.dart';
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

class BackendApi implements SyncApi {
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
}
