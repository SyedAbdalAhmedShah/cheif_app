import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sizer/sizer.dart';
import '../../../core/providers/decisions_provider.dart';
import '../../../core/services/ai_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/ghost_button.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/section_label.dart';
import '../../progress/widgets/ai_insight_box.dart';

const _kCategories = ['Revenue', 'Health', 'Delivery', 'Learning', 'Admin'];

void showLogDecisionSheet(BuildContext context, WidgetRef ref) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (sheetCtx, scrollCtrl) => _LogSheetContent(
        scrollController: scrollCtrl,
        onSaved: (title, category, aiAdvice) {
          ref.read(decisionsProvider.notifier).addDecision(
            title,
            category,
            aiAdvice: aiAdvice,
          );
          Navigator.of(ctx).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Decision logged. Chief will help you track the outcome.'),
              duration: Duration(seconds: 3),
            ),
          );
        },
        onCancel: () => Navigator.of(ctx).pop(),
      ),
    ),
  );
}

class _LogSheetContent extends ConsumerStatefulWidget {
  const _LogSheetContent({
    required this.scrollController,
    required this.onSaved,
    required this.onCancel,
  });

  final ScrollController scrollController;
  final void Function(String title, String category, String? aiAdvice) onSaved;
  final VoidCallback onCancel;

  @override
  ConsumerState<_LogSheetContent> createState() => _LogSheetContentState();
}

class _LogSheetContentState extends ConsumerState<_LogSheetContent> {
  final _titleCtrl = TextEditingController();
  final _outcomeCtrl = TextEditingController();
  String _selectedCategory = 'Revenue';
  String? _aiAdvice;
  bool _adviceLoading = false;
  Timer? _debounce;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _outcomeCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onTitleChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 10) {
      setState(() {
        _aiAdvice = null;
        _adviceLoading = false;
      });
      return;
    }
    setState(() {
      _adviceLoading = true;
      _aiAdvice = null;
    });
    _debounce = Timer(const Duration(milliseconds: 800), () async {
      if (!mounted) return;
      final result = await AIService.instance.generateDecisionAdvice(value.trim());
      if (!mounted) return;
      setState(() {
        _aiAdvice = result;
        _adviceLoading = false;
      });
    });
  }

  InputDecoration _fieldDecoration(String hint) => InputDecoration(
        hintText: hint,
        hintStyle:
            AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted),
        filled: true,
        fillColor: AppColors.surfaceElevated,
        contentPadding: const EdgeInsets.all(12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.amber),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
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
          Padding(
            padding: EdgeInsets.fromLTRB(5.w, 16, 5.w, 0),
            child: Row(
              children: [
                Text('Log a decision', style: AppTextStyles.heading3),
                const Spacer(),
                GestureDetector(
                  onTap: widget.onCancel,
                  child: const Icon(Icons.close,
                      color: AppColors.textMuted, size: 20),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              controller: widget.scrollController,
              padding: EdgeInsets.fromLTRB(5.w, 16, 5.w, 32),
              children: [
                const SectionLabel(text: 'WHAT ARE YOU DECIDING?'),
                const SizedBox(height: 8),
                TextField(
                  controller: _titleCtrl,
                  autofocus: true,
                  maxLines: 3,
                  minLines: 2,
                  style: AppTextStyles.body,
                  decoration: _fieldDecoration(
                      'e.g. Should I hire a second developer?'),
                  onChanged: _onTitleChanged,
                ),
                if (_adviceLoading) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.5,
                          valueColor:
                              AlwaysStoppedAnimation(AppColors.amber),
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
                  ),
                ] else if (_aiAdvice != null && _aiAdvice!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  AiInsightBox(text: _aiAdvice!, onActionTap: () {}),
                ],
                const SizedBox(height: 20),
                const SectionLabel(text: 'CATEGORY'),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _kCategories.map((cat) {
                      final selected = cat == _selectedCategory;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _selectedCategory = cat),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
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
                              cat,
                              style: AppTextStyles.bodySmall.copyWith(
                                fontSize: 12,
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
                const SizedBox(height: 20),
                const SectionLabel(text: 'EARLY OUTCOME (OPTIONAL)'),
                const SizedBox(height: 8),
                TextField(
                  controller: _outcomeCtrl,
                  style: AppTextStyles.body,
                  decoration:
                      _fieldDecoration('Any early notes or context…'),
                ),
                const SizedBox(height: 28),
                AnimatedBuilder(
                  animation: _titleCtrl,
                  builder: (context, _) {
                    final canSave = _titleCtrl.text.trim().isNotEmpty;
                    return Opacity(
                      opacity: canSave ? 1.0 : 0.4,
                      child: PrimaryButton(
                        label: 'Save decision',
                        onTap: canSave
                            ? () => widget.onSaved(
                                  _titleCtrl.text.trim(),
                                  _selectedCategory,
                                  _aiAdvice,
                                )
                            : () {},
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                GhostButton(label: 'Cancel', onTap: widget.onCancel),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
