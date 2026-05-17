import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:sizer/sizer.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/providers/ai_provider.dart';
import '../../../core/providers/priorities_provider.dart';
import '../../../core/providers/streak_provider.dart';
import '../../../core/providers/user_profile_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/bottom_nav.dart';
import '../../../shared/widgets/section_label.dart';
import '../../../shared/widgets/shimmer_card.dart';
import '../widgets/focus_timer_widget.dart';
import '../widgets/goal_progress_card.dart';
import '../widgets/priority_card.dart';
import '../widgets/progress_ring.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _ringController;
  late final Animation<double> _ringAnimation;
  final List<AnimationController> _cardControllers = [];

  static const _tagIcons = {
    TagCategory.revenue: Iconsax.dollar_circle,
    TagCategory.health: Iconsax.heart,
    TagCategory.delivery: Iconsax.send_1,
    TagCategory.learning: Iconsax.book_1,
    TagCategory.admin: Iconsax.clipboard_text,
  };

  @override
  void initState() {
    super.initState();

    // Ring animation
    _ringController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _ringAnimation = CurvedAnimation(parent: _ringController, curve: Curves.easeOut);
    _ringController.forward();

    // Trigger AI generation after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeGenerate();
    });
  }

  void _maybeGenerate() {
    final ai = ref.read(aiProvider.notifier);
    if (ai.shouldRegenerate()) {
      ref.read(aiProvider.notifier).generatePriorities();
    }
  }

  void _startStaggeredCardAnimation(int count) {
    for (final ctrl in _cardControllers) {
      ctrl.dispose();
    }
    _cardControllers.clear();

    for (int i = 0; i < count; i++) {
      final ctrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 300),
      );
      _cardControllers.add(ctrl);
      Future.delayed(Duration(milliseconds: i * 100), () {
        if (mounted) ctrl.forward();
      });
    }
    setState(() {});
  }

  @override
  void dispose() {
    _ringController.dispose();
    for (final ctrl in _cardControllers) {
      ctrl.dispose();
    }
    super.dispose();
  }

  String _formatTimestamp(DateTime? dt) {
    if (dt == null) return 'Updated —';
    final h = dt.hour;
    final m = dt.minute.toString().padLeft(2, '0');
    final period = h >= 12 ? 'pm' : 'am';
    final displayH = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return 'Updated $displayH:$m$period';
  }

  @override
  Widget build(BuildContext context) {
    final priorities = ref.watch(prioritiesProvider);
    final prioritiesNotifier = ref.read(prioritiesProvider.notifier);
    final aiState = ref.watch(aiProvider);
    final streak = ref.watch(streakProvider);
    final profile = ref.watch(userProfileProvider);

    ref.listen<AIGenerationState>(aiProvider, (prev, next) {
      if ((prev?.isLoading ?? false) && !next.isLoading) {
        _startStaggeredCardAnimation(priorities.length);
      }
      if (next.error != null && (prev?.error != next.error)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.error!)),
        );
        ref.read(aiProvider.notifier).clearError();
      }
      if (next.planJustUpdated && !(prev?.planJustUpdated ?? false)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Plan updated based on your progress'),
            duration: Duration(seconds: 3),
          ),
        );
        ref.read(aiProvider.notifier).clearPlanJustUpdated();
      }
    });

    final done = prioritiesNotifier.completedCount;
    final pct = prioritiesNotifier.completionPercent;
    final now = DateTime.now();
    final dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final dateStr = '${dayNames[now.weekday - 1]}, ${now.day} ${monthNames[now.month - 1]}';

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

                  // ── Header ──────────────────────────────────────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Good morning, ${profile.firstName} 👋', style: AppTextStyles.bodySmall),
                            const SizedBox(height: 2),
                            Text(dateStr,
                                style: AppTextStyles.bodySmall
                                    .copyWith(color: AppColors.textMuted, fontSize: 11)),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  '$done of ${priorities.length} done',
                                  style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                                ),
                                if (streak.currentStreak > 0) ...[
                                  const SizedBox(width: 8),
                                  const Text('🔥', style: TextStyle(fontSize: 13)),
                                  const SizedBox(width: 2),
                                  Text(
                                    '${streak.currentStreak}',
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.amber,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      ProgressRing(percent: pct, size: 56, animation: _ringAnimation),
                    ],
                  ),
                  SizedBox(height: 2.h),

                  // ── AI Badge row ─────────────────────────────────────────
                  _AiBadgeRow(
                    timestamp: _formatTimestamp(aiState.lastGeneratedAt),
                    isLoading: aiState.isLoading,
                    onRefresh: () => ref.read(aiProvider.notifier).generatePriorities(forceRefresh: true),
                  ),
                  SizedBox(height: 2.h),

                  // ── Priority list (shimmer or real) ──────────────────────
                  if (aiState.isLoading) ...[
                    Row(
                      children: [
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            valueColor: AlwaysStoppedAnimation(AppColors.amber),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Chief is thinking…',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.amber, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(5, (_) => const ShimmerCard(height: 64, borderRadius: 16)),
                  ] else ...[
                    ...priorities.asMap().entries.map((entry) {
                      final i = entry.key;
                      final p = entry.value;
                      final card = PriorityCard(
                        title: p.title,
                        tag: p.category.label,
                        tagColor: p.category.color,
                        tagDim: p.category.dimColor,
                        tagIcon: _tagIcons[p.category] ?? Iconsax.tag,
                        minutes: p.minutes,
                        isDone: p.isDone,
                        onToggle: () => prioritiesNotifier.togglePriority(p.id),
                      );
                      if (i < _cardControllers.length) {
                        return FadeTransition(
                          opacity: _cardControllers[i],
                          child: card,
                        );
                      }
                      return card;
                    }),
                  ],

                  SizedBox(height: 2.h),
                  const SectionLabel(text: 'Goal progress'),
                  const GoalProgressList(),
                  SizedBox(height: 2.h),
                  const SectionLabel(text: 'Focus session'),
                  const FocusTimerWidget(),
                  SizedBox(height: 3.h),
                ],
              ),
            ),
          ),

          BottomNav(
            currentIndex: 0,
            onTap: (i) {
              switch (i) {
                case 0:
                  break;
                case 1:
                  context.go(AppRoutes.progress);
                  break;
                case 2:
                  context.go(AppRoutes.decisions);
                  break;
                case 3:
                  context.go(AppRoutes.settings);
                  break;
              }
            },
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// AI Badge with refresh button
// ---------------------------------------------------------------------------
class _AiBadgeRow extends StatelessWidget {
  const _AiBadgeRow({
    required this.timestamp,
    required this.isLoading,
    required this.onRefresh,
  });

  final String timestamp;
  final bool isLoading;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Iconsax.star_1, color: AppColors.amber, size: 14),
          const SizedBox(width: 6),
          Text(
            'AI-generated priorities',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.amber, fontSize: 11),
          ),
          const Spacer(),
          Text(
            timestamp,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted, fontSize: 10),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: isLoading ? null : onRefresh,
            child: Icon(
              Iconsax.refresh,
              color: isLoading ? AppColors.textMuted : AppColors.amber,
              size: 14,
            ),
          ),
        ],
      ),
    );
  }
}
