import 'dart:ui' as ui show PlatformDispatcher;

import 'package:campus_notify/main.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingCrashlytics extends Fake implements FirebaseCrashlytics {
  final frameworkErrors = <FlutterErrorDetails>[];
  final asyncErrors = <({Object error, StackTrace? stack, bool fatal})>[];

  @override
  Future<void> recordFlutterFatalError(FlutterErrorDetails details) async {
    frameworkErrors.add(details);
  }

  @override
  Future<void> recordError(
    dynamic exception,
    StackTrace? stack, {
    dynamic reason,
    Iterable<Object> information = const [],
    bool? printDetails,
    bool fatal = false,
  }) async {
    asyncErrors.add((error: exception as Object, stack: stack, fatal: fatal));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Crashlytics error handlers', () {
    late FlutterExceptionHandler? originalFrameworkHandler;
    late bool Function(Object, StackTrace)? originalAsyncHandler;
    late _RecordingCrashlytics crashlytics;

    setUp(() {
      originalFrameworkHandler = FlutterError.onError;
      originalAsyncHandler = ui.PlatformDispatcher.instance.onError;
      crashlytics = _RecordingCrashlytics();
    });

    tearDown(() {
      FlutterError.onError = originalFrameworkHandler;
      ui.PlatformDispatcher.instance.onError = originalAsyncHandler;
    });

    test('meneruskan error framework ke recordFlutterFatalError', () async {
      configureCrashlyticsHandlers(crashlytics);
      final details = FlutterErrorDetails(
        exception: StateError('framework test'),
      );

      FlutterError.onError!(details);
      await Future<void>.value();

      expect(crashlytics.frameworkErrors, [same(details)]);
      expect(crashlytics.asyncErrors, isEmpty);
    });

    test(
      'meneruskan error async sebagai fatal dan mengembalikan true',
      () async {
        configureCrashlyticsHandlers(crashlytics);
        final error = StateError('async test');
        final stack = StackTrace.current;

        final handled = ui.PlatformDispatcher.instance.onError!(error, stack);
        await Future<void>.value();

        expect(handled, isTrue);
        expect(crashlytics.asyncErrors, hasLength(1));
        expect(crashlytics.asyncErrors.single.error, same(error));
        expect(crashlytics.asyncErrors.single.stack, same(stack));
        expect(crashlytics.asyncErrors.single.fatal, isTrue);
      },
    );
  });
}
