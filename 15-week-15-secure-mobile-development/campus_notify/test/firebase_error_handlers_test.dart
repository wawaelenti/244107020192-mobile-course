import 'dart:ui' as ui show PlatformDispatcher;

import 'package:campus_notify/main.dart';
import 'package:campus_notify/services/safe_error_reporter.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

class _Recorder extends Fake implements FirebaseCrashlytics {
  bool failDelivery = false;
  final records =
      <({String message, String stack, bool fatal, bool? printDetails})>[];
  @override
  Future<void> recordError(
    dynamic exception,
    StackTrace? stack, {
    dynamic reason,
    Iterable<Object> information = const [],
    bool? printDetails,
    bool fatal = false,
  }) async {
    expect(information, isEmpty);
    records.add((
      message: exception.toString(),
      stack: stack.toString(),
      fatal: fatal,
      printDetails: printDetails,
    ));
    if (failDelivery) throw StateError('fixture delivery failure');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FlutterExceptionHandler? framework;
  late bool Function(Object, StackTrace)? asynchronous;
  late _Recorder recorder;
  setUp(() {
    framework = FlutterError.onError;
    asynchronous = ui.PlatformDispatcher.instance.onError;
    recorder = _Recorder();
  });
  tearDown(() {
    FlutterError.onError = framework;
    ui.PlatformDispatcher.instance.onError = asynchronous;
  });
  test(
    'SEC-004 framework failure drops raw message/context/collector',
    () async {
      var collectorCalled = false;
      configureCrashlyticsHandlers(recorder);
      FlutterError.onError!(
        FlutterErrorDetails(
          exception: StateError('SYNTHETIC_PRIVATE_CANARY'),
          context: ErrorDescription('SYNTHETIC_PRIVATE_CONTEXT'),
          informationCollector: () {
            collectorCalled = true;
            return [];
          },
          stack: StackTrace.fromString(
            '#0 method (package:campus_notify/pages/login_page.dart:10:3)',
          ),
        ),
      );
      await Future<void>.value();
      final record = recorder.records.single;
      expect(record.message, isNot(contains('SYNTHETIC_PRIVATE')));
      expect(
        record.stack,
        contains('package:campus_notify/pages/login_page.dart:10:3'),
      );
      expect(record.fatal, isTrue);
      expect(record.printDetails, isFalse);
      expect(collectorCalled, isFalse);
    },
  );
  test('SEC-004 asynchronous failure is sanitized and handled', () async {
    configureCrashlyticsHandlers(recorder);
    final handled = ui.PlatformDispatcher.instance.onError!(
      StateError('SYNTHETIC_PRIVATE_CANARY'),
      StackTrace.current,
    );
    await Future<void>.value();
    expect(handled, isTrue);
    expect(
      recorder.records.single.message,
      isNot(contains('SYNTHETIC_PRIVATE')),
    );
    expect(recorder.records.single.fatal, isTrue);
    expect(recorder.records.single.printDetails, isFalse);
  });
  test('SEC-004 stack allowlist drops external URLs and filesystem paths', () {
    final trace = SafeErrorReporter.safeStack(
      StackTrace.fromString(
        '#0 safe (package:campus_notify/main.dart:10:2)\n'
        '#1 external (file:///private/fixture/file.dart:1:1)\n'
        '#2 remote (https://private.example.invalid/path?value=fixture)',
      ),
    );
    expect(trace.toString(), contains('package:campus_notify/main.dart:10:2'));
    expect(trace.toString(), isNot(contains('file:')));
    expect(trace.toString(), isNot(contains('https:')));
    expect(SafeErrorReporter.safeStack(null).toString(), isEmpty);
  });
  test(
    'SEC-004 failed delivery does not trigger recursive reporting',
    () async {
      recorder.failDelivery = true;
      configureCrashlyticsHandlers(recorder);
      FlutterError.onError!(
        FlutterErrorDetails(exception: StateError('fixture')),
      );
      await Future<void>.delayed(Duration.zero);
      expect(recorder.records, hasLength(1));
    },
  );
}
