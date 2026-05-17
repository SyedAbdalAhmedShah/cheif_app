import 'package:flutter/foundation.dart';

enum DayStatus { done, missed, today, empty }

@immutable
class StreakData {
  const StreakData({
    this.dailyStatus = const {},
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.totalDone = 0,
    this.allTimeCategoryDone = const {},
  });

  /// Key is "yyyy-MM-dd", value is DayStatus.
  final Map<String, DayStatus> dailyStatus;
  final int currentStreak;
  final int bestStreak;
  final int totalDone;

  /// Key is category label string (e.g. "Revenue"), value is all-time task count.
  final Map<String, int> allTimeCategoryDone;

  StreakData copyWith({
    Map<String, DayStatus>? dailyStatus,
    int? currentStreak,
    int? bestStreak,
    int? totalDone,
    Map<String, int>? allTimeCategoryDone,
  }) {
    return StreakData(
      dailyStatus: dailyStatus ?? this.dailyStatus,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      totalDone: totalDone ?? this.totalDone,
      allTimeCategoryDone: allTimeCategoryDone ?? this.allTimeCategoryDone,
    );
  }
}
