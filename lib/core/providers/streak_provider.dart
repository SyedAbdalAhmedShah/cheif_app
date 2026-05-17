import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/streak_model.dart';

class StreakNotifier extends StateNotifier<StreakData> {
  StreakNotifier() : super(const StreakData()) {
    _init();
  }

  static const _kDailyStatus = 'streak_daily_status';
  static const _kBestStreak = 'streak_best';
  static const _kTotalDone = 'streak_total_done';
  static const _kLastWeekReset = 'streak_last_week_reset';
  static const _kCategoryDone = 'streak_category_done';

  Future<void> _init() async {
    await loadStreak();
    await checkAndResetWeekly();
  }

  Future<void> loadStreak() async {
    final prefs = await SharedPreferences.getInstance();

    final dailyRaw = prefs.getString(_kDailyStatus);
    Map<String, DayStatus> dailyStatus = {};
    if (dailyRaw != null) {
      final decoded = jsonDecode(dailyRaw) as Map<String, dynamic>;
      dailyStatus = decoded.map((k, v) {
        final s = DayStatus.values.firstWhere(
          (ds) => ds.name == v as String,
          orElse: () => DayStatus.empty,
        );
        return MapEntry(k, s);
      });
    }

    final bestStreak = prefs.getInt(_kBestStreak) ?? 0;
    final totalDone = prefs.getInt(_kTotalDone) ?? 0;

    final catRaw = prefs.getString(_kCategoryDone);
    Map<String, int> categoryDone = {};
    if (catRaw != null) {
      final decoded = jsonDecode(catRaw) as Map<String, dynamic>;
      categoryDone = decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    }

    final currentStreak = _computeCurrentStreak(dailyStatus);

    state = StreakData(
      dailyStatus: dailyStatus,
      currentStreak: currentStreak,
      bestStreak: max(bestStreak, currentStreak),
      totalDone: totalDone,
      allTimeCategoryDone: categoryDone,
    );
  }

  /// Call when all priorities for the day are completed.
  Future<void> markToday(bool completed) async {
    final today = _dateKey(DateTime.now());
    // Don't downgrade an already-done day
    if (completed && state.dailyStatus[today] == DayStatus.done) return;

    final updated = Map<String, DayStatus>.from(state.dailyStatus);
    updated[today] = completed ? DayStatus.done : DayStatus.missed;

    final newStreak = _computeCurrentStreak(updated);
    final newBest = max(state.bestStreak, newStreak);

    state = state.copyWith(
      dailyStatus: updated,
      currentStreak: newStreak,
      bestStreak: newBest,
    );
    await _saveStreak();
  }

  Future<void> incrementTotalDone(String categoryLabel) async {
    final newTotal = state.totalDone + 1;
    final updatedCat = Map<String, int>.from(state.allTimeCategoryDone);
    updatedCat[categoryLabel] = (updatedCat[categoryLabel] ?? 0) + 1;
    state = state.copyWith(totalDone: newTotal, allTimeCategoryDone: updatedCat);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kTotalDone, newTotal);
    await prefs.setString(_kCategoryDone, jsonEncode(updatedCat));
  }

  Future<void> decrementTotalDone(String categoryLabel) async {
    final newTotal = max(0, state.totalDone - 1);
    final updatedCat = Map<String, int>.from(state.allTimeCategoryDone);
    final current = updatedCat[categoryLabel] ?? 0;
    if (current > 0) updatedCat[categoryLabel] = current - 1;
    state = state.copyWith(totalDone: newTotal, allTimeCategoryDone: updatedCat);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kTotalDone, newTotal);
    await prefs.setString(_kCategoryDone, jsonEncode(updatedCat));
  }

  /// Returns all days of the current month with their status.
  List<MapEntry<int, DayStatus>> getCurrentMonthDays() {
    final now = DateTime.now();
    final daysInMonth = DateUtils.getDaysInMonth(now.year, now.month);
    final todayStart = DateTime(now.year, now.month, now.day);

    return List.generate(daysInMonth, (i) {
      final day = i + 1;
      final date = DateTime(now.year, now.month, day);

      DayStatus status;
      if (day == now.day) {
        status = DayStatus.today;
      } else if (date.isAfter(todayStart)) {
        status = DayStatus.empty;
      } else {
        status = state.dailyStatus[_dateKey(date)] ?? DayStatus.empty;
      }
      return MapEntry(day, status);
    });
  }

  int _computeCurrentStreak(Map<String, DayStatus> dailyStatus) {
    final now = DateTime.now();
    final todayKey = _dateKey(now);
    // Include today if it's marked done, otherwise start from yesterday.
    final startDay = dailyStatus[todayKey] == DayStatus.done ? 0 : 1;

    int streak = 0;
    for (int i = startDay; i <= 365; i++) {
      final key = _dateKey(now.subtract(Duration(days: i)));
      if (dailyStatus[key] == DayStatus.done) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  /// Runs on app launch every Monday to record the new week boundary.
  Future<void> checkAndResetWeekly() async {
    final now = DateTime.now();
    if (now.weekday != DateTime.monday) return;

    final mondayKey = _dateKey(now.subtract(Duration(days: now.weekday - 1)));
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_kLastWeekReset) == mondayKey) return;

    await prefs.setString(_kLastWeekReset, mondayKey);
    if (kDebugMode) debugPrint('[Streak] New week started: $mondayKey');
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _saveStreak() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kDailyStatus,
      jsonEncode(state.dailyStatus.map((k, v) => MapEntry(k, v.name))),
    );
    await prefs.setInt(_kBestStreak, state.bestStreak);
  }
}

final streakProvider = StateNotifierProvider<StreakNotifier, StreakData>(
  (ref) => StreakNotifier(),
);
