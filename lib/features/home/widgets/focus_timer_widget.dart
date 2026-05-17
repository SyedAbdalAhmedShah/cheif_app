import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/providers/timer_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/primary_button.dart';
import '../screens/fullscreen_timer_screen.dart';

class FocusTimerWidget extends ConsumerStatefulWidget {
  const FocusTimerWidget({super.key});

  @override
  ConsumerState<FocusTimerWidget> createState() => _FocusTimerWidgetState();
}

class _FocusTimerWidgetState extends ConsumerState<FocusTimerWidget>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _pulseAnimation = Tween<double>(begin: 0.15, end: 0.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _syncPulse(bool isRunning) {
    if (isRunning) {
      if (!_pulseController.isAnimating) _pulseController.repeat();
    } else {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  String _ambientLabel(TimerState timer) {
    if (timer.isComplete) return 'Session complete. Rest up.';
    if (timer.isRunning) return 'Deep work in progress…';
    return 'Ready to focus?';
  }

  @override
  Widget build(BuildContext context) {
    final timer = ref.watch(timerProvider);
    final notifier = ref.read(timerProvider.notifier);

    ref.listen<TimerState>(timerProvider, (prev, next) {
      _syncPulse(next.isRunning);
    });

    final ringColor = timer.isComplete ? AppColors.teal : AppColors.amber;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // ── Session type selector ──────────────────────────────────────
          Row(
            children: SessionType.values.map((type) {
              final selected = timer.sessionType == type;
              return Expanded(
                child: GestureDetector(
                  onTap: () => notifier.selectSession(type),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.amber : AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      type.label,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.black : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          // ── Ring ──────────────────────────────────────────────────────
          Stack(
            alignment: Alignment.center,
            children: [
              if (timer.isRunning)
                AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, _) {
                    return Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.amber.withValues(alpha: _pulseAnimation.value),
                          width: 6,
                        ),
                      ),
                    );
                  },
                ),
              SizedBox(
                width: 140,
                height: 140,
                child: CustomPaint(
                  painter: _TimerPainter(
                    progress: timer.isComplete ? 1.0 : timer.progress,
                    color: ringColor,
                  ),
                  child: Center(
                    child: timer.isComplete
                        ? const Icon(Iconsax.tick_circle, color: AppColors.teal, size: 32)
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                timer.formattedTime,
                                style: AppTextStyles.heading3.copyWith(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'remaining',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textMuted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // ── Ambient label ─────────────────────────────────────────────
          Text(
            _ambientLabel(timer),
            style: AppTextStyles.bodySmall.copyWith(
              color: timer.isComplete ? AppColors.teal : AppColors.textMuted,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 16),

          // ── Buttons ───────────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: timer.isRunning
                      ? 'Pause'
                      : (timer.isComplete ? 'Start new' : 'Start focus'),
                  onTap: timer.isRunning
                      ? notifier.pause
                      : (timer.isComplete ? notifier.reset : notifier.start),
                ),
              ),
              const SizedBox(width: 10),
              _IconBtn(icon: Iconsax.refresh, onTap: notifier.reset),
              const SizedBox(width: 8),
              _IconBtn(
                icon: Iconsax.maximize_3,
                onTap: () {
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const FullscreenTimerScreen(),
                    fullscreenDialog: true,
                  ));
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  const _IconBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, color: AppColors.textSecondary, size: 16),
      ),
    );
  }
}

class _TimerPainter extends CustomPainter {
  const _TimerPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const sw = 6.0;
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
  bool shouldRepaint(_TimerPainter old) =>
      old.progress != progress || old.color != color;
}
