import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:sizer/sizer.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/providers/ai_provider.dart';
import '../../../core/providers/priorities_provider.dart';
import '../../../core/models/streak_model.dart';
import '../../../core/providers/streak_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/bottom_nav.dart';
import '../../../shared/widgets/section_label.dart';
import '../../../shared/widgets/shimmer_card.dart';
import '../widgets/ai_insight_box.dart';
import '../widgets/category_bar.dart';
import '../widgets/streak_calendar.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  bool _showAllTime = false;
  bool _isAdjusting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final aiState = ref.read(aiProvider);
      if (aiState.insight.isEmpty) {
        ref.read(aiProvider.notifier).generateInsight();
      }
    });
  }

  String _weekLabel() {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    if (monday.month == sunday.month) {
      return 'Week of ${monday.day} – ${sunday.day} ${months[monday.month - 1]}';
    }
    return 'Week of ${monday.day} ${months[monday.month - 1]} – '
        '${sunday.day} ${months[sunday.month - 1]}';
  }

  String _monthName(int m) {
    const names = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                   'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return names[m - 1];
  }

  Future<void> _adjustPlan() async {
    setState(() => _isAdjusting = true);
    try {
      await ref.read(aiProvider.notifier).generatePriorities(forceRefresh: true);
    } finally {
      if (mounted) {
        setState(() => _isAdjusting = false);
        context.go(AppRoutes.home);
      }
    }
  }

  Map<TagCategory, CategoryStats> _getAllTimeCategoryStats(StreakData streak) {
    if (streak.allTimeCategoryDone.isEmpty) return {};
    final maxDone = streak.allTimeCategoryDone.values.reduce(math.max);
    if (maxDone == 0) return {};

    final result = <TagCategory, CategoryStats>{};
    for (final cat in TagCategory.values) {
      final done = streak.allTimeCategoryDone[cat.label] ?? 0;
      if (done > 0) {
        result[cat] = CategoryStats(category: cat, total: maxDone, completed: done);
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final aiState = ref.watch(aiProvider);
    final streak = ref.watch(streakProvider);
    final streakNotifier = ref.read(streakProvider.notifier);
    final prioritiesNotifier = ref.read(prioritiesProvider.notifier);

    final calendarDays = streakNotifier.getCurrentMonthDays();
    final thisWeekStats = prioritiesNotifier.getCategoryStats();
    final allTimeStats = _getAllTimeCategoryStats(streak);
    final categoryStats = _showAllTime ? allTimeStats : thisWeekStats;

    final now = DateTime.now();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(5.w, 44, 5.w, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 1.h),
                  Text('Progress', style: AppTextStyles.heading2),
                  Text(
                    _weekLabel(),
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted),
                  ),
                  SizedBox(height: 2.h),

                  // ── AI Insight ──────────────────────────────────────────
                  if (aiState.isLoading && aiState.insight.isEmpty)
                    const ShimmerCard(height: 130, borderRadius: 16)
                  else if (aiState.insight.isNotEmpty)
                    AiInsightBox(
                      text: aiState.insight,
                      isAdjusting: _isAdjusting,
                      onActionTap: _adjustPlan,
                    ),
                  SizedBox(height: 2.h),

                  // ── Stat cards ──────────────────────────────────────────
                  Row(
                    children: [
                      _AnimatedStatCard(
                        label: 'Tasks done',
                        value: streak.totalDone,
                        icon: Iconsax.tick_circle,
                        color: AppColors.teal,
                      ),
                      const SizedBox(width: 10),
                      _AnimatedStatCard(
                        label: 'Best streak',
                        value: streak.bestStreak,
                        suffix: ' days',
                        icon: Iconsax.flash_1,
                        color: AppColors.amber,
                      ),
                    ],
                  ),
                  SizedBox(height: 2.h),

                  // ── Streak calendar ─────────────────────────────────────
                  SectionLabel(text: 'Streak calendar — ${_monthName(now.month)}'),
                  StreakCalendar(days: calendarDays),
                  SizedBox(height: 2.h),

                  // ── By category header with toggle ──────────────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        'BY CATEGORY',
                        style: AppTextStyles.label,
                      ),
                      const Spacer(),
                      _PillToggle(
                        label: 'This week',
                        selected: !_showAllTime,
                        onTap: () => setState(() => _showAllTime = false),
                      ),
                      const SizedBox(width: 6),
                      _PillToggle(
                        label: 'All time',
                        selected: _showAllTime,
                        onTap: () => setState(() => _showAllTime = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // ── Category bars or empty state ────────────────────────
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: categoryStats.isEmpty
                        ? SizedBox(
                            key: ValueKey('empty_$_showAllTime'),
                            width: double.infinity,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Text(
                                _showAllTime
                                    ? 'Complete some priorities to see\nall-time category breakdown.'
                                    : 'Complete some priorities to see\ncategory breakdown.',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textMuted,
                                  height: 1.6,
                                ),
                              ),
                            ),
                          )
                        : Column(
                            key: ValueKey('bars_$_showAllTime'),
                            children: categoryStats.entries.map((e) {
                              return TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: e.value.percent),
                                duration: const Duration(milliseconds: 800),
                                curve: Curves.easeOut,
                                builder: (context, value, _) => CategoryBar(
                                  label: e.value.name,
                                  tagIcon: e.value.icon,
                                  tagColor: e.value.color,
                                  tagDim: e.value.dimColor,
                                  percent: value,
                                  barColor: e.value.color,
                                ),
                              );
                            }).toList(),
                          ),
                  ),
                  SizedBox(height: 3.h),
                ],
              ),
            ),
          ),
          BottomNav(
            currentIndex: 1,
            onTap: (i) {
              switch (i) {
                case 0: context.go(AppRoutes.home); break;
                case 1: break;
                case 2: context.go(AppRoutes.decisions); break;
                case 3: context.go(AppRoutes.settings); break;
              }
            },
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Animated count-up stat card
// ---------------------------------------------------------------------------
class _AnimatedStatCard extends StatefulWidget {
  const _AnimatedStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.suffix = '',
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final String suffix;

  @override
  State<_AnimatedStatCard> createState() => _AnimatedStatCardState();
}

class _AnimatedStatCardState extends State<_AnimatedStatCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<int> _animation;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _animation = IntTween(begin: 0, end: widget.value).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
    );
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(widget.icon, color: widget.color, size: 18),
            const SizedBox(height: 8),
            AnimatedBuilder(
              animation: _animation,
              builder: (context, _) => Text(
                '${_animation.value}${widget.suffix}',
                style: AppTextStyles.heading3.copyWith(fontSize: 22),
              ),
            ),
            Text(
              widget.label,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pill toggle
// ---------------------------------------------------------------------------
class _PillToggle extends StatelessWidget {
  const _PillToggle({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.amber : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.amber : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.black : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
