import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/navigation/app_router.dart';
import '../../core/providers/ai_provider.dart';
import '../../core/providers/decisions_provider.dart';
import '../../core/providers/goals_provider.dart';
import '../../core/providers/priorities_provider.dart';
import '../../core/providers/streak_provider.dart';
import '../../core/providers/user_profile_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import 'package:iconsax/iconsax.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();

    // Warm up providers so they load in parallel during splash
    ref.read(userProfileProvider);
    ref.read(goalsProvider);
    ref.read(streakProvider);
    ref.read(decisionsProvider);
    ref.read(prioritiesProvider);
    ref.read(aiProvider);

    _navigate();
  }

  Future<void> _navigate() async {
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    final prefs = await SharedPreferences.getInstance();
    final onboardingComplete = prefs.getBool('onboarding_complete') ?? false;
    final hasGoals =
        (prefs.getString('onboarding_goals') ?? '').isNotEmpty;
    if (!mounted) return;
    context.go((onboardingComplete && hasGoals)
        ? AppRoutes.home
        : AppRoutes.onboarding);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: FadeTransition(
          opacity: _fade,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.amber,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Iconsax.flash_1,
                  color: Colors.black,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Chief',
                style: AppTextStyles.heading2.copyWith(
                  color: AppColors.amber,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
