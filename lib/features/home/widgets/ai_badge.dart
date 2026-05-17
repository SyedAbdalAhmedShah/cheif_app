import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

class AiBadge extends StatelessWidget {
  const AiBadge({super.key, this.timestamp = 'Updated 7:00am'});

  final String timestamp;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Iconsax.star_1, color: AppColors.amber, size: 14),
          const SizedBox(width: 6),
          Text(
            'AI-generated priorities',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.amber, fontSize: 11),
          ),
          const Spacer(),
          Text(
            timestamp,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}
