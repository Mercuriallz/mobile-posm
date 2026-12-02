import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenPair {
  const TokenPair({required this.accessToken, required this.refreshToken});
  final String accessToken;
  final String refreshToken;
}

/// Penyimpanan token. Implementasi nyata memakai Keystore/Keychain.
abstract class TokenStorage {
  Future<TokenPair?> read();
  Future<void> write(TokenPair tokens);
  Future<void> clear();
}

class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage])
    : _s = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _s;
  static const _kAccess = 'access_token';
  static const _kRefresh = 'refresh_token';

  @override
  Future<TokenPair?> read() async {
    final a = await _s.read(key: _kAccess);
    final r = await _s.read(key: _kRefresh);
    if (a == null || r == null) return null;
    return TokenPair(accessToken: a, refreshToken: r);
  }

  @override
  Future<void> write(TokenPair tokens) async {
    await _s.write(key: _kAccess, value: tokens.accessToken);
    await _s.write(key: _kRefresh, value: tokens.refreshToken);
  }

  @override
  Future<void> clear() async {
    await _s.delete(key: _kAccess);
    await _s.delete(key: _kRefresh);
  }
}

/// Untuk test.
class MemoryTokenStorage implements TokenStorage {
  TokenPair? _t;
  @override
  Future<TokenPair?> read() async => _t;
  @override
  Future<void> write(TokenPair tokens) async => _t = tokens;
  @override
  Future<void> clear() async => _t = null;
}
