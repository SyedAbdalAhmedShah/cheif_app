import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GoalsState {
  const GoalsState({
    this.goals = const ['', '', ''],
    this.focusTime = '',
    this.goalProgress = const {},
  });

  final List<String> goals;
  final String focusTime;
  /// Maps goal string → progress value 0.0 – 1.0
  final Map<String, double> goalProgress;

  double progressFor(int index) {
    if (index < 0 || index >= goals.length) return 0.0;
    return goalProgress[goals[index]] ?? 0.0;
  }

  GoalsState copyWith({
    List<String>? goals,
    String? focusTime,
    Map<String, double>? goalProgress,
  }) {
    return GoalsState(
      goals: goals ?? this.goals,
      focusTime: focusTime ?? this.focusTime,
      goalProgress: goalProgress ?? this.goalProgress,
    );
  }
}

class GoalsNotifier extends StateNotifier<GoalsState> {
  GoalsNotifier() : super(const GoalsState()) {
    loadGoals();
  }

  static const _goalsKey = 'onboarding_goals';
  static const _focusKey = 'focus_duration_minutes';
  static const _progressKey = 'goal_progress_map';

  Future<void> loadGoals() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_goalsKey);
    final focusTime = prefs.getString(_focusKey) ?? '';
    final progressRaw = prefs.getString(_progressKey);

    List<String> goals = ['', '', ''];
    if (raw != null) {
      goals = List<String>.from(jsonDecode(raw) as List);
    }

    Map<String, double> goalProgress = {};
    if (progressRaw != null) {
      final decoded = jsonDecode(progressRaw) as Map<String, dynamic>;
      goalProgress = decoded.map((k, v) => MapEntry(k, (v as num).toDouble()));
    }

    state = GoalsState(goals: goals, focusTime: focusTime, goalProgress: goalProgress);
  }

  Future<void> saveGoals(List<String> goals) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_goalsKey, jsonEncode(goals));
    state = state.copyWith(goals: goals);
  }

  Future<void> saveFocusTime(String time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_focusKey, time);
    state = state.copyWith(focusTime: time);
  }

  Future<void> updateGoalProgress(int goalIndex, double value) async {
    if (goalIndex < 0 || goalIndex >= state.goals.length) return;
    final goal = state.goals[goalIndex];
    if (goal.isEmpty) return;

    final updated = Map<String, double>.from(state.goalProgress);
    updated[goal] = value.clamp(0.0, 1.0);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_progressKey, jsonEncode(updated));
    state = state.copyWith(goalProgress: updated);
  }
}

final goalsProvider = StateNotifierProvider<GoalsNotifier, GoalsState>(
  (ref) => GoalsNotifier(),
);
