import 'package:campus_notify/main_telemetry_test.dart' as test_app;
import 'package:campus_notify/services/telemetry_probe.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_test/flutter_test.dart';

class _Analytics extends Fake implements FirebaseAnalytics {
  _Analytics(this.calls, {this.failSend = false});
  final List<String> calls;
  final bool failSend;
  String? event;
  Map<String, Object>? payload;

  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
    List<AnalyticsEventItem>? items,
    AnalyticsCallOptions? callOptions,
  }) async {
    calls.add('event');
    if (failSend) throw StateError('synthetic SDK failure');
    event = name;
    payload = parameters;
    expect(items, isNull);
  }
}

class _Crashlytics extends Fake implements FirebaseCrashlytics {
  _Crashlytics(this.calls, {this.failRecord = false});
  final List<String> calls;
  final bool failRecord;
  Object? error;
  StackTrace? trace;
  bool? isFatal;
  bool? printsDetails;
  Object? recordedReason;

  @override
  Future<void> recordError(
    dynamic exception,
    StackTrace? stack, {
    dynamic reason,
    Iterable<Object> information = const [],
    bool? printDetails,
    bool fatal = false,
  }) async {
    calls.add('nonfatal');
    if (failRecord) throw StateError('synthetic recording failure');
    error = exception;
    trace = stack;
    isFatal = fatal;
    printsDetails = printDetails;
    recordedReason = reason;
    expect(information, isEmpty);
  }

  @override
  Future<void> sendUnsentReports() async => calls.add('flush');

  @override
  void crash() => fail('The non-fatal probe must never force a crash.');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Telemetry probe', () {
    test(
      'sends only fixed data, one non-fatal with stack, then flushes',
      () async {
        final calls = <String>[];
        final analytics = _Analytics(calls);
        final crashlytics = _Crashlytics(calls);

        await TelemetryProbe(analytics, crashlytics).send();

        expect(calls, ['event', 'nonfatal', 'flush']);
        expect(analytics.event, 'monitoring_setup_check');
        expect(analytics.payload, {'source': 'internal_test'});
        expect(crashlytics.error, isA<StateError>());
        expect(
          crashlytics.error.toString(),
          contains(TelemetryProbe.errorMarker),
        );
        expect(crashlytics.trace, isA<StackTrace>());
        expect(crashlytics.isFatal, isFalse);
        expect(crashlytics.printsDetails, isFalse);
        expect(crashlytics.recordedReason, 'week14_setup_verification');
      },
    );

    test(
      'surfaces Analytics failure without claiming the probe completed',
      () async {
        final calls = <String>[];
        final probe = TelemetryProbe(
          _Analytics(calls, failSend: true),
          _Crashlytics(calls),
        );

        await expectLater(probe.send(), throwsStateError);
        expect(calls, ['event']);
      },
    );

    test(
      'surfaces Crashlytics failure without claiming reports were flushed',
      () async {
        final calls = <String>[];
        final probe = TelemetryProbe(
          _Analytics(calls),
          _Crashlytics(calls, failRecord: true),
        );

        await expectLater(probe.send(), throwsStateError);
        expect(calls, ['event', 'nonfatal']);
      },
    );

    test('test entry rejects startup without the test-device opt-in', () async {
      await expectLater(test_app.main(), throwsUnsupportedError);
    });
  });
}
