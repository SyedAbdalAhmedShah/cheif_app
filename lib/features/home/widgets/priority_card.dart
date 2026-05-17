import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/tag_chip.dart';

class PriorityCard extends StatelessWidget {
  const PriorityCard({
    super.key,
    required this.title,
    required this.tag,
    required this.tagColor,
    required this.tagDim,
    required this.tagIcon,
    required this.minutes,
    required this.isDone,
    required this.onToggle,
  });

  final String title;
  final String tag;
  final Color tagColor;
  final Color tagDim;
  final IconData tagIcon;
  final int minutes;
  final bool isDone;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: isDone ? 0.4 : 1.0,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              // Checkbox
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDone ? AppColors.teal : Colors.transparent,
                  border: isDone
                      ? null
                      : Border.all(color: AppColors.border, width: 1.5),
                ),
                child: isDone
                    ? const Icon(Iconsax.tick_circle, color: Colors.white, size: 14)
                    : null,
              ),
              const SizedBox(width: 12),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.body.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        decoration: isDone ? TextDecoration.lineThrough : null,
                        decorationColor: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        TagChip(label: tag, icon: tagIcon, color: tagColor, dimColor: tagDim),
                        const SizedBox(width: 8),
                        Text(
                          '$minutes min',
                          style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
