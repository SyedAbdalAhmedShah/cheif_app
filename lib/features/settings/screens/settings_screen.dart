import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sizer/sizer.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/providers/ai_provider.dart';
import '../../../core/providers/decisions_provider.dart';
import '../../../core/providers/goals_provider.dart';
import '../../../core/providers/priorities_provider.dart';
import '../../../core/providers/streak_provider.dart';
import '../../../core/providers/user_profile_provider.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/bottom_nav.dart';
import '../../../shared/widgets/section_label.dart';
import '../widgets/setting_row.dart';
import '../widgets/toggle_switch.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _aiReschedule = true;
  bool _morningBriefing = true;
  bool _focusReminders = false;
  bool _notifications = true;
  String _version = '';

  @override
  void initState() {
    super.initState();
    _loadPrefs();
    _loadVersion();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _morningBriefing = prefs.getBool('morning_briefing_enabled') ?? true;
      _focusReminders = prefs.getBool('focus_reminders_enabled') ?? false;
    });
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (!mounted) return;
    setState(() => _version = info.version);
  }

  Future<void> _toggleFocusReminders(bool value) async {
    setState(() => _focusReminders = value);
    if (value) {
      final prefs = await SharedPreferences.getInstance();
      final focusTimeValue = prefs.getString('focus_duration_minutes') ?? '';
      await NotificationService.instance.scheduleFocusReminder(focusTimeValue);
    } else {
      await NotificationService.instance.cancelFocusReminder();
    }
  }

  void _openNameEdit() {
    final profile = ref.read(userProfileProvider);
    final ctrl = TextEditingController(text: profile.name);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 5.w,
          right: 5.w,
          top: 24,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const SectionLabel(text: 'YOUR NAME'),
            const SizedBox(height: 8),
            TextField(
              controller: ctrl,
              autofocus: true,
              style: AppTextStyles.body,
              decoration: InputDecoration(
                hintText: 'Enter your name',
                hintStyle: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textMuted,
                ),
                filled: true,
                fillColor: AppColors.surfaceElevated,
                contentPadding: const EdgeInsets.all(14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.amber),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.amber,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  final name = ctrl.text.trim();
                  if (name.isNotEmpty) {
                    ref.read(userProfileProvider.notifier).updateName(name);
                  }
                  Navigator.of(ctx).pop();
                },
                child: const Text(
                  'Save',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Reset app?',
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        content: Text(
          'This will clear all your goals, priorities, decisions and streak data. This cannot be undone.',
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Cancel',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Reset everything',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await NotificationService.instance.cancelAll();

    ref.invalidate(userProfileProvider);
    ref.invalidate(goalsProvider);
    ref.invalidate(prioritiesProvider);
    ref.invalidate(decisionsProvider);
    ref.invalidate(streakProvider);
    ref.invalidate(aiProvider);

    if (!mounted) return;
    context.go(AppRoutes.onboarding);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(5.w, 44, 5.w, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 1.h),
                  Text('Settings', style: AppTextStyles.heading2),
                  SizedBox(height: 2.5.h),

                  // ── Profile row ───────────────────────────────────────────
                  GestureDetector(
                    onTap: _openNameEdit,
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            color: AppColors.amber,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              profile.initials,
                              style: const TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.name,
                                style: AppTextStyles.body.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                profile.isPro
                                    ? '${profile.planName} · Active'
                                    : profile.planName,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Iconsax.edit_2,
                          color: AppColors.textMuted,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 2.5.h),

                  // ── Section: Daily planning ───────────────────────────────
                  const SectionLabel(text: 'Daily planning'),
                  _SectionCard(
                    children: [
                      SettingRow(
                        title: 'AI auto-reschedule',
                        subtitle: 'Automatically adjust incomplete tasks',
                        trailing: ToggleSwitch(
                          value: _aiReschedule,
                          onChanged: (v) => setState(() => _aiReschedule = v),
                        ),
                        onTap: () =>
                            setState(() => _aiReschedule = !_aiReschedule),
                      ),
                      SettingRow(
                        title: 'Morning briefing',
                        subtitle: 'Summary at 7:00am every day',
                        trailing: ToggleSwitch(
                          value: _morningBriefing,
                          onChanged: (v) async {
                            setState(() => _morningBriefing = v);
                            if (v) {
                              await NotificationService.instance
                                  .scheduleMorningBriefing(7, 0);
                            } else {
                              await NotificationService.instance.cancelAll();
                            }
                          },
                        ),
                        onTap: () async {
                          final next = !_morningBriefing;
                          setState(() => _morningBriefing = next);
                          if (next) {
                            await NotificationService.instance
                                .scheduleMorningBriefing(7, 0);
                          } else {
                            await NotificationService.instance.cancelAll();
                          }
                        },
                      ),
                      SettingRow(
                        title: 'Focus reminders',
                        subtitle: 'Nudge every 20 min during deep-work hours',
                        trailing: ToggleSwitch(
                          value: _focusReminders,
                          onChanged: _toggleFocusReminders,
                        ),
                        onTap: () => _toggleFocusReminders(!_focusReminders),
                        showBorder: false,
                      ),
                    ],
                  ),
                  SizedBox(height: 2.h),

                  // ── Section: Goals & priorities ───────────────────────────
                  const SectionLabel(text: 'Goals & priorities'),
                  _SectionCard(
                    children: [
                      SettingRow(
                        title: 'Edit my goals',
                        subtitle: 'Update revenue, health & more',
                        trailing: const Icon(
                          Iconsax.arrow_right_3,
                          color: AppColors.textMuted,
                          size: 16,
                        ),
                        onTap: () => context.push(AppRoutes.goals),
                      ),
                      SettingRow(
                        title: 'Focus time preference',
                        subtitle: 'When you do your best work',
                        trailing: const Icon(
                          Iconsax.arrow_right_3,
                          color: AppColors.textMuted,
                          size: 16,
                        ),
                        onTap: () => context.push(AppRoutes.focusTime),
                        showBorder: false,
                      ),
                    ],
                  ),
                  SizedBox(height: 2.h),

                  // ── Subscription card ─────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.amber),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    profile.planName,
                                    style: AppTextStyles.body.copyWith(
                                      color: AppColors.amber,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (profile.isPro)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.tealDim,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'Active',
                                        style: AppTextStyles.tag.copyWith(
                                          color: AppColors.teal,
                                          fontSize: 9,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'AI priorities, decisions tracking, and unlimited goals.',
                                style: AppTextStyles.bodySmall.copyWith(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Iconsax.star_1,
                          color: AppColors.amber,
                          size: 22,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 2.h),

                  // ── Section: Account ──────────────────────────────────────
                  const SectionLabel(text: 'Account'),
                  _SectionCard(
                    children: [
                      SettingRow(
                        title: 'Notifications',
                        subtitle: '',
                        trailing: ToggleSwitch(
                          value: _notifications,
                          onChanged: (v) => setState(() => _notifications = v),
                        ),
                        onTap: () =>
                            setState(() => _notifications = !_notifications),
                      ),
                      SettingRow(
                        title: 'Export data',
                        subtitle: 'Download your history as CSV',
                        trailing: const Icon(
                          Iconsax.export,
                          color: AppColors.textMuted,
                          size: 16,
                        ),
                        onTap: () {},
                        showBorder: false,
                      ),
                    ],
                  ),
                  SizedBox(height: 1.5.h),

                  // ── Sign out ──────────────────────────────────────────────
                  GestureDetector(
                    onTap: _signOut,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      child: Text(
                        'Sign out',
                        style: AppTextStyles.body.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.red,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 2.h),

                  // ── Version label ─────────────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    child: Text(
                      _version.isEmpty
                          ? 'Chief · Beta'
                          : 'Chief · v$_version · Beta',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  SizedBox(height: 3.h),
                ],
              ),
            ),
          ),
          BottomNav(
            currentIndex: 3,
            onTap: (i) {
              switch (i) {
                case 0:
                  context.go(AppRoutes.home);
                  break;
                case 1:
                  context.go(AppRoutes.progress);
                  break;
                case 2:
                  context.go(AppRoutes.decisions);
                  break;
                case 3:
                  break;
              }
            },
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: children),
    );
  }
}
