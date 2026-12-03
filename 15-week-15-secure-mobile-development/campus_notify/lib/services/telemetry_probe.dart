import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

/// Synthetic data only. Completion means SDK calls returned, not ingestion.
class TelemetryProbe {
  const TelemetryProbe(this.analytics, this.crashlytics);

  static const eventName = 'monitoring_setup_check';
  static const errorMarker = 'WEEK14_FIREBASE_SETUP_CHECK';
  final FirebaseAnalytics analytics;
  final FirebaseCrashlytics crashlytics;

  Future<void> send() async {
    await analytics.logEvent(
      name: eventName,
      parameters: {'source': 'internal_test'},
    );
    await crashlytics.recordError(
      StateError(errorMarker),
      StackTrace.current,
      reason: 'week14_setup_verification',
      fatal: false,
      printDetails: false,
    );
    await crashlytics.sendUnsentReports();
  }
}
