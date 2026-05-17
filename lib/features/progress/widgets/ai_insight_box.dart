import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

class AiInsightBox extends StatelessWidget {
  const AiInsightBox({
    super.key,
    required this.text,
    required this.onActionTap,
    this.isAdjusting = false,
  });

  final String text;
  final VoidCallback onActionTap;
  final bool isAdjusting;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(4),
          topRight: Radius.circular(16),
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: AppColors.amberDim,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Iconsax.star_1, color: AppColors.amber, size: 12),
              ),
              const SizedBox(width: 8),
              Text(
                'Chief AI insight',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.amber,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            text,
            style: AppTextStyles.bodySmall.copyWith(height: 1.7),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: isAdjusting ? null : onActionTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: isAdjusting
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        valueColor: AlwaysStoppedAnimation<Color>(AppColors.amber),
                      ),
                    )
                  : Text(
                      'Adjust my plan ↗',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.amber,
                        fontSize: 11,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
