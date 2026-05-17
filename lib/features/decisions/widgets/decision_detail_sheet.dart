import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax/iconsax.dart';
import 'package:sizer/sizer.dart';
import '../../../core/providers/decisions_provider.dart';
import '../../../core/services/ai_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/section_label.dart';

void showDecisionDetailSheet(BuildContext context, Decision decision) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _DecisionDetailSheet(decision: decision),
  );
}

class _DecisionDetailSheet extends ConsumerStatefulWidget {
  const _DecisionDetailSheet({required this.decision});
  final Decision decision;

  @override
  ConsumerState<_DecisionDetailSheet> createState() =>
      _DecisionDetailSheetState();
}

class _DecisionDetailSheetState extends ConsumerState<_DecisionDetailSheet> {
  late final TextEditingController _outcomeCtrl;
  bool _adviceLoading = false;
  bool _outcomeSaved = false;

  @override
  void initState() {
    super.initState();
    _outcomeCtrl =
        TextEditingController(text: widget.decision.outcome);
  }

  @override
  void dispose() {
    _outcomeCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveOutcome() async {
    final text = _outcomeCtrl.text.trim();
    if (text.isEmpty) return;
    await ref
        .read(decisionsProvider.notifier)
        .updateOutcome(widget.decision.id, text);
    if (!mounted) return;
    setState(() => _outcomeSaved = true);
    FocusScope.of(context).unfocus();
    Future.delayed(const Duration(seconds: 2),
        () => mounted ? setState(() => _outcomeSaved = false) : null);
  }

  Future<void> _regenerateAdvice() async {
    setState(() => _adviceLoading = true);
    final result = await AIService.instance
        .generateDecisionAdvice(widget.decision.title);
    if (!mounted) return;
    setState(() => _adviceLoading = false);
    if (result.isNotEmpty) {
      await ref
          .read(decisionsProvider.notifier)
          .updateAiAdvice(widget.decision.id, result);
    }
  }

  Future<void> _delete() async {
    Navigator.of(context).pop();
    await ref
        .read(decisionsProvider.notifier)
        .deleteDecision(widget.decision.id);
  }

  Widget _resultPill(DecisionResult result) {
    final current = ref
        .watch(decisionsProvider)
        .decisions
        .firstWhere((d) => d.id == widget.decision.id,
            orElse: () => widget.decision)
        .result;
    final selected = current == result;
    return GestureDetector(
      onTap: () => ref
          .read(decisionsProvider.notifier)
          .updateResult(widget.decision.id, result),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? result.dimColor : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? result.color : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(result.icon,
                size: 12, color: selected ? result.color : AppColors.textMuted),
            const SizedBox(width: 6),
            Text(
              result.label,
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? result.color : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = ref
        .watch(decisionsProvider)
        .decisions
        .firstWhere((d) => d.id == widget.decision.id,
            orElse: () => widget.decision);

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.92,
      minChildSize: 0.4,
      expand: false,
      builder: (ctx, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: EdgeInsets.fromLTRB(5.w, 16, 5.w, 32),
                children: [
                  // Header
                  Text(
                    current.title,
                    style: AppTextStyles.body.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        current.formattedDate,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text('·',
                          style: AppTextStyles.bodySmall
                              .copyWith(color: AppColors.textMuted)),
                      const SizedBox(width: 6),
                      Text(
                        current.category,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Update outcome
                  const SectionLabel(text: 'UPDATE OUTCOME'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _outcomeCtrl,
                    maxLines: 3,
                    minLines: 2,
                    style: AppTextStyles.body,
                    decoration: InputDecoration(
                      hintText: 'What happened? What did you learn?',
                      hintStyle: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.textMuted),
                      filled: true,
                      fillColor: AppColors.surfaceElevated,
                      contentPadding: const EdgeInsets.all(12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: AppColors.amber),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _saveOutcome,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                        border:
                            Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _outcomeSaved
                                ? Iconsax.tick_circle
                                : Iconsax.edit_2,
                            size: 13,
                            color: _outcomeSaved
                                ? AppColors.teal
                                : AppColors.amber,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _outcomeSaved ? 'Saved' : 'Save outcome',
                            style: AppTextStyles.bodySmall.copyWith(
                              fontSize: 12,
                              color: _outcomeSaved
                                  ? AppColors.teal
                                  : AppColors.amber,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Update result
                  const SectionLabel(text: 'UPDATE RESULT'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _resultPill(DecisionResult.good),
                      const SizedBox(width: 8),
                      _resultPill(DecisionResult.regret),
                      const SizedBox(width: 8),
                      _resultPill(DecisionResult.pending),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // AI Advice
                  const SectionLabel(text: 'AI ADVICE'),
                  const SizedBox(height: 8),
                  if (_adviceLoading)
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
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.amber,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    )
                  else if (current.aiAdvice != null &&
                      current.aiAdvice!.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        current.aiAdvice!,
                        style: AppTextStyles.bodySmall.copyWith(height: 1.6),
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: _regenerateAdvice,
                      child: Text(
                        'Regenerate advice ↻',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.amber,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ] else ...[
                    Text(
                      'No advice stored yet.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: _regenerateAdvice,
                      child: Text(
                        'Get advice from Chief ↗',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.amber,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),

                  // Delete
                  GestureDetector(
                    onTap: _delete,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.redDim,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.red),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Iconsax.trash,
                              color: AppColors.red, size: 14),
                          const SizedBox(width: 6),
                          Text(
                            'Delete decision',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.red,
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
            ),
          ],
        ),
      ),
    );
  }
}
