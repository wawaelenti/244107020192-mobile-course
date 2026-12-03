import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'token_store.dart';

final class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';

  @override
  Future<void> save({required String access, required String refresh}) async {
    if (access.trim().isEmpty || refresh.trim().isEmpty) {
      throw ArgumentError('Session tokens must not be empty.');
    }
    try {
      await _storage.write(key: _accessKey, value: access);
      await _storage.write(key: _refreshKey, value: refresh);
    } catch (_) {
      // A failed pair write must not leave a usable partial session.
      try {
        await clear();
      } catch (_) {
        // Physical deletion can fail too; callers must deny access regardless.
      }
      throw const TokenStorageException();
    }
  }

  Future<String?> _read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      throw const TokenStorageException();
    }
  }

  @override
  Future<String?> readAccess() => _read(_accessKey);
  @override
  Future<String?> readRefresh() => _read(_refreshKey);

  @override
  Future<void> clear() async {
    var failed = false;
    for (final key in [_accessKey, _refreshKey, 'ai_api_key']) {
      try {
        await _storage.delete(key: key);
      } catch (_) {
        failed = true;
      }
    }
    if (failed) throw const TokenStorageException();
  }
}
