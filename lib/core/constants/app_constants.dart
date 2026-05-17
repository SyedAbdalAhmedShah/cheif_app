abstract final class AppConstants {
  // Shared Preferences keys
  static const String kOnboardingComplete = 'onboarding_complete';
  static const String kSelectedGoals = 'onboarding_goals';
  static const String kFocusDuration = 'focus_duration_minutes';
  static const String kLastGeneratedAt = 'ai_last_generated_at';
  static const String kCachedPriorities = 'ai_cached_priorities';
  static const String kCachedInsight = 'ai_cached_insight';
  static const String kCachedInsightDate = 'ai_cached_insight_date';
  static const String kMorningBriefingEnabled = 'morning_briefing_enabled';
  static const String kNotificationsEnabled = 'notifications_enabled';
  static const String kFocusSessionsToday = 'focus_sessions_today';
  static const String kFocusRemindersEnabled = 'focus_reminders_enabled';

  // Default values
  static const int defaultFocusDurationMinutes = 25;

  // Spacing
  static const double spacingXS = 4.0;
  static const double spacingS = 8.0;
  static const double spacingM = 16.0;
  static const double spacingL = 24.0;
  static const double spacingXL = 32.0;
  static const double spacingXXL = 48.0;

  // Border radius
  static const double radiusS = 8.0;
  static const double radiusM = 12.0;
  static const double radiusL = 16.0;
  static const double radiusXL = 24.0;
  static const double radiusRound = 100.0;

  // Fallback priorities shown when AI is unavailable
  static const List<Map<String, dynamic>> fallbackPriorities = [
    {
      'id': 'fallback_1',
      'title': 'Review your top revenue goal and identify one blocker',
      'tag': 'Revenue',
      'minutes': 30,
      'reasoning': 'Clarity on blockers is the first step to forward momentum.',
    },
    {
      'id': 'fallback_2',
      'title': 'Send one outreach message to a potential client',
      'tag': 'Revenue',
      'minutes': 20,
      'reasoning': 'Consistent outreach compounds over time.',
    },
    {
      'id': 'fallback_3',
      'title': 'Complete your most important deliverable first',
      'tag': 'Delivery',
      'minutes': 60,
      'reasoning': 'Eating the frog protects momentum for the rest of the day.',
    },
    {
      'id': 'fallback_4',
      'title': 'Take 30 minutes of focused exercise',
      'tag': 'Health',
      'minutes': 30,
      'reasoning': 'Physical movement improves cognitive output.',
    },
    {
      'id': 'fallback_5',
      'title': 'Plan and review tomorrow\'s schedule',
      'tag': 'Delivery',
      'minutes': 15,
      'reasoning': 'Closing the loop today sets up a strong tomorrow.',
    },
  ];
}
