import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/goals_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

Color _progressColor(double percent) {
  if (percent <= 0.30) return AppColors.red;
  if (percent <= 0.60) return AppColors.amber;
  return AppColors.teal;
}

class GoalProgressList extends ConsumerWidget {
  const GoalProgressList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals = ref.watch(goalsProvider);
    final validGoals = goals.goals
        .asMap()
        .entries
        .where((e) => e.value.trim().isNotEmpty)
        .toList();

    if (validGoals.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          'No goals set yet. Head to Settings → Edit my goals.',
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted),
        ),
      );
    }

    return Column(
      children: validGoals.map((e) {
        final index = e.key;
        final title = e.value;
        final percent = goals.progressFor(index);
        return GoalProgressCard(
          title: title,
          percent: percent,
          goalIndex: index,
        );
      }).toList(),
    );
  }
}

class GoalProgressCard extends ConsumerWidget {
  const GoalProgressCard({
    super.key,
    required this.title,
    required this.percent,
    required this.goalIndex,
  });

  final String title;
  final double percent;
  final int goalIndex;

  void _showProgressSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _ProgressSliderSheet(
        title: title,
        initialValue: percent,
        onSave: (v) {
          ref.read(goalsProvider.notifier).updateGoalProgress(goalIndex, v);
          Navigator.of(ctx).pop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = _progressColor(percent);

    return GestureDetector(
      onLongPress: () => _showProgressSheet(context, ref),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${(percent * 100).round()}%',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: percent,
                minHeight: 4,
                backgroundColor: AppColors.border,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Long press to update progress',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textHint,
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressSliderSheet extends StatefulWidget {
  const _ProgressSliderSheet({
    required this.title,
    required this.initialValue,
    required this.onSave,
  });

  final String title;
  final double initialValue;
  final void Function(double) onSave;

  @override
  State<_ProgressSliderSheet> createState() => _ProgressSliderSheetState();
}

class _ProgressSliderSheetState extends State<_ProgressSliderSheet> {
  late double _value;

  @override
  void initState() {
    super.initState();
    _value = widget.initialValue;
  }

  @override
  Widget build(BuildContext context) {
    final color = _progressColor(_value);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('Update progress', style: AppTextStyles.heading3.copyWith(fontSize: 18)),
          const SizedBox(height: 4),
          Text(
            widget.title,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
            maxLines: 2,
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${(_value * 100).round()}%',
                style: AppTextStyles.heading1.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: color,
              inactiveTrackColor: AppColors.border,
              thumbColor: color,
              overlayColor: color.withValues(alpha: 0.15),
              trackHeight: 4,
            ),
            child: Slider(
              value: _value,
              min: 0,
              max: 1,
              divisions: 20,
              onChanged: (v) => setState(() => _value = v),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: Material(
              color: AppColors.amber,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => widget.onSave(_value),
                child: const Center(
                  child: Text(
                    'Save progress',
                    style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
