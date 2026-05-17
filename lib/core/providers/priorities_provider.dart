import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax/iconsax.dart';
import '../../core/theme/app_colors.dart';
import 'streak_provider.dart';

enum TagCategory { revenue, health, delivery, learning, admin }

extension TagCategoryExt on TagCategory {
  Color get color {
    switch (this) {
      case TagCategory.revenue:
        return AppColors.amber;
      case TagCategory.health:
        return AppColors.teal;
      case TagCategory.delivery:
        return AppColors.purple;
      case TagCategory.learning:
        return AppColors.purple;
      case TagCategory.admin:
        return AppColors.textSecondary;
    }
  }

  Color get dimColor {
    switch (this) {
      case TagCategory.revenue:
        return AppColors.amberDim;
      case TagCategory.health:
        return AppColors.tealDim;
      case TagCategory.delivery:
        return AppColors.purpleDim;
      case TagCategory.learning:
        return AppColors.purpleDim;
      case TagCategory.admin:
        return AppColors.surfaceElevated;
    }
  }

  String get label {
    switch (this) {
      case TagCategory.revenue:
        return 'Revenue';
      case TagCategory.health:
        return 'Health';
      case TagCategory.delivery:
        return 'Delivery';
      case TagCategory.learning:
        return 'Learning';
      case TagCategory.admin:
        return 'Admin';
    }
  }

  IconData get icon {
    switch (this) {
      case TagCategory.revenue:
        return Iconsax.dollar_circle;
      case TagCategory.health:
        return Iconsax.heart;
      case TagCategory.delivery:
        return Iconsax.send_1;
      case TagCategory.learning:
        return Iconsax.book_1;
      case TagCategory.admin:
        return Iconsax.clipboard_text;
    }
  }
}

// ---------------------------------------------------------------------------
// Priority model
// ---------------------------------------------------------------------------
class Priority {
  const Priority({
    required this.id,
    required this.title,
    required this.category,
    required this.minutes,
    this.isDone = false,
  });

  final String id;
  final String title;
  final TagCategory category;
  final int minutes;
  final bool isDone;

  Priority copyWith({bool? isDone}) {
    return Priority(
      id: id,
      title: title,
      category: category,
      minutes: minutes,
      isDone: isDone ?? this.isDone,
    );
  }
}

// ---------------------------------------------------------------------------
// CategoryStats model
// ---------------------------------------------------------------------------
class CategoryStats {
  const CategoryStats({
    required this.category,
    required this.total,
    required this.completed,
  });

  final TagCategory category;
  final int total;
  final int completed;

  double get percent => total == 0 ? 0.0 : completed / total;
  String get name => category.label;
  Color get color => category.color;
  Color get dimColor => category.dimColor;
  IconData get icon => category.icon;
}

// ---------------------------------------------------------------------------
// Notifier
// ---------------------------------------------------------------------------
class PrioritiesNotifier extends StateNotifier<List<Priority>> {
  PrioritiesNotifier(this._ref)
      : super(const [
          Priority(id: '1', title: 'Finalise Q3 revenue proposal', category: TagCategory.revenue, minutes: 45, isDone: true),
          Priority(id: '2', title: 'Send follow-up to 3 leads', category: TagCategory.revenue, minutes: 20, isDone: true),
          Priority(id: '3', title: '30-min morning run', category: TagCategory.health, minutes: 30, isDone: true),
          Priority(id: '4', title: 'Review app design mockups', category: TagCategory.delivery, minutes: 60, isDone: false),
          Priority(id: '5', title: 'Write weekly reflection', category: TagCategory.delivery, minutes: 15, isDone: false),
        ]);

  final Ref _ref;

  void togglePriority(String id) {
    final target = state.firstWhere((p) => p.id == id);
    final newIsDone = !target.isDone;

    state = [
      for (final p in state)
        if (p.id == id) p.copyWith(isDone: newIsDone) else p,
    ];

    // Track all-time stats
    final streak = _ref.read(streakProvider.notifier);
    if (newIsDone) {
      streak.incrementTotalDone(target.category.label);
    } else {
      streak.decrementTotalDone(target.category.label);
    }

    // Mark today as complete when every priority is done
    if (state.isNotEmpty && state.every((p) => p.isDone)) {
      streak.markToday(true);
    }
  }

  void replacePriorities(List<Priority> priorities) {
    state = priorities;
  }

  /// Returns CategoryStats for each category that has at least one priority.
  Map<TagCategory, CategoryStats> getCategoryStats() {
    final result = <TagCategory, CategoryStats>{};
    for (final cat in TagCategory.values) {
      final all = state.where((p) => p.category == cat).toList();
      if (all.isEmpty) continue;
      result[cat] = CategoryStats(
        category: cat,
        total: all.length,
        completed: all.where((p) => p.isDone).length,
      );
    }
    return result;
  }

  int get completedCount => state.where((p) => p.isDone).length;

  double get completionPercent =>
      state.isEmpty ? 0.0 : completedCount / state.length;

  List<String> get completedTitles =>
      state.where((p) => p.isDone).map((p) => p.title).toList();
}

// ---------------------------------------------------------------------------
// Provider
// ---------------------------------------------------------------------------
final prioritiesProvider =
    StateNotifierProvider<PrioritiesNotifier, List<Priority>>(
  (ref) => PrioritiesNotifier(ref),
);
