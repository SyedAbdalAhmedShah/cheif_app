import 'package:flutter/material.dart';
import '../../core/theme/app_text_styles.dart';

class TagChip extends StatelessWidget {
  const TagChip({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.dimColor,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color dimColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: dimColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.tag.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
