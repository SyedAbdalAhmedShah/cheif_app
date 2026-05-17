import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sizer/sizer.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/providers/ai_provider.dart';
import '../../../core/providers/decisions_provider.dart';
import '../../../core/services/ai_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/bottom_nav.dart';
import '../../../shared/widgets/section_label.dart';
import '../../../shared/widgets/shimmer_card.dart';
import '../../progress/widgets/ai_insight_box.dart';
import '../widgets/decision_card.dart';
import '../widgets/decision_detail_sheet.dart';
import '../widgets/log_decision_sheet.dart';

const _kInsightDateKey = 'decision_insight_date';
const _kInsightTextKey = 'decision_insight_text';
const _kInsightCountKey = 'decision_insight_count';

const _kFilters = [
  'All',
  'Good',
  'Regret',
  'Pending',
  'Revenue',
  'Health',
  'Delivery',
  'Learning',
  'Admin',
];

class DecisionsScreen extends ConsumerStatefulWidget {
  const DecisionsScreen({super.key});

  @override
  ConsumerState<DecisionsScreen> createState() => _DecisionsScreenState();
}

class _DecisionsScreenState extends ConsumerState<DecisionsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _statsFadeCtrl;
  late final Animation<double> _statsFade;

  String _insightText = '';
  bool _insightLoading = false;
  bool _isAdjusting = false;

  @override
  void initState() {
    super.initState();
    _statsFadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _statsFade = CurvedAnimation(parent: _statsFadeCtrl, curve: Curves.easeOut);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _statsFadeCtrl.forward();
      _maybeLoadInsight();
    });
  }

  @override
  void dispose() {
    _statsFadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _maybeLoadInsight() async {
    final state = ref.read(decisionsProvider);
    final total = state.decisions.length;
    if (total < 3) return;

    final prefs = await SharedPreferences.getInstance();
    final cachedDate = prefs.getString(_kInsightDateKey);
    final cachedText = prefs.getString(_kInsightTextKey) ?? '';
    final cachedCount = prefs.getInt(_kInsightCountKey) ?? 0;

    final today = DateTime.now();
    final todayStr = '${today.year}-${today.month}-${today.day}';
    final countDiff = (total - cachedCount).abs();

    if (cachedDate == todayStr && cachedText.isNotEmpty && countDiff < 3) {
      setState(() => _insightText = cachedText);
      return;
    }

    await _generateInsight(prefs, total, todayStr);
  }

  Future<void> _generateInsight(
    SharedPreferences prefs,
    int total,
    String todayStr,
  ) async {
    setState(() {
      _insightLoading = true;
      _insightText = '';
    });

    final data = ref.read(decisionsProvider.notifier).getInsightData();
    final result = await AIService.instance.generateDecisionInsight(data);

    if (!mounted) return;

    if (result.isNotEmpty) {
      await prefs.setString(_kInsightDateKey, todayStr);
      await prefs.setString(_kInsightTextKey, result);
      await prefs.setInt(_kInsightCountKey, total);
    }

    setState(() {
      _insightText = result;
      _insightLoading = false;
    });
  }

  Future<void> _adjustPlan() async {
    setState(() => _isAdjusting = true);
    try {
      await ref
          .read(aiProvider.notifier)
          .generatePriorities(forceRefresh: true);
    } finally {
      if (mounted) {
        setState(() => _isAdjusting = false);
        context.go(AppRoutes.home);
      }
    }
  }

  void _onFilterTap(String filter) {
    ref.read(decisionsProvider.notifier).setFilter(filter);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(decisionsProvider);
    final total = state.decisions.length;

    ref.listen<DecisionsState>(decisionsProvider, (prev, next) {
      final prevTotal = prev?.decisions.length ?? 0;
      final nextTotal = next.decisions.length;
      if (nextTotal >= 3 && (nextTotal - prevTotal).abs() >= 1) {
        _maybeLoadInsight();
      }
    });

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

                  // ── Header ───────────────────────────────────────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Decisions', style: AppTextStyles.heading2),
                            Text(
                              total == 0
                                  ? 'Track outcomes. Learn from every call.'
                                  : '$total decision${total == 1 ? '' : 's'} logged',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => showLogDecisionSheet(context, ref),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.amber,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Iconsax.add, color: Colors.black, size: 14),
                              SizedBox(width: 4),
                              Text(
                                'Log',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 2.h),

                  // ── Stats row ─────────────────────────────────────────────
                  if (total > 0)
                    FadeTransition(
                      opacity: _statsFade,
                      child: Row(
                        children: [
                          _StatPill(
                            icon: Iconsax.tick_circle,
                            label: '${state.goodCount} Good',
                            color: AppColors.teal,
                            dimColor: AppColors.tealDim,
                          ),
                          const SizedBox(width: 8),
                          _StatPill(
                            icon: Iconsax.close_circle,
                            label: '${state.regretCount} Regret',
                            color: AppColors.red,
                            dimColor: AppColors.redDim,
                          ),
                          const SizedBox(width: 8),
                          _StatPill(
                            icon: Iconsax.clock,
                            label: '${state.pendingCount} Pending',
                            color: AppColors.amber,
                            dimColor: AppColors.amberDim,
                          ),
                        ],
                      ),
                    ),
                  if (total > 0) SizedBox(height: 2.h),

                  // ── AI insight ────────────────────────────────────────────
                  if (total >= 3) ...[
                    if (_insightLoading && _insightText.isEmpty)
                      const ShimmerCard(height: 130, borderRadius: 16)
                    else if (_insightText.isNotEmpty)
                      AiInsightBox(
                        text: _insightText,
                        isAdjusting: _isAdjusting,
                        onActionTap: _adjustPlan,
                      ),
                    SizedBox(height: 2.h),
                  ] else if (total > 0 && total < 3) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Iconsax.star_1,
                            color: AppColors.amber,
                            size: 14,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Log ${3 - total} more decision${(3 - total) == 1 ? '' : 's'} for AI pattern insights.',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 2.h),
                  ],

                  // ── Filter pills ──────────────────────────────────────────
                  if (total > 0) ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _kFilters.map((f) {
                          final selected = state.filter == f;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () => _onFilterTap(f),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.amber
                                      : AppColors.surfaceElevated,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.amber
                                        : AppColors.border,
                                  ),
                                ),
                                child: Text(
                                  f,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: selected
                                        ? Colors.black
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // ── Decision list ─────────────────────────────────────────
                  if (total == 0)
                    _EmptyState(onLog: () => showLogDecisionSheet(context, ref))
                  else ...[
                    const SectionLabel(text: 'RECENT DECISIONS'),
                    const SizedBox(height: 8),
                    if (state.filtered.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            'No decisions match this filter.',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      )
                    else
                      ...state.filtered.map((decision) {
                        return Dismissible(
                          key: ValueKey(decision.id),
                          background: _SwipeBackground(
                            color: AppColors.tealDim,
                            icon: Iconsax.edit_2,
                            iconColor: AppColors.teal,
                            alignment: Alignment.centerLeft,
                          ),
                          secondaryBackground: _SwipeBackground(
                            color: AppColors.redDim,
                            icon: Iconsax.trash,
                            iconColor: AppColors.red,
                            alignment: Alignment.centerRight,
                          ),
                          confirmDismiss: (direction) async {
                            if (direction == DismissDirection.startToEnd) {
                              showDecisionDetailSheet(context, decision);
                              return false;
                            }
                            return true;
                          },
                          onDismissed: (direction) {
                            if (direction == DismissDirection.endToStart) {
                              final deleted = decision;
                              ref
                                  .read(decisionsProvider.notifier)
                                  .deleteDecision(decision.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: const Text('Decision deleted'),
                                  action: SnackBarAction(
                                    label: 'Undo',
                                    onPressed: () => ref
                                        .read(decisionsProvider.notifier)
                                        .restoreDecision(deleted),
                                  ),
                                ),
                              );
                            }
                          },
                          child: DecisionCard(
                            decision: decision,
                            onTap: () =>
                                showDecisionDetailSheet(context, decision),
                          ),
                        );
                      }),
                  ],

                  SizedBox(height: 3.h),
                ],
              ),
            ),
          ),
          BottomNav(
            currentIndex: 2,
            onTap: (i) {
              switch (i) {
                case 0:
                  context.go(AppRoutes.home);
                  break;
                case 1:
                  context.go(AppRoutes.progress);
                  break;
                case 2:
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
// Stat pill
// ---------------------------------------------------------------------------
class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.dimColor,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color dimColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: dimColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Swipe background
// ---------------------------------------------------------------------------
class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.color,
    required this.icon,
    required this.iconColor,
    required this.alignment,
  });

  final Color color;
  final IconData icon;
  final Color iconColor;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Icon(icon, color: iconColor, size: 18),
    );
  }
}

// ---------------------------------------------------------------------------
// Empty state
// ---------------------------------------------------------------------------
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onLog});
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(
              Iconsax.document_text,
              color: AppColors.textMuted,
              size: 40,
            ),
            const SizedBox(height: 16),
            Text(
              'No decisions logged yet.',
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start logging decisions to track outcomes\nand spot patterns with AI.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textMuted,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: onLog,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.amber,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Log your first decision',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
