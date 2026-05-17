import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../providers/goals_provider.dart';
import '../providers/priorities_provider.dart';
import '../providers/streak_provider.dart';
import '../services/ai_service.dart';
import '../services/cache_service.dart';

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------
class AIGenerationState {
  const AIGenerationState({
    this.isLoading = false,
    this.error,
    this.lastGeneratedAt,
    this.insight = '',
    this.usingStaleCache = false,
    this.planJustUpdated = false,
  });

  final bool isLoading;
  final String? error;
  final DateTime? lastGeneratedAt;
  final String insight;
  final bool usingStaleCache;
  final bool planJustUpdated;

  AIGenerationState copyWith({
    bool? isLoading,
    String? error,
    DateTime? lastGeneratedAt,
    String? insight,
    bool? usingStaleCache,
    bool? planJustUpdated,
    bool clearError = false,
  }) {
    return AIGenerationState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      lastGeneratedAt: lastGeneratedAt ?? this.lastGeneratedAt,
      insight: insight ?? this.insight,
      usingStaleCache: usingStaleCache ?? this.usingStaleCache,
      planJustUpdated: planJustUpdated ?? this.planJustUpdated,
    );
  }
}

// ---------------------------------------------------------------------------
// Notifier
// ---------------------------------------------------------------------------
class AINotifier extends StateNotifier<AIGenerationState> {
  AINotifier(this._ref) : super(const AIGenerationState()) {
    _restoreLastGeneratedAt();
  }

  final Ref _ref;
  final _ai = AIService.instance;
  final _cache = CacheService.instance;

  Future<void> _restoreLastGeneratedAt() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(AppConstants.kLastGeneratedAt);
    if (str != null) {
      state = state.copyWith(lastGeneratedAt: DateTime.tryParse(str));
    }
  }

  bool shouldRegenerate() {
    final last = state.lastGeneratedAt;
    if (last == null) return true;
    final now = DateTime.now();
    final todayFiveAm = DateTime(now.year, now.month, now.day, 5);
    return last.isBefore(todayFiveAm);
  }

  // --------------------------------------------------------------------------
  // generatePriorities
  // --------------------------------------------------------------------------
  Future<void> generatePriorities({bool forceRefresh = false}) async {
    if (state.isLoading) return;

    if (!forceRefresh) {
      final cached = await _cache.loadCachedPriorities(maxAgeDays: 1);
      if (cached != null) {
        _ref.read(prioritiesProvider.notifier).replacePriorities(cached.priorities);
        state = state.copyWith(
          lastGeneratedAt: cached.generatedAt,
          clearError: true,
          usingStaleCache: false,
        );
        return;
      }
    }

    state = state.copyWith(isLoading: true, clearError: true, usingStaleCache: false);

    try {
      final goals = _ref.read(goalsProvider);
      final completed = _ref.read(prioritiesProvider.notifier).completedTitles;

      final connected = await _ai.isConnected();
      if (!connected) {
        await _handleOfflineFallback();
        return;
      }

      final priorities = await _ai.generateDailyPriorities(
        goals: goals.goals,
        focusTime: goals.focusTime,
        completedYesterday: completed,
      );

      if (priorities.isEmpty) {
        await _handleOfflineFallback();
        return;
      }

      final now = DateTime.now();
      _ref.read(prioritiesProvider.notifier).replacePriorities(priorities);
      await _cache.savePriorities(priorities, now);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.kLastGeneratedAt, now.toIso8601String());

      state = state.copyWith(
        isLoading: false,
        lastGeneratedAt: now,
        usingStaleCache: false,
        planJustUpdated: forceRefresh,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[AINotifier] generatePriorities error: $e');
      await _handleOfflineFallback();
    }
  }

  Future<void> _handleOfflineFallback() async {
    final staleCache = await _cache.loadCachedPriorities(maxAgeDays: 3);
    if (staleCache != null) {
      _ref.read(prioritiesProvider.notifier).replacePriorities(staleCache.priorities);
      state = state.copyWith(
        isLoading: false,
        lastGeneratedAt: staleCache.generatedAt,
        error: 'Using yesterday\'s plan. No internet connection.',
        usingStaleCache: true,
      );
      return;
    }

    final fallbacks = AppConstants.fallbackPriorities.asMap().entries.map((e) {
      final m = e.value;
      return Priority(
        id: m['id'] as String,
        title: m['title'] as String,
        category: TagCategory.values.firstWhere(
          (c) => c.label == (m['tag'] as String),
          orElse: () => TagCategory.delivery,
        ),
        minutes: m['minutes'] as int,
      );
    }).toList();

    _ref.read(prioritiesProvider.notifier).replacePriorities(fallbacks);
    state = state.copyWith(
      isLoading: false,
      error: 'Could not generate plan. Using last plan.',
      usingStaleCache: true,
    );
  }

  // --------------------------------------------------------------------------
  // generateInsight — builds prompt from real streak + category data
  // --------------------------------------------------------------------------
  Future<void> generateInsight() async {
    final cached = await _cache.loadCachedInsight();
    if (cached != null) {
      state = state.copyWith(insight: cached);
      return;
    }

    final priorities = _ref.read(prioritiesProvider);
    final streak = _ref.read(streakProvider);
    final completedToday = _ref.read(prioritiesProvider.notifier).completedCount;
    final categoryStats = _ref.read(prioritiesProvider.notifier).getCategoryStats();

    final categoryCompletion = {
      for (final e in categoryStats.entries) e.key.label: e.value.percent,
    };

    state = state.copyWith(isLoading: true);

    try {
      final insight = await _ai.generateWeeklyInsight(
        completedThisWeek: priorities.where((p) => p.isDone).toList(),
        categoryCompletion: categoryCompletion,
        currentStreak: streak.currentStreak,
        bestStreak: streak.bestStreak,
        totalDone: streak.totalDone,
        completedToday: completedToday,
      );

      if (insight.isNotEmpty) {
        await _cache.saveInsight(insight, DateTime.now());
        state = state.copyWith(isLoading: false, insight: insight);
      } else {
        state = state.copyWith(isLoading: false);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('[AINotifier] generateInsight error: $e');
      state = state.copyWith(isLoading: false);
    }
  }

  void clearError() => state = state.copyWith(clearError: true);
  void clearPlanJustUpdated() => state = state.copyWith(planJustUpdated: false);
}

// ---------------------------------------------------------------------------
// Provider
// ---------------------------------------------------------------------------
final aiProvider = StateNotifierProvider<AINotifier, AIGenerationState>(
  (ref) => AINotifier(ref),
);
