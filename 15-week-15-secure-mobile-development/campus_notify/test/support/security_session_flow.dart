import 'package:campus_notify/data/api_errors.dart';
import 'package:campus_notify/data/auth_repository.dart';
import 'package:campus_notify/features/notes/data/providers/note_data_providers.dart';
import 'package:campus_notify/features/notes/data/repositories/cached_note_repository.dart';
import 'package:campus_notify/features/notes/data/repositories/json_note_repository.dart';
import 'package:campus_notify/main.dart';
import 'package:campus_notify/pages/login_page.dart';
import 'package:campus_notify/providers/auth_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'security_fakes.dart';

class _Flow {
  final tokens = FakeTokenStore();
  int refreshes = 0;
  bool revoked = false;
  late final backend = Dio()
    ..httpClientAdapter = CallbackAdapter((options) async {
      if (options.path == '/auth/login') {
        return jsonBody(
          '{"access_token":"fixture-access","refresh_token":"fixture-refresh"}',
          200,
        );
      }
      refreshes++;
      if (revoked) return jsonBody('{}', 401);
      return jsonBody(
        '{"access_token":"fixture-rotated","refresh_token":"fixture-next"}',
        200,
      );
    });
  late final auth = AuthRepository(client: backend);
  late ProviderContainer container;
  late GoRouter router;

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokens),
          authRepositoryProvider.overrideWithValue(auth),
          noteRepositoryProvider.overrideWithValue(
            CachedNoteRepository(
              JsonNoteRepository(read: () => null, write: (_) {}),
            ),
          ),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(LoginPage));
    container = ProviderScope.containerOf(context);
    router = GoRouter.of(context);
    final api = container.read(apiClientProvider);
    addTearDown(() {
      api.close(force: true);
      backend.close(force: true);
    });
  }

  Future<void> login(WidgetTester tester) async {
    await tester.enterText(
      find.byType(TextField).at(0),
      'fixture@example.invalid',
    );
    await tester.enterText(find.byType(TextField).at(1), 'fixture-only');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.text('Login berhasil'), findsOneWidget);
  }
}

// Same component flows run in widget tests and the device integration entry.
// All backends/storage are synthetic. Certificate rejection is fault injection,
// NOT a TLS handshake or proof of pinning on an Android/iOS device.
void registerSecuritySessionFlows() {
  testWidgets(
    'security flow: login, 401 refresh rotation, logout, denied route',
    (tester) async {
      final flow = _Flow();
      await flow.open(tester);
      flow.router.go('/pengumuman/fixture');
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('Pengumuman dengan ID fixture'), findsNothing);
      await flow.login(tester);
      final api = flow.container.read(apiClientProvider);
      final headers = <Object?>[];
      api.httpClientAdapter = CallbackAdapter((options) async {
        headers.add(options.headers['Authorization']);
        return jsonBody('{"ok":true}', headers.length == 1 ? 401 : 200);
      });
      // Widget tests fake time; let real Dio Future scheduling complete explicitly.
      await tester.runAsync(() async {
        final response = await api.get<Object?>('/private');
        expect(response.statusCode, 200);
      });
      expect(headers, ['Bearer fixture-access', 'Bearer fixture-rotated']);
      expect(flow.refreshes, 1);
      expect(await flow.tokens.readRefresh(), 'fixture-next');
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(await flow.tokens.readAccess(), isNull);
      expect(await flow.tokens.readRefresh(), isNull);
      flow.router.go('/pengumuman/fixture');
      await tester.pumpAndSettle();
      expect(find.text('Pengumuman dengan ID fixture'), findsNothing);
    },
  );

  testWidgets(
    'security flow: revoked refresh expires session and closes notes',
    (tester) async {
      final flow = _Flow();
      await flow.open(tester);
      await flow.login(tester);
      await tester.tap(find.text('Catatan offline'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada catatan.'), findsOneWidget);
      flow.revoked = true;
      final api = flow.container.read(apiClientProvider);
      api.httpClientAdapter = CallbackAdapter((_) async => jsonBody('{}', 401));
      await tester.runAsync(() async {
        await expectLater(
          api.get<Object?>('/private'),
          throwsA(isA<DioException>()),
        );
      });
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('Belum ada catatan.'), findsNothing);
      expect(find.text('Login berhasil'), findsNothing);
      expect(await flow.tokens.readAccess(), isNull);
      expect(await flow.tokens.readRefresh(), isNull);
      expect(flow.refreshes, 1);
    },
  );

  testWidgets(
    'security flow: simulated certificate rejection never triggers refresh',
    (tester) async {
      final flow = _Flow();
      await flow.open(tester);
      await flow.login(tester);
      final api = flow.container.read(apiClientProvider);
      api.httpClientAdapter = CallbackAdapter((options) async {
        throw DioException.badCertificate(requestOptions: options);
      });
      await tester.runAsync(() async {
        await expectLater(
          api.get<Object?>('/private'),
          throwsA(
            isA<DioException>()
                .having(
                  (e) => e.type,
                  'rejection',
                  DioExceptionType.badCertificate,
                )
                .having(
                  apiErrorMessage,
                  'safe message',
                  'Koneksi aman tidak dapat diverifikasi.',
                ),
          ),
        );
      });
      expect(flow.refreshes, 0);
      expect(flow.tokens.access, 'fixture-access');
      expect(flow.container.read(authStateProvider).value, isTrue);
    },
  );
}
