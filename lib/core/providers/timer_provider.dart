import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/notification_service.dart';

enum SessionType { focus, shortBreak, longBreak }

extension SessionTypeExt on SessionType {
  String get label {
    switch (this) {
      case SessionType.focus:
        return 'Focus 25m';
      case SessionType.shortBreak:
        return 'Short break 5m';
      case SessionType.longBreak:
        return 'Long break 15m';
    }
  }

  int get totalSeconds {
    switch (this) {
      case SessionType.focus:
        return 25 * 60;
      case SessionType.shortBreak:
        return 5 * 60;
      case SessionType.longBreak:
        return 15 * 60;
    }
  }
}

class TimerState {
  const TimerState({
    this.sessionType = SessionType.focus,
    this.secondsRemaining = 25 * 60,
    this.isRunning = false,
    this.isComplete = false,
    this.focusSessionsToday = 0,
  });

  final SessionType sessionType;
  final int secondsRemaining;
  final bool isRunning;
  final bool isComplete;
  final int focusSessionsToday;

  int get totalSeconds => sessionType.totalSeconds;

  TimerState copyWith({
    SessionType? sessionType,
    int? secondsRemaining,
    bool? isRunning,
    bool? isComplete,
    int? focusSessionsToday,
  }) {
    return TimerState(
      sessionType: sessionType ?? this.sessionType,
      secondsRemaining: secondsRemaining ?? this.secondsRemaining,
      isRunning: isRunning ?? this.isRunning,
      isComplete: isComplete ?? this.isComplete,
      focusSessionsToday: focusSessionsToday ?? this.focusSessionsToday,
    );
  }

  String get formattedTime {
    final m = secondsRemaining ~/ 60;
    final s = secondsRemaining % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  double get progress {
    if (totalSeconds <= 0) return 0;
    return 1.0 - (secondsRemaining / totalSeconds);
  }
}

class TimerNotifier extends StateNotifier<TimerState> {
  TimerNotifier() : super(const TimerState()) {
    _scheduleMidnightReset();
  }

  Timer? _timer;
  Timer? _midnightTimer;

  void _scheduleMidnightReset() {
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    final untilMidnight = midnight.difference(now);
    _midnightTimer = Timer(untilMidnight, () {
      state = state.copyWith(focusSessionsToday: 0);
      _scheduleMidnightReset();
    });
  }

  void selectSession(SessionType type) {
    if (state.isRunning) return;
    state = TimerState(
      sessionType: type,
      secondsRemaining: type.totalSeconds,
      focusSessionsToday: state.focusSessionsToday,
    );
  }

  void start() {
    if (state.isRunning) return;
    state = state.copyWith(isRunning: true, isComplete: false);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.secondsRemaining <= 0) {
        _completeSession();
        return;
      }
      state = state.copyWith(secondsRemaining: state.secondsRemaining - 1);
    });
  }

  void _completeSession() {
    _timer?.cancel();
    _timer = null;
    final newCount = state.sessionType == SessionType.focus
        ? state.focusSessionsToday + 1
        : state.focusSessionsToday;
    state = state.copyWith(
      isRunning: false,
      secondsRemaining: 0,
      isComplete: true,
      focusSessionsToday: newCount,
    );
    if (state.sessionType == SessionType.focus) {
      NotificationService.instance.cancelFocusReminder();
    }
  }

  void pause() {
    _timer?.cancel();
    _timer = null;
    state = state.copyWith(isRunning: false);
  }

  void reset() {
    _timer?.cancel();
    _timer = null;
    state = TimerState(
      sessionType: state.sessionType,
      secondsRemaining: state.sessionType.totalSeconds,
      focusSessionsToday: state.focusSessionsToday,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _midnightTimer?.cancel();
    super.dispose();
  }
}

final timerProvider = StateNotifierProvider<TimerNotifier, TimerState>(
  (ref) => TimerNotifier(),
);
