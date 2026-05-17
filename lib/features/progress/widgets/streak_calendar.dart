import 'package:flutter/material.dart';
import '../../../core/models/streak_model.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

export '../../../core/models/streak_model.dart' show DayStatus;

class StreakCalendar extends StatelessWidget {
  const StreakCalendar({super.key, required this.days});

  final List<MapEntry<int, DayStatus>> days;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: days.map((e) => _DayTile(day: e.key, status: e.value)).toList(),
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.day, required this.status});
  final int day;
  final DayStatus status;

  Color get bg {
    switch (status) {
      case DayStatus.done:
        return AppColors.teal;
      case DayStatus.today:
        return AppColors.amber;
      case DayStatus.missed:
        return AppColors.redDim;
      case DayStatus.empty:
        return AppColors.surface;
    }
  }

  Color get fg {
    switch (status) {
      case DayStatus.done:
        return Colors.white;
      case DayStatus.today:
        return Colors.black;
      case DayStatus.missed:
        return AppColors.red;
      case DayStatus.empty:
        return AppColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: status == DayStatus.today
            ? Border.all(color: AppColors.amber, width: 1.5)
            : null,
      ),
      child: Center(
        child: Text(
          '$day',
          style: AppTextStyles.bodySmall.copyWith(
            color: fg,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
