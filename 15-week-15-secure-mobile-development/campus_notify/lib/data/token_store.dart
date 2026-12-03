abstract interface class TokenStore {
  Future<void> save({required String access, required String refresh});
  Future<String?> readAccess();
  Future<String?> readRefresh();
  Future<void> clear();
}

class TokenStorageException implements Exception {
  const TokenStorageException();
  @override
  String toString() => 'Penyimpanan sesi tidak tersedia. Silakan coba lagi.';
}
