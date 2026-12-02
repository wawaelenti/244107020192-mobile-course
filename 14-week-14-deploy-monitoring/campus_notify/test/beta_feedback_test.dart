import 'dart:async';

import 'package:campus_notify/pages/home_page.dart';
import 'package:campus_notify/services/beta_feedback_analytics.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _RecordingAnalytics extends Fake implements FirebaseAnalytics {
  final events = <({String name, Map<String, Object>? parameters})>[];

  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
    List<AnalyticsEventItem>? items,
    AnalyticsCallOptions? callOptions,
  }) async {
    events.add((name: name, parameters: parameters));
  }
}

void main() {
  group('Beta feedback event privacy', () {
    for (final outcome in BetaFeedbackOutcome.values) {
      test('only sends fixed categories for ${outcome.name}', () async {
        final analytics = _RecordingAnalytics();

        await BetaFeedbackAnalytics(analytics).send(outcome);

        expect(analytics.events, hasLength(1));
        expect(analytics.events.single.name, 'beta_feedback_sent');
        expect(analytics.events.single.parameters, {
          'screen_name': 'home',
          'outcome': outcome.name,
        });
      });
    }
  });

  Future<void> openFeedback(
    WidgetTester tester,
    Future<void> Function(BetaFeedbackOutcome) send,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: HomePage(onSendBetaFeedback: send)),
      ),
    );
    await tester.tap(find.text('Kirim feedback beta'));
    await tester.pumpAndSettle();
  }

  group('Beta feedback UI', () {
    testWidgets('cancel does not record an event', (tester) async {
      final recorded = <BetaFeedbackOutcome>[];
      await openFeedback(tester, (outcome) async => recorded.add(outcome));
      expect(recorded, isEmpty);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(recorded, isEmpty);
      expect(find.text('Feedback dicatat untuk dikirim.'), findsNothing);
    });

    testWidgets(
      'selected feedback is recorded once and blocks duplicate taps',
      (tester) async {
        final recorded = <BetaFeedbackOutcome>[];
        final pending = Completer<void>();
        await openFeedback(tester, (outcome) {
          recorded.add(outcome);
          return pending.future;
        });

        await tester.tap(find.text('Alur berjalan baik'));
        await tester.pumpAndSettle();

        expect(recorded, [BetaFeedbackOutcome.success]);
        final button = tester.widget<OutlinedButton>(
          find.widgetWithText(OutlinedButton, 'Kirim feedback beta'),
        );
        expect(button.onPressed, isNull);
        expect(find.text('Feedback dicatat untuk dikirim.'), findsNothing);
        pending.complete();
        await tester.pumpAndSettle();
        expect(find.text('Feedback dicatat untuk dikirim.'), findsOneWidget);
      },
    );

    testWidgets('SDK failure shows retry message without claiming success', (
      tester,
    ) async {
      await openFeedback(tester, (_) async => throw StateError('SDK failed'));

      await tester.tap(find.text('Ada kendala'));
      await tester.pumpAndSettle();

      expect(find.text('Feedback dicatat untuk dikirim.'), findsNothing);
      expect(find.text('Feedback belum tercatat. Coba lagi.'), findsOneWidget);
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Kirim feedback beta'),
            )
            .onPressed,
        isNotNull,
      );
    });
  });
}
