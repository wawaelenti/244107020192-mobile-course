import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../data/api_client.dart';
import '../data/auth_repository.dart';
import '../data/token_store.dart';
import '../data/secure_token_store.dart';

final tokenStoreProvider = Provider<TokenStore>((ref) {
  return SecureTokenStore();
});

final authRepositoryProvider = Provider<SessionRepository>((ref) {
  return AuthRepository(baseUrl: ref.watch(apiBaseUrlProvider));
});

final apiBaseUrlProvider = Provider<String>((ref) {
  return AppConfig.apiBaseUrl;
});

final apiClientProvider = Provider<Dio>((ref) {
  return buildApiClient(
    ref.watch(tokenStoreProvider),
    ref.watch(authRepositoryProvider),
    baseUrl: ref.watch(apiBaseUrlProvider),
    onSessionExpired: () async {
      ref.read(authStateProvider.notifier).handleSessionExpired();
    },
  );
});

final authStateProvider = AsyncNotifierProvider<AuthNotifier, bool>(
  AuthNotifier.new,
);

class AuthNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final store = ref.watch(tokenStoreProvider);
    try {
      final token = await store.readAccess();
      if (token == null) return false;
      final refresh = await store.readRefresh();
      if (refresh == null || refresh.isEmpty) {
        await store.clear();
        return false;
      }
      final verified = await ref.read(authRepositoryProvider).refresh(refresh);
      await store.save(access: verified.access, refresh: verified.refresh);
      return true;
    } catch (_) {
      try {
        await store.clear();
      } catch (_) {
        throw const TokenStorageException();
      }
      return false;
    }
  }

  Future<void> login(String email, String password) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      final session = await ref
          .read(authRepositoryProvider)
          .login(email: email, password: password);

      await ref
          .read(tokenStoreProvider)
          .save(access: session.access, refresh: session.refresh);

      return true;
    });
  }

  Future<void> logout() async {
    // Revoke UI access even if the platform refuses credential deletion.
    state = const AsyncData(false);
    try {
      await ref.read(tokenStoreProvider).clear();
    } catch (_) {
      state = AsyncError(const TokenStorageException(), StackTrace.empty);
    }
  }

  void handleSessionExpired() {
    state = const AsyncData(false);
  }
}
