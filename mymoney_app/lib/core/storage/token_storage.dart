import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Penyimpanan token JWT di keystore/keychain perangkat.
class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _accessKey = 'mymoney_access_token';
  static const String _refreshKey = 'mymoney_refresh_token';

  final FlutterSecureStorage _storage;

  String? _accessCache;
  String? _refreshCache;

  Future<void> load() async {
    _accessCache = await _storage.read(key: _accessKey);
    _refreshCache = await _storage.read(key: _refreshKey);
  }

  String? get accessToken => _accessCache;
  String? get refreshToken => _refreshCache;
  bool get hasTokens => _refreshCache != null && _refreshCache!.isNotEmpty;

  Future<void> save({required String accessToken, required String refreshToken}) async {
    _accessCache = accessToken;
    _refreshCache = refreshToken;
    await _storage.write(key: _accessKey, value: accessToken);
    await _storage.write(key: _refreshKey, value: refreshToken);
  }

  Future<void> clear() async {
    _accessCache = null;
    _refreshCache = null;
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}
