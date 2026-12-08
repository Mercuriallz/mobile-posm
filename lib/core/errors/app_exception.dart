import 'package:dio/dio.dart';

/// Kesalahan dari backend (`{code,message,details}`) atau jaringan, sudah dinormalisasi.
class AppException implements Exception {
  const AppException({
    required this.code,
    required this.message,
    this.statusCode,
    this.details,
  });

  /// Kode stabil backend (lihat be-pos/src/common/errors/app.exception.ts)
  /// atau kode lokal: NETWORK, TIMEOUT, UNKNOWN.
  final String code;
  final String message;
  final int? statusCode;
  final Object? details;

  bool get isNetwork =>
      code == ErrorCodes.network || code == ErrorCodes.timeout;

  /// Teks Indonesia untuk ditampilkan ke kasir/pemilik.
  String get userMessage => indonesianMessageFor(code, fallback: message);

  factory AppException.fromDio(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic> && data['code'] is String) {
      return AppException(
        code: data['code'] as String,
        message: (data['message'] as String?) ?? '',
        statusCode: e.response?.statusCode,
        details: data['details'],
      );
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.receiveTimeout:
        return const AppException(code: ErrorCodes.timeout, message: 'Timeout');
      case DioExceptionType.connectionError:
        return const AppException(
          code: ErrorCodes.network,
          message: 'Tidak ada koneksi',
        );
      case DioExceptionType.badResponse:
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return AppException(
          code: e.response == null ? ErrorCodes.network : ErrorCodes.unknown,
          message: e.message ?? 'Kesalahan tidak dikenal',
          statusCode: e.response?.statusCode,
        );
    }
  }

  @override
  String toString() => 'AppException($code, $statusCode): $message';
}

class ErrorCodes {
  const ErrorCodes._();
  static const network = 'NETWORK';
  static const timeout = 'TIMEOUT';
  static const unknown = 'UNKNOWN';
  static const unauthorized = 'UNAUTHORIZED';
  static const invalidRefreshToken = 'INVALID_REFRESH_TOKEN';
  static const roleNotAllowed = 'ROLE_NOT_ALLOWED';
}

/// SATU-SATUNYA tempat pemetaan kode error backend -> teks Indonesia untuk UI.
String indonesianMessageFor(String code, {String fallback = ''}) {
  const map = <String, String>{
    // Lokal
    'NETWORK': 'Tidak ada koneksi ke server. Periksa internet lalu coba lagi.',
    'TIMEOUT': 'Server terlalu lama menjawab. Coba lagi sebentar.',
    'UNKNOWN': 'Terjadi kesalahan. Coba lagi.',
    // Umum
    'VALIDATION_FAILED': 'Data yang dimasukkan belum benar.',
    'UNAUTHORIZED': 'Sesi habis. Silakan masuk lagi.',
    'FORBIDDEN': 'Akun ini tidak punya akses untuk aksi tersebut.',
    'NOT_FOUND': 'Data tidak ditemukan.',
    'CONFLICT': 'Data bentrok dengan data lain.',
    'RATE_LIMITED': 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.',
    'INTERNAL': 'Server sedang bermasalah. Coba lagi nanti.',
    // Auth
    'INVALID_CREDENTIALS': 'Email/nomor HP atau kata sandi salah.',
    'ACCOUNT_DISABLED': 'Akun ini dinonaktifkan. Hubungi pemilik usaha.',
    'ROLE_NOT_ALLOWED': 'Akun kasir masuk lewat aplikasi kasir.',
    'INVALID_REFRESH_TOKEN': 'Sesi habis. Silakan masuk lagi.',
    'OTP_INVALID': 'Kode OTP salah.',
    'OTP_EXPIRED': 'Kode OTP sudah kedaluwarsa.',
    'OTP_LOCKED': 'Terlalu banyak salah kode OTP. Coba lagi nanti.',
    'OTP_TOO_SOON': 'Tunggu sebentar sebelum meminta kode baru.',
    'VERIFICATION_INVALID': 'Verifikasi tidak valid. Ulangi dari awal.',
    'EMAIL_TAKEN': 'Email sudah dipakai.',
    'PHONE_TAKEN': 'Nomor HP sudah dipakai.',
    // Outlet & staf
    'OUTLET_CODE_TAKEN': 'Kode outlet sudah dipakai.',
    'LAST_OUTLET': 'Outlet terakhir tidak bisa dihapus.',
    'STAFF_ROLE_INVALID': 'Peran staf tidak valid.',
    'CANNOT_MODIFY_SELF': 'Tidak bisa mengubah akun sendiri.',
    'CANNOT_MODIFY_OWNER': 'Akun pemilik tidak bisa diubah.',
    // Katalog
    'SKU_TAKEN': 'SKU sudah dipakai produk lain.',
    'BARCODE_TAKEN': 'Barcode sudah dipakai produk lain.',
    'CATEGORY_INVALID': 'Kategori tidak valid.',
    'MODIFIER_GROUP_INVALID': 'Grup modifier tidak valid.',
    'MODIFIER_SELECTION_INVALID': 'Pilihan modifier tidak sesuai aturan.',
    'OUTLET_PRICE_INVALID': 'Harga outlet tidak valid.',
    // Pembayaran, refund, struk
    'APPROVAL_INVALID': 'PIN manajer salah.',
    'ORDER_NOT_REFUNDABLE': 'Transaksi ini sudah di-refund.',
    'QRIS_NOT_FOUND': 'Tagihan QRIS tidak ditemukan.',
    'IDEMPOTENCY_KEY_IN_USE':
        'Permintaan sebelumnya masih diproses. Tunggu sebentar.',
    'IDEMPOTENCY_KEY_REUSED':
        'Permintaan tidak cocok dengan percobaan sebelumnya. Ulangi dari awal.',
  };
  return map[code] ?? (fallback.isNotEmpty ? fallback : map['UNKNOWN']!);
}
