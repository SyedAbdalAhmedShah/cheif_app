import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:sizer/sizer.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/ghost_button.dart';
import '../../../shared/widgets/primary_button.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 4.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 4.h),
              // App logo
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.amber,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Iconsax.flash_1, color: Colors.black, size: 28),
              ),
              SizedBox(height: 3.h),
              // Micro label
              Text(
                'WELCOME TO',
                style: AppTextStyles.label.copyWith(color: AppColors.amber, letterSpacing: 1.5),
              ),
              SizedBox(height: 1.h),
              // Large heading
              Text(
                'Chief.\nYour AI\nplanner.',
                style: AppTextStyles.heading1,
              ),
              SizedBox(height: 2.h),
              // Subtext
              Text(
                'Plan smarter, execute faster, and track what actually matters to you.',
                style: AppTextStyles.body.copyWith(color: AppColors.textSecondary, fontSize: 13),
              ),
              const Spacer(),
              // Dot indicator
              _DotIndicator(activeIndex: 0),
              SizedBox(height: 3.h),
              PrimaryButton(
                label: 'Get started',
                onTap: () => context.push(AppRoutes.goals),
              ),
              SizedBox(height: 1.5.h),
              GhostButton(
                label: 'I already have an account',
                onTap: () => context.go(AppRoutes.home),
              ),
              SizedBox(height: 2.h),
            ],
          ),
        ),
      ),
    );
  }
}

class _DotIndicator extends StatelessWidget {
  const _DotIndicator({required this.activeIndex});
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return Row(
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
