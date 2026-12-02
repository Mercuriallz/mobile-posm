import 'dart:convert';

/// Klaim minimal dari access token (tanpa verifikasi tanda tangan: hanya untuk UI/sesi lokal).
class JwtClaims {
  const JwtClaims({required this.userId, required this.roles});
  final String userId;

  /// Peran dari klaim `roles[].r` (OWNER/MANAGER/CASHIER).
  final List<String> roles;

  /// Peran tertinggi: OWNER > MANAGER > CASHIER.
  String get topRole {
    for (final r in const ['OWNER', 'MANAGER', 'CASHIER']) {
      if (roles.contains(r)) return r;
    }
    return roles.isEmpty ? '' : roles.first;
  }

  static JwtClaims? tryParse(String token) {
    try {
      final parts = token.split('.');
      if (parts.length < 2) return null;
      final json = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      ) as Map<String, dynamic>;
      final sub = json['sub'] as String?;
      if (sub == null) return null;
      final roles = [
        for (final r in (json['roles'] as List<dynamic>? ?? const []))
          (r as Map<String, dynamic>)['r'] as String,
      ];
      return JwtClaims(userId: sub, roles: roles);
    } on Object {
      return null;
    }
  }
}
