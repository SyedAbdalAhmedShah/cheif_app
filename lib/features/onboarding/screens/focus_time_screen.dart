import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sizer/sizer.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/primary_button.dart';

class _FocusOption {
  const _FocusOption({required this.label, required this.subtitle, required this.icon, required this.value});
  final String label;
  final String subtitle;
  final IconData icon;
  final String value;
}

const _options = [
  _FocusOption(label: 'Early morning', subtitle: '5am – 9am', icon: Iconsax.sun_1, value: 'early_morning'),
  _FocusOption(label: 'Mid morning', subtitle: '9am – 12pm', icon: Iconsax.coffee, value: 'mid_morning'),
  _FocusOption(label: 'Evening', subtitle: '6pm – 10pm', icon: Iconsax.moon, value: 'evening'),
  _FocusOption(label: 'Flexible', subtitle: 'Varies', icon: Iconsax.clock, value: 'flexible'),
];

class FocusTimeScreen extends StatefulWidget {
  const FocusTimeScreen({super.key});

  @override
  State<FocusTimeScreen> createState() => _FocusTimeScreenState();
}

class _FocusTimeScreenState extends State<FocusTimeScreen> {
  String _selected = '';

  Future<void> _save() async {
    if (_selected.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('focus_duration_minutes', _selected);
    await prefs.setBool('onboarding_complete', true);

    // Request notification permission and schedule morning briefing
    final granted = await NotificationService.instance.requestPermission();
    if (granted) {
      await NotificationService.instance.scheduleMorningBriefing(7, 0);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You can enable morning briefing in Settings.'),
          duration: Duration(seconds: 3),
        ),
      );
    }

    if (mounted) context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: const Icon(Iconsax.arrow_left, color: AppColors.textPrimary, size: 22),
                  ),
                  const Spacer(),
                  _DotIndicator(activeIndex: 2),
                ],
              ),
              SizedBox(height: 3.h),
              Text(
                'STEP 2 OF 2',
                style: AppTextStyles.label.copyWith(color: AppColors.amber, letterSpacing: 1.5),
              ),
              SizedBox(height: 1.h),
              Text('When do you\ndo deep work?', style: AppTextStyles.heading1),
              SizedBox(height: 3.h),
              // 2x2 grid
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.3,
                  physics: const NeverScrollableScrollPhysics(),
                  children: _options.map((opt) {
                    final selected = _selected == opt.value;
                    return GestureDetector(
                      onTap: () => setState(() => _selected = opt.value),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: selected ? AppColors.amber : AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected ? AppColors.amber : AppColors.border,
                          ),
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(opt.icon, color: selected ? Colors.black : AppColors.amber, size: 24),
                            const SizedBox(height: 10),
                            Text(
                              opt.label,
                              style: AppTextStyles.body.copyWith(
                                fontWeight: FontWeight.w600,
                                color: selected ? Colors.black : AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              opt.subtitle,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: selected ? Colors.black54 : AppColors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              SizedBox(height: 2.h),
              PrimaryButton(
                label: 'Generate my plan',
                onTap: _selected.isNotEmpty ? _save : () {},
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
