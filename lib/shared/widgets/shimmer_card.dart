import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

class ShimmerCard extends StatefulWidget {
  const ShimmerCard({
    super.key,
    this.height = 64,
    this.borderRadius = 16,
  });

  final double height;
  final double borderRadius;

  @override
  State<ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<ShimmerCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final shimmerPos = _anim.value * 2 - 0.5;
        return Container(
          height: widget.height,
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment(shimmerPos - 1, 0),
              end: Alignment(shimmerPos, 0),
              colors: const [
                AppColors.surface,
                AppColors.surfaceElevated,
                AppColors.surface,
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
            border: Border.all(color: AppColors.border),
          ),
        );
      },
    );
  }
}
