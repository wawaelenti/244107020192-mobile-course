import 'dart:async';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Raw exception messages/context/collectors must not reach telemetry.
class SafeErrorReporter {
  const SafeErrorReporter(this.crashlytics);
  final FirebaseCrashlytics crashlytics;

  static StackTrace safeStack(StackTrace? stack) {
    final frames = RegExp(r'package:campus_notify/[a-zA-Z0-9_/]+\.dart:\d+:\d+')
        .allMatches(stack?.toString() ?? '')
        .take(12)
        .toList();
    return StackTrace.fromString(
      [
        for (var i = 0; i < frames.length; i++)
          '#$i app_frame (${frames[i].group(0)})',
      ].join('\n'),
    );
  }

  void framework(FlutterErrorDetails details) {
    unawaited(
      crashlytics
          .recordError(
            StateError('Flutter framework failure'),
            safeStack(details.stack),
            reason: 'flutter_framework',
            fatal: true,
            printDetails: false,
          )
          .catchError((Object _) {
            // A reporting failure must not recurse through the global handler.
          }),
    );
  }

  bool asynchronous(Object error, StackTrace stack) {
    unawaited(
      crashlytics
          .recordError(
            StateError('Unhandled asynchronous failure'),
            safeStack(stack),
            reason: 'platform_dispatcher',
            fatal: true,
            printDetails: false,
          )
          .catchError((Object _) {
            // Keep original app failure handling independent of delivery failure.
          }),
    );
    return true;
  }
}
