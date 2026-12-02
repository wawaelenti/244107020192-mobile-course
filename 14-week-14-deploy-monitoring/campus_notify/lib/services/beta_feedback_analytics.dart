import 'package:firebase_analytics/firebase_analytics.dart';

enum BetaFeedbackOutcome { success, issue }

/// Only fixed categories are accepted; free text and identifiers stay out.
class BetaFeedbackAnalytics {
  const BetaFeedbackAnalytics(this._analytics);

  final FirebaseAnalytics _analytics;

  Future<void> send(BetaFeedbackOutcome outcome) {
    return _analytics.logEvent(
      name: 'beta_feedback_sent',
      parameters: {'screen_name': 'home', 'outcome': outcome.name},
    );
  }
}
