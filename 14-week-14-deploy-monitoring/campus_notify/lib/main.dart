import 'dart:async';
import 'dart:ui' as ui show PlatformDispatcher;

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'firebase_options.dart';
import 'pages/login_page.dart';
import 'pages/home_page.dart';
import 'pages/announcement_page.dart';
import 'features/chat_screen.dart';
import 'providers/auth_provider.dart';
import 'services/push_service.dart';
import 'services/beta_feedback_analytics.dart';
import 'routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final nativeMonitoring =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);
  if (nativeMonitoring) {
    configureCrashlyticsHandlers(FirebaseCrashlytics.instance);
  }

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  runApp(
    ProviderScope(
      child: MyApp(
        analytics: kIsWeb || nativeMonitoring
            ? FirebaseAnalytics.instance
            : null,
      ),
    ),
  );
}

/// Called only after Firebase initialization on a supported native platform.
void configureCrashlyticsHandlers(FirebaseCrashlytics crashlytics) {
  FlutterError.onError = crashlytics.recordFlutterFatalError;
  ui.PlatformDispatcher.instance.onError = (error, stack) {
    unawaited(crashlytics.recordError(error, stack, fatal: true));
    return true;
  };
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key, this.enablePush = false, this.analytics});

  final bool enablePush;
  final FirebaseAnalytics? analytics;

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  late final GoRouter router;
  PushService? _pushService;

  @override
  void initState() {
    super.initState();

    router = GoRouter(
      observers: [
        if (widget.analytics case final analytics?)
          FirebaseAnalyticsObserver(analytics: analytics),
      ],
      redirect: (context, state) {
        final loggedIn = ref.read(authStateProvider).value ?? false;
        final goingLogin = state.matchedLocation == loginRoute;

        if (!loggedIn && !goingLogin) return loginRoute;
        if (loggedIn && goingLogin) return homeRoute;

        return null;
      },
      routes: [
        GoRoute(
          name: 'login',
          path: loginRoute,
          builder: (_, _) => const LoginPage(),
        ),
        GoRoute(
          name: 'home',
          path: homeRoute,
          builder: (_, _) => HomePage(
            onSendBetaFeedback: widget.analytics == null
                ? null
                : BetaFeedbackAnalytics(widget.analytics!).send,
          ),
        ),
        GoRoute(
          name: 'chat',
          path: chatRoute,
          builder: (_, _) => const ChatScreen(),
        ),
        GoRoute(
          name: 'announcement',
          path: announcementRoute,
          builder: (_, state) {
            return AnnouncementPage(id: state.pathParameters['id'] ?? '');
          },
        ),
      ],
    );

    if (widget.enablePush) {
      // _pushService = PushService(
      //   onRouteRequested: (route) => router.go(route),
      // );
      // unawaited(_pushService!.initialize());
    }
  }

  @override
  void dispose() {
    final pushService = _pushService;

    if (pushService != null) {
      unawaited(pushService.dispose());
    }

    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authStateProvider, (previous, next) {
      router.refresh();
    });

    return MaterialApp.router(
      title: 'Campus Notify',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      routerConfig: router,
    );
  }
}
