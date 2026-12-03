import 'package:campus_notify/data/api_client.dart';
import 'package:campus_notify/data/api_errors.dart';
import 'package:campus_notify/data/auth_repository.dart';
import 'package:campus_notify/providers/auth_provider.dart';
import 'package:campus_notify/routes.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/security_fakes.dart';

class _Auth extends AuthRepository {
  _Auth(this.renew);
  final Future<AuthSession> Function() renew;
  int calls = 0;
  @override
  Future<AuthSession> refresh(String token) {
    calls++;
    return renew();
  }
}

void main() {
  test('routeFromMessage normalizes relative routes', () {
    expect(routeFromMessage({}), '/');
    expect(routeFromMessage({'route': ''}), '/');
    expect(routeFromMessage({'route': 'pengumuman/3'}), '/pengumuman/3');
    expect(routeFromMessage({'route': '/pengumuman/3'}), '/pengumuman/3');
  });
  test('API errors give a safe login prompt for 401', () {
    final options = RequestOptions(path: '/private');
    expect(
      apiErrorMessage(
        DioException(
          requestOptions: options,
          response: Response<dynamic>(requestOptions: options, statusCode: 401),
        ),
      ),
      'Sesi berakhir. Silakan login kembali.',
    );
  });
  test('timeouts and connection failures have safe messages', () {
    for (final type in [
      DioExceptionType.connectionTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
    ]) {
      expect(
        apiErrorMessage(
          DioException(
            requestOptions: RequestOptions(path: '/'),
            type: type,
          ),
        ),
        'Koneksi timeout. Silakan coba lagi.',
      );
    }
    expect(
      apiErrorMessage(
        DioException(
          requestOptions: RequestOptions(path: '/'),
          type: DioExceptionType.connectionError,
        ),
      ),
      'Tidak dapat terhubung ke server. Periksa koneksi internet.',
    );
  });
  test('unknown errors do not expose server detail', () {
    expect(
      apiErrorMessage(DioException(requestOptions: RequestOptions(path: '/'))),
      'Terjadi kesalahan. Silakan coba lagi.',
    );
  });
  test('401 rotates both credentials and retries once', () async {
    final store = MemorySession(
      access: 'fixture-old',
      refresh: 'fixture-old-refresh',
    );
    final auth = _Auth(
      () async =>
          const AuthSession(access: 'fixture-new', refresh: 'fixture-rotated'),
    );
    final client = buildApiClient(
      store,
      auth,
      baseUrl: 'https://api.example.invalid',
    );
    final headers = <Object?>[];
    client.httpClientAdapter = CallbackAdapter((options) async {
      headers.add(options.headers['Authorization']);
      return jsonBody('{}', headers.length == 1 ? 401 : 200);
    });
    expect((await client.get<dynamic>('/private')).statusCode, 200);
    expect(headers, ['Bearer fixture-old', 'Bearer fixture-new']);
    expect(auth.calls, 1);
    expect(store.refresh, 'fixture-rotated');
  });
  test('refresh failure removes session and does not retry', () async {
    final store = MemorySession(
      access: 'fixture-old',
      refresh: 'fixture-expired',
    );
    final auth = _Auth(() async => throw const AuthException());
    var expired = 0;
    var calls = 0;
    final client = buildApiClient(
      store,
      auth,
      baseUrl: 'https://api.example.invalid',
      onSessionExpired: () async {
        expired++;
      },
    );
    client.httpClientAdapter = CallbackAdapter((_) async {
      calls++;
      return jsonBody('{}', 401);
    });
    await expectLater(
      client.get<dynamic>('/private'),
      throwsA(isA<DioException>()),
    );
    expect(calls, 1);
    expect(auth.calls, 1);
    expect(expired, 1);
    expect(store.access, isNull);
    expect(store.refresh, isNull);
  });
  test('retried 401 stops instead of entering a refresh loop', () async {
    final store = MemorySession(
      access: 'fixture-old',
      refresh: 'fixture-refresh',
    );
    final auth = _Auth(
      () async =>
          const AuthSession(access: 'fixture-new', refresh: 'fixture-rotated'),
    );
    var calls = 0;
    final client = buildApiClient(
      store,
      auth,
      baseUrl: 'https://api.example.invalid',
    );
    client.httpClientAdapter = CallbackAdapter((_) async {
      calls++;
      return jsonBody('{}', 401);
    });
    await expectLater(
      client.get<dynamic>('/private'),
      throwsA(isA<DioException>()),
    );
    expect(calls, 2);
    expect(auth.calls, 1);
    expect(store.access, isNull);
  });
  test('restored session must be verified; later expiry logs out', () async {
    final store = MemorySession(
      access: 'fixture-old',
      refresh: 'fixture-refresh',
    );
    var renewals = 0;
    final auth = _Auth(() async {
      renewals++;
      if (renewals > 1) throw const AuthException();
      return const AuthSession(
        access: 'fixture-verified',
        refresh: 'fixture-rotated',
      );
    });
    final container = ProviderContainer(
      overrides: [
        tokenStoreProvider.overrideWithValue(store),
        authRepositoryProvider.overrideWithValue(auth),
        apiBaseUrlProvider.overrideWithValue('https://api.example.invalid'),
      ],
    );
    addTearDown(container.dispose);
    expect(await container.read(authStateProvider.future), isTrue);
    final client = container.read(apiClientProvider);
    client.httpClientAdapter = CallbackAdapter(
      (_) async => jsonBody('{}', 401),
    );
    await expectLater(
      client.get<dynamic>('/private'),
      throwsA(isA<DioException>()),
    );
    expect(container.read(authStateProvider).value, isFalse);
    expect(store.access, isNull);
    expect(renewals, 2);
  });
}
