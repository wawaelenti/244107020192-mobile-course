import 'dart:convert';
import 'dart:io';

import 'package:campus_notify/firebase_options.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late TargetPlatform? originalPlatform;
  setUp(() => originalPlatform = debugDefaultTargetPlatformOverride);
  tearDown(() => debugDefaultTargetPlatformOverride = originalPlatform);

  test('Android has generated FirebaseOptions before initializeApp', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    final options = DefaultFirebaseOptions.currentPlatform;

    expect(options.appId, contains(':android:'));
    expect(options.projectId, DefaultFirebaseOptions.web.projectId);
  });

  test('native Android config matches generated Dart config', () {
    final config = jsonDecode(
      File('android/app/google-services.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final clients = config['client'] as List<dynamic>;
    final client = clients.cast<Map<String, dynamic>>().singleWhere(
      (entry) =>
          entry['client_info']['android_client_info']['package_name'] ==
          'com.example.campus_notify',
    );
    final options = DefaultFirebaseOptions.android;

    expect(options.projectId, config['project_info']['project_id']);
    expect(options.appId, client['client_info']['mobilesdk_app_id']);
    expect(
      options.apiKey == client['api_key'][0]['current_key'],
      isTrue,
      reason: 'Native and Dart options must identify the same Firebase client.',
    );
  });
}
