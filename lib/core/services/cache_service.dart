import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../providers/priorities_provider.dart';

class CacheService {
  CacheService._();
  static final CacheService instance = CacheService._();

  // --------------------------------------------------------------------------
  // Priorities
  // --------------------------------------------------------------------------
  Future<void> savePriorities(List<Priority> priorities, DateTime date) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(priorities.map(_priorityToMap).toList());
      await prefs.setString(AppConstants.kCachedPriorities, encoded);
      await prefs.setString(AppConstants.kLastGeneratedAt, date.toIso8601String());
    } catch (e) {
      if (kDebugMode) debugPrint('[Cache] savePriorities error: $e');
    }
  }

  /// Returns null if no cache exists or cache is older than [maxAgeDays] days.
  Future<({List<Priority> priorities, DateTime generatedAt})?> loadCachedPriorities({
    int maxAgeDays = 1,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(AppConstants.kCachedPriorities);
      final dateStr = prefs.getString(AppConstants.kLastGeneratedAt);
      if (raw == null || dateStr == null) return null;

      final generatedAt = DateTime.parse(dateStr);
      final age = DateTime.now().difference(generatedAt).inDays;
      if (age > maxAgeDays) return null;

      final list = (jsonDecode(raw) as List<dynamic>)
          .map((e) => _priorityFromMap(e as Map<String, dynamic>))
          .toList();
      return (priorities: list, generatedAt: generatedAt);
    } catch (e) {
      if (kDebugMode) debugPrint('[Cache] loadCachedPriorities error: $e');
      return null;
    }
  }

  // --------------------------------------------------------------------------
  // Insight
  // --------------------------------------------------------------------------
  Future<void> saveInsight(String insight, DateTime date) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.kCachedInsight, insight);
      await prefs.setString(AppConstants.kCachedInsightDate, date.toIso8601String());
    } catch (e) {
      if (kDebugMode) debugPrint('[Cache] saveInsight error: $e');
    }
  }

  Future<String?> loadCachedInsight() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final insight = prefs.getString(AppConstants.kCachedInsight);
      final dateStr = prefs.getString(AppConstants.kCachedInsightDate);
      if (insight == null || dateStr == null) return null;

      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final sameDay = date.year == now.year && date.month == now.month && date.day == now.day;
      return sameDay ? insight : null;
    } catch (e) {
      if (kDebugMode) debugPrint('[Cache] loadCachedInsight error: $e');
      return null;
    }
  }

  // --------------------------------------------------------------------------
  // Serialisation helpers
  // --------------------------------------------------------------------------
  Map<String, dynamic> _priorityToMap(Priority p) => {
        'id': p.id,
        'title': p.title,
        'category': p.category.name,
        'minutes': p.minutes,
        'isDone': p.isDone,
      };

  Priority _priorityFromMap(Map<String, dynamic> m) => Priority(
        id: m['id'] as String,
        title: m['title'] as String,
        category: TagCategory.values.firstWhere(
          (c) => c.name == m['category'],
          orElse: () => TagCategory.delivery,
        ),
        minutes: (m['minutes'] as num).toInt(),
        isDone: m['isDone'] as bool? ?? false,
      );
}
