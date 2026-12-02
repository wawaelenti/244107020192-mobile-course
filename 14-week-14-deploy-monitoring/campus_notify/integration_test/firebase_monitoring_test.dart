import 'dart:ui' as ui show PlatformDispatcher;

import 'package:campus_notify/main.dart' as app;
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final supported = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  testWidgets('enqueue a non-sensitive Firebase setup verification report', (
    tester,
  ) async {
    // Keep the test runner responsible for assertion/async test failures.
    final frameworkHandler = FlutterError.onError;
    final asyncHandler = ui.PlatformDispatcher.instance.onError;
    try {
      await app.main();
    } finally {
      FlutterError.onError = frameworkHandler;
      ui.PlatformDispatcher.instance.onError = asyncHandler;
    }
    await tester.pumpAndSettle();

    await FirebaseAnalytics.instance.logEvent(
      name: 'monitoring_setup_check',
      parameters: {'source': 'internal_test'},
    );
    await FirebaseCrashlytics.instance.recordError(
      StateError('WEEK14_FIREBASE_SETUP_CHECK'),
      StackTrace.current,
      reason: 'week14_setup_verification',
      fatal: false,
      printDetails: false,
    );
    await FirebaseCrashlytics.instance.sendUnsentReports();
    expect(Firebase.apps, isNotEmpty);
    // Native enqueue success is not proof of dashboard ingestion.
    // Verify this marker and the native app version in the Firebase console.
  }, skip: !supported);
}
