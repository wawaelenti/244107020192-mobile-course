import 'package:campus_notify/data/auth_repository.dart';
import 'package:campus_notify/main.dart';
import 'package:campus_notify/providers/auth_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../tool/evidence/capture.dart';
import 'support/security_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadEvidenceFonts);
  testWidgets(
    'SEC-001 AFTER: rejected backend cannot enter home or show details',
    (tester) async {
      tester.view.physicalSize = const Size(1120, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final client = Dio()
        ..httpClientAdapter = CallbackAdapter(
          (_) async => jsonBody('{"detail":"SYNTHETIC_PRIVATE_CANARY"}', 401),
        );
      final repository = AuthRepository(
        baseUrl: 'https://api.example.invalid',
        client: client,
      );
      final session = MemorySession();
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ProviderScope(
            overrides: [
              tokenStoreProvider.overrideWithValue(session),
              authRepositoryProvider.overrideWithValue(repository),
            ],
            child: const MyApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).at(0),
        'fixture@example.invalid',
      );
      await tester.enterText(find.byType(TextField).at(1), 'fixture-only');
      await tester.tap(find.text('Login'));
      await tester.pumpAndSettle();
      expect(find.text('Login berhasil'), findsNothing);
      expect(session.access, isNull);
      expect(find.textContaining('SYNTHETIC_PRIVATE_CANARY'), findsNothing);
      expect(find.text(const AuthException().toString()), findsOneWidget);
      // Empty both fields before capturing; no input values appear in evidence.
      await tester.enterText(find.byType(TextField).at(0), '');
      await tester.enterText(find.byType(TextField).at(1), '');
      await captureWidget(tester, key, '02-sec001-after.png');
    },
  );
}
