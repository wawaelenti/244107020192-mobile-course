import 'package:campus_notify/data/auth_repository.dart';
import 'package:campus_notify/data/api_client.dart';
import 'package:campus_notify/data/secure_token_store.dart';
import 'package:campus_notify/providers/auth_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/security_fakes.dart';

AuthRepository repository(CallbackAdapter adapter) {
  final client = Dio()..httpClientAdapter = adapter;
  return AuthRepository(baseUrl: 'https://api.example.invalid', client: client);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('SEC-001 server authentication', () {
    test('a plausible credential shape is not enough to log in', () async {
      final repo = repository(
        CallbackAdapter(
          (_) async =>
              jsonBody('{"detail":"SYNTHETIC_PRIVATE_SERVER_DETAIL"}', 401),
        ),
      );
      await expectLater(
        repo.login(email: 'fixture@example.invalid', password: 'fixture-only'),
        throwsA(
          isA<AuthException>().having(
            (e) => e.toString(),
            'safe message',
            isNot(contains('SYNTHETIC_PRIVATE_SERVER_DETAIL')),
          ),
        ),
      );
    });
    test(
      'valid backend token pair is accepted and refresh can rotate',
      () async {
        final paths = <String>[];
        final repo = repository(
          CallbackAdapter((options) async {
            paths.add(options.path);
            return jsonBody(
              '{"access_token":"fixture-access","refresh_token":"fixture-refresh"}',
              200,
            );
          }),
        );
        expect(
          (await repo.login(
            email: 'fixture@example.invalid',
            password: 'fixture-only',
          )).access,
          'fixture-access',
        );
        expect(
          (await repo.refresh('fixture-refresh')).refresh,
          'fixture-refresh',
        );
        expect(paths, ['/auth/login', '/auth/refresh']);
      },
    );
    test('missing/empty/malformed backend tokens fail closed', () async {
      for (final body in ['{}', '{"access_token":""}', '[]']) {
        final repo = repository(
          CallbackAdapter((_) async => jsonBody(body, 200)),
        );
        await expectLater(
          repo.login(
            email: 'fixture@example.invalid',
            password: 'fixture-only',
          ),
          throwsA(isA<AuthException>()),
        );
      }
    });
    test('offline transport cannot mint a local session', () async {
      final repo = repository(
        CallbackAdapter((_) async => throw StateError('fixture offline')),
      );
      await expectLater(
        repo.login(email: 'fixture@example.invalid', password: 'fixture-only'),
        throwsA(isA<AuthException>()),
      );
    });
    test('persisted legacy token does not grant access without backend verification', () async {
      final store = MemorySession(
        access: 'fixture-legacy',
        refresh: 'fixture-refresh',
      );
      final repo = repository(
        CallbackAdapter((_) async => jsonBody('{}', 401)),
      );
      final container = ProviderContainer(
        overrides: [
          tokenStoreProvider.overrideWithValue(store),
          authRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);
      expect(await container.read(authStateProvider.future), isFalse);
      expect(store.access, isNull);
      expect(store.refresh, isNull);
    });
  });
  group('SEC-002 endpoint boundary', () {
    test('HTTP base URL is rejected without exposing its contents', () {
      expect(
        () => buildApiClient(
          MemorySession(),
          AuthRepository(),
          baseUrl: 'http://api.example.invalid',
        ),
        throwsArgumentError,
      );
    });
    test(
      'cross-origin, HTTP and URL credentials are blocked before token access',
      () async {
        final store = MemorySession(access: 'fixture-access');
        var requests = 0;
        final client = buildApiClient(
          store,
          AuthRepository(),
          baseUrl: 'https://api.example.invalid',
        );
        client.httpClientAdapter = CallbackAdapter((_) async {
          requests++;
          return jsonBody('{}', 200);
        });
        for (final url in [
          'https://other.example.invalid/private',
          'http://api.example.invalid/private',
          'https://name@api.example.invalid/private',
        ]) {
          await expectLater(
            client.get<dynamic>(url),
            throwsA(isA<DioException>()),
          );
        }
        expect(store.accessReads, 0);
        expect(requests, 0);
      },
    );
    test(
      'same-origin request uses token and refuses automatic redirects',
      () async {
        final store = MemorySession(access: 'fixture-access');
        final client = buildApiClient(
          store,
          AuthRepository(),
          baseUrl: 'https://api.example.invalid',
        );
        var calls = 0;
        client.httpClientAdapter = CallbackAdapter((options) async {
          calls++;
          expect(options.headers['Authorization'], 'Bearer fixture-access');
          expect(options.followRedirects, isFalse);
          return ResponseBody.fromString(
            '',
            302,
            headers: {
              'location': ['https://other.example.invalid'],
            },
          );
        });
        await expectLater(
          client.get<dynamic>('/private'),
          throwsA(isA<DioException>()),
        );
        expect(calls, 1);
      },
    );
  });
  test(
    'SEC-003 logout removes credentials but preserves quota and settings',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        'access_token': 'fixture-access',
        'refresh_token': 'fixture-refresh',
        'ai_api_key': 'fixture-key',
        'ai_daily_usage': 'fixture-count',
        'setting': 'keep',
      });
      addTearDown(() => FlutterSecureStorage.setMockInitialValues({}));
      await SecureTokenStore().clear();
      const storage = FlutterSecureStorage();
      expect(await storage.read(key: 'access_token'), isNull);
      expect(await storage.read(key: 'refresh_token'), isNull);
      expect(await storage.read(key: 'ai_api_key'), isNull);
      expect(await storage.read(key: 'ai_daily_usage'), 'fixture-count');
      expect(await storage.read(key: 'setting'), 'keep');
    },
  );
}
