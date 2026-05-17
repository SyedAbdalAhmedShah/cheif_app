import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sizer/sizer.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/primary_button.dart';

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  final _goal1 = TextEditingController();
  final _goal2 = TextEditingController();
  final _goal3 = TextEditingController();

  @override
  void dispose() {
    _goal1.dispose();
    _goal2.dispose();
    _goal3.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final goals = [_goal1.text.trim(), _goal2.text.trim(), _goal3.text.trim()];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('onboarding_goals', jsonEncode(goals));
    if (mounted) context.push(AppRoutes.focusTime);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: const Icon(Iconsax.arrow_left, color: AppColors.textPrimary, size: 22),
                  ),
                  const Spacer(),
                  _DotIndicator(activeIndex: 1),
                ],
              ),
              SizedBox(height: 3.h),
              Text(
                'STEP 1 OF 2',
                style: AppTextStyles.label.copyWith(color: AppColors.amber, letterSpacing: 1.5),
              ),
              SizedBox(height: 1.h),
              Text('What are your\nmain goals?', style: AppTextStyles.heading1),
              SizedBox(height: 3.h),
              _LabeledField(label: 'GOAL 1 — REVENUE', controller: _goal1, hint: 'e.g. Reach \$10k MRR'),
              SizedBox(height: 2.h),
              _LabeledField(label: 'GOAL 2 — HEALTH', controller: _goal2, hint: 'e.g. Work out 4x per week'),
              SizedBox(height: 2.h),
              _LabeledField(label: 'GOAL 3 — OPTIONAL', controller: _goal3, hint: 'e.g. Read 2 books/month'),
              SizedBox(height: 2.h),
              // Hint box
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.amberDim,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.amber.withValues(alpha: 0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Iconsax.star_1, color: AppColors.amber, size: 16),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'The more specific your goals, the smarter your daily plan.',
                        style: AppTextStyles.bodySmall.copyWith(color: AppColors.amber),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 3.h),
              PrimaryButton(label: 'Continue', onTap: _save),
              SizedBox(height: 2.h),
            ],
          ),
        ),
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({required this.label, required this.controller, required this.hint});
  final String label;
  final TextEditingController controller;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.label),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          style: AppTextStyles.body,
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }
}

class _DotIndicator extends StatelessWidget {
  const _DotIndicator({required this.activeIndex});
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        final isActive = i == activeIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.only(right: 6),
          width: isActive ? 14 : 5,
          height: 5,
          decoration: BoxDecoration(
            color: isActive ? AppColors.amber : AppColors.border,
            borderRadius: BorderRadius.circular(10),
          ),
        );
      }),
    );
  }
}
