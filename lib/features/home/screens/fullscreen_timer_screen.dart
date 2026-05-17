import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/providers/timer_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/ghost_button.dart';
import '../../../shared/widgets/primary_button.dart';

class FullscreenTimerScreen extends ConsumerStatefulWidget {
  const FullscreenTimerScreen({super.key});

  @override
  ConsumerState<FullscreenTimerScreen> createState() =>
      _FullscreenTimerScreenState();
}

class _FullscreenTimerScreenState extends ConsumerState<FullscreenTimerScreen>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  bool _didTriggerHaptic = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _pulseAnimation = Tween<double>(begin: 0.15, end: 0.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );

    final timer = ref.read(timerProvider);
    if (timer.isRunning) _pulseController.repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timer = ref.watch(timerProvider);
    final notifier = ref.read(timerProvider.notifier);

    ref.listen<TimerState>(timerProvider, (prev, next) {
      if (next.isRunning) {
        if (!_pulseController.isAnimating) _pulseController.repeat();
      } else {
        _pulseController.stop();
        _pulseController.reset();
      }
      if (next.isComplete && !_didTriggerHaptic) {
        _didTriggerHaptic = true;
        HapticFeedback.heavyImpact();
      }
      if (!next.isComplete) _didTriggerHaptic = false;
    });

    final ringColor = timer.isComplete ? AppColors.teal : AppColors.amber;

    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar ───────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  Text(
                    timer.sessionType.label,
                    style: AppTextStyles.label.copyWith(color: AppColors.textMuted),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Icon(
                        Iconsax.close_circle,
                        color: AppColors.textSecondary,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Ring ──────────────────────────────────────────────────
            Expanded(
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (timer.isRunning)
                      AnimatedBuilder(
                        animation: _pulseAnimation,
                        builder: (context, _) {
                          return Container(
                            width: 300,
                            height: 300,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.amber
                                    .withValues(alpha: _pulseAnimation.value),
                                width: 8,
                              ),
                            ),
                          );
                        },
                      ),
                    SizedBox(
                      width: 260,
                      height: 260,
                      child: CustomPaint(
                        painter: _FsTimerPainter(
                          progress: timer.isComplete ? 1.0 : timer.progress,
                          color: ringColor,
                        ),
                        child: Center(
                          child: timer.isComplete
                              ? Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Iconsax.tick_circle,
                                      color: AppColors.teal,
                                      size: 48,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Session complete',
                                      style: AppTextStyles.body
                                          .copyWith(color: AppColors.teal),
                                    ),
                                  ],
                                )
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      timer.formattedTime,
                                      style: AppTextStyles.heading1.copyWith(
                                        fontSize: 52,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -2,
                                      ),
                                    ),
                                    Text(
                                      'remaining',
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.textMuted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Sessions count ────────────────────────────────────────
            Text(
              '${timer.focusSessionsToday} sessions today',
              style: AppTextStyles.bodySmall
                  .copyWith(color: AppColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 24),

            // ── Controls ──────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  PrimaryButton(
                    label: timer.isRunning
                        ? 'Pause'
                        : (timer.isComplete ? 'Start new' : 'Start focus'),
                    onTap: timer.isRunning
                        ? notifier.pause
                        : (timer.isComplete ? notifier.reset : notifier.start),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: GhostButton(label: 'Reset', onTap: notifier.reset),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GhostButton(
                          label: 'Done',
                          onTap: () => Navigator.of(context).pop(),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _FsTimerPainter extends CustomPainter {
  const _FsTimerPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const sw = 8.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - sw) / 2;

    final bg = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw;

    final fg = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bg);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      fg,
    );
  }

  @override
  bool shouldRepaint(_FsTimerPainter old) =>
      old.progress != progress || old.color != color;
}
