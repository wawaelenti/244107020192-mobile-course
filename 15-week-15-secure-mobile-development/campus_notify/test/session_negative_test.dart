import 'package:campus_notify/data/api_client.dart';
import 'package:campus_notify/data/api_errors.dart';
import 'package:campus_notify/data/auth_repository.dart';
import 'package:campus_notify/providers/auth_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/security_fakes.dart';

class _SessionRepository implements SessionRepository {
  int refreshes = 0;
  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async =>
      const AuthSession(access: 'fixture-access', refresh: 'fixture-refresh');
  @override
  Future<AuthSession> refresh(String refreshToken) async {
    refreshes++;
    return const AuthSession(
      access: 'fixture-rotated',
      refresh: 'fixture-next',
    );
  }
}

void main() {
  group('Negative session and authorization contracts', () {
    test('invalid login and empty refresh never reach transport', () async {
      var calls = 0;
      final transport = Dio()
        ..httpClientAdapter = CallbackAdapter((_) async {
          calls++;
          return jsonBody('{}', 200);
        });
      final repo = AuthRepository(client: transport);
      expect(
        () => repo.login(email: 'invalid', password: ''),
        throwsA(isA<AuthException>()),
      );
      expect(() => repo.refresh(''), throwsA(isA<AuthException>()));
      expect(calls, 0);
    });

    test(
      '403 for another-owner fixture denies data without refresh or logout',
      () async {
        final session = FakeTokenStore(
          access: 'fixture-access',
          refresh: 'fixture-refresh',
        );
        final auth = _SessionRepository();
        final client = buildApiClient(session, auth);
        addTearDown(() => client.close(force: true));
        var requests = 0;
        client.httpClientAdapter = CallbackAdapter((options) async {
          requests++;
          expect(options.path, '/notes/other-owner-fixture');
          return jsonBody('{"detail":"SYNTHETIC_PRIVATE_DETAILS"}', 403);
        });
        await expectLater(
          client.get<Object?>('/notes/other-owner-fixture'),
          throwsA(
            isA<DioException>()
                .having((e) => e.response?.statusCode, 'denied', 403)
                .having(
                  apiErrorMessage,
                  'safe message',
                  'Akses ditolak. Anda tidak memiliki izin.',
                ),
          ),
        );
        expect(requests, 1);
        expect(auth.refreshes, 0);
        expect(session.clears, 0);
        expect(session.access, 'fixture-access');
      },
    );

    test(
      'failed credential read rejects without sending a request or hanging',
      () async {
        final session = FakeTokenStore(access: 'fixture-access')
          ..failReadAccess = true;
        var requests = 0;
        var expired = 0;
        final client = buildApiClient(
          session,
          _SessionRepository(),
          onSessionExpired: () async {
            expired++;
          },
        );
        addTearDown(() => client.close(force: true));
        client.httpClientAdapter = CallbackAdapter((_) async {
          requests++;
          return jsonBody('{}', 200);
        });
        await expectLater(
          client.get<Object?>('/private').timeout(const Duration(seconds: 2)),
          throwsA(isA<DioException>()),
        );
        expect(requests, 0);
        expect(expired, 1);
        expect(session.access, isNull);
      },
    );

    for (final failure in ['readRefresh', 'save']) {
      test(
        '401 with storage failure at $failure denies without retry',
        () async {
          final session =
              FakeTokenStore(
                  access: 'fixture-access',
                  refresh: 'fixture-refresh',
                )
                ..failReadRefresh = failure == 'readRefresh'
                ..failSave = failure == 'save';
          final auth = _SessionRepository();
          var requests = 0;
          var expired = 0;
          final client = buildApiClient(
            session,
            auth,
            onSessionExpired: () async {
              expired++;
            },
          );
          addTearDown(() => client.close(force: true));
          client.httpClientAdapter = CallbackAdapter((_) async {
            requests++;
            return jsonBody('{}', 401);
          });
          await expectLater(
            client.get<Object?>('/private').timeout(const Duration(seconds: 2)),
            throwsA(
              isA<DioException>().having(
                (e) => e.toString(),
                'redaction',
                isNot(contains('SYNTHETIC_STORAGE_ERROR')),
              ),
            ),
          );
          expect(requests, 1);
          expect(expired, 1);
          expect(session.access, isNull);
          expect(session.refresh, isNull);
        },
      );
    }

    test('logout denies UI even when physical deletion fails', () async {
      final session = FakeTokenStore(
        access: 'fixture-access',
        refresh: 'fixture-refresh',
      );
      final container = ProviderContainer(
        overrides: [
          tokenStoreProvider.overrideWithValue(session),
          authRepositoryProvider.overrideWithValue(_SessionRepository()),
        ],
      );
      addTearDown(container.dispose);
      expect(await container.read(authStateProvider.future), isTrue);
      session.failClear = true;
      await container.read(authStateProvider.notifier).logout();
      expect(container.read(authStateProvider).hasError, isTrue);
      expect(container.read(authStateProvider).value ?? false, isFalse);
      expect(
        session.access,
        isNotNull,
      ); // Do not claim a failed delete succeeded.
    });
  });
}
