import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:sizer/sizer.dart';
import '../../core/theme/app_colors.dart';

class BottomNav extends StatelessWidget {
  const BottomNav({super.key, required this.currentIndex, required this.onTap});

  final int currentIndex;
  final void Function(int) onTap;

  static const _items = [
    BottomNavigationBarItem(
      icon: Icon(Iconsax.home_2),
      activeIcon: Icon(Iconsax.home_25),
      label: 'Today',
    ),
    BottomNavigationBarItem(
      icon: Icon(Iconsax.chart_2),
      activeIcon: Icon(Iconsax.chart_25),
      label: 'Progress',
    ),
    BottomNavigationBarItem(
      icon: Icon(Iconsax.cpu),
      activeIcon: Icon(Iconsax.cpu5),
      label: 'Decisions',
    ),
    BottomNavigationBarItem(
      icon: Icon(Iconsax.setting_2),
      activeIcon: Icon(Iconsax.setting_25),
      label: 'Settings',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border, width: 0.5)),
        color: AppColors.background,
      ),
      child: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: onTap,
        items: _items,
        backgroundColor: Colors.transparent,
        selectedItemColor: AppColors.amber,
        unselectedItemColor: AppColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        iconSize: 16.sp,
      ),
    );
  }
}
