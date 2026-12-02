import 'dart:async';

import 'package:dio/dio.dart';

import '../../core/errors/app_exception.dart';
import 'token_storage.dart';

/// Menjalankan refresh token dengan SATU permintaan in-flight.
///
/// Refresh token dirotasi sekali pakai dan backend mencabut seluruh sesi bila token
/// lama dipakai ulang. Karena itu semua request yang kena 401 bersamaan harus
/// menunggu hasil refresh yang sama, bukan memanggil /auth/refresh masing-masing.
class TokenRefresher {
  TokenRefresher({
    required this.storage,
    required Dio refreshDio,
    this.onSessionExpired,
  }) : _dio = refreshDio;

  final TokenStorage storage;
  final Dio _dio; // Dio polos tanpa interceptor auth.
  final void Function()? onSessionExpired;

  Future<TokenPair?>? _inFlight;

  /// Mengembalikan token terbaru, atau null bila sesi berakhir.
  /// [failedAccessToken] = token yang dipakai request yang gagal; bila token tersimpan
  /// sudah berbeda, request lain sudah merefresh dan kita langsung pakai hasilnya.
  Future<TokenPair?> refresh({String? failedAccessToken}) {
    final running = _inFlight;
    if (running != null) return running;
    final f = _doRefresh(failedAccessToken)
        .whenComplete(() => _inFlight = null);
    _inFlight = f;
    return f;
  }

  Future<TokenPair?> _doRefresh(String? failedAccessToken) async {
    final current = await storage.read();
    if (current == null) return null;
    if (failedAccessToken != null && current.accessToken != failedAccessToken) {
      return current; // Sudah dirotasi oleh refresh sebelumnya.
    }
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': current.refreshToken},
      );
      final body = res.data!;
      final next = TokenPair(
        accessToken: body['accessToken'] as String,
        refreshToken: body['refreshToken'] as String,
      );
      await storage.write(next);
      return next;
    } on DioException catch (e) {
      final err = AppException.fromDio(e);
      // Hanya hapus sesi bila server MENOLAK token. Gangguan jaringan -> pertahankan token
      // (kasir tetap bisa bekerja offline).
      if (err.statusCode == 401 || err.code == ErrorCodes.invalidRefreshToken) {
        await storage.clear();
        onSessionExpired?.call();
        return null;
      }
      rethrow;
    }
  }
}

/// Menempel Bearer token dan mengulang request sekali setelah refresh bila 401.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.storage,
    required this.refresher,
    required this.dio,
  });

  final TokenStorage storage;
  final TokenRefresher refresher;
  final Dio dio;

  static const _retriedKey = 'auth_retried';
  static const _noAuthKey = 'no_auth';

  /// Tandai request publik (login) agar tidak ditempeli token & tidak di-refresh.
  static Options noAuth([Options? base]) =>
      (base ?? Options()).copyWith(extra: {...?base?.extra, _noAuthKey: true});

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[_noAuthKey] != true) {
      final t = await storage.read();
      if (t != null) {
        options.headers['Authorization'] = 'Bearer ${t.accessToken}';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final req = err.requestOptions;
    final is401 = err.response?.statusCode == 401;
    if (!is401 ||
        req.extra[_noAuthKey] == true ||
        req.extra[_retriedKey] == true) {
      return handler.next(err);
    }
    final used = (req.headers['Authorization'] as String?)?.replaceFirst(
      'Bearer ',
      '',
    );
    try {
      final tokens = await refresher.refresh(failedAccessToken: used);
      if (tokens == null) return handler.next(err);
      req.extra[_retriedKey] = true;
      req.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
      final res = await dio.fetch<dynamic>(req);
      handler.resolve(res);
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
