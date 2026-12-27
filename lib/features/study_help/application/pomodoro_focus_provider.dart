import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PomodoroMode {
  focus25('Focus 25m', 25 * 60),
  deep45('Deep 45m', 45 * 60),
  shortBreak('Break 5m', 5 * 60),
  longBreak('Break 15m', 15 * 60);

  final String label;
  final int totalSeconds;
  const PomodoroMode(this.label, this.totalSeconds);

  bool get isFocus => this == focus25 || this == deep45;
}

class PomodoroFocusState {
  final PomodoroMode mode;
  final int remainingSeconds;
  final bool isRunning;
  final int dailyStreakDays;
  final int completedSessions;
  final List<int> weeklyMinutes; // 7 entries: Mon (0) .. Sun (6)
  final String activeFocusTopic;

  const PomodoroFocusState({
    this.mode = PomodoroMode.focus25,
    this.remainingSeconds = 25 * 60,
    this.isRunning = false,
    this.dailyStreakDays = 4,
    this.completedSessions = 6,
    this.weeklyMinutes = const [35, 50, 45, 70, 30, 60, 25],
    this.activeFocusTopic = 'Active Stack Roadmap',
  });

  double get progressRatio {
    final total = mode.totalSeconds;
    if (total <= 0) return 0;
    return ((total - remainingSeconds) / total).clamp(0.0, 1.0);
  }

  String get formattedClock {
    final mins = (remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (remainingSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  int get totalWeeklyMinutes =>
      weeklyMinutes.fold<int>(0, (sum, m) => sum + m);

  double get totalWeeklyHours => totalWeeklyMinutes / 60.0;

  PomodoroFocusState copyWith({
    PomodoroMode? mode,
    int? remainingSeconds,
    bool? isRunning,
    int? dailyStreakDays,
    int? completedSessions,
    List<int>? weeklyMinutes,
    String? activeFocusTopic,
  }) {
    return PomodoroFocusState(
      mode: mode ?? this.mode,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isRunning: isRunning ?? this.isRunning,
      dailyStreakDays: dailyStreakDays ?? this.dailyStreakDays,
      completedSessions: completedSessions ?? this.completedSessions,
      weeklyMinutes: weeklyMinutes ?? this.weeklyMinutes,
      activeFocusTopic: activeFocusTopic ?? this.activeFocusTopic,
    );
  }
}

class PomodoroFocusNotifier extends Notifier<PomodoroFocusState> {
  static const _prefsKey = 'learnova_pomodoro_analytics_v1';
  Timer? _ticker;

  @override
  PomodoroFocusState build() {
    ref.onDispose(() => _ticker?.cancel());
    Future.microtask(_loadSaved);
    return const PomodoroFocusState();
  }

  Future<void> _loadSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final mins = (map['weeklyMinutes'] as List<dynamic>? ?? const [])
          .map((e) => int.tryParse(e.toString()) ?? 0)
          .toList();
      state = state.copyWith(
        dailyStreakDays: (map['dailyStreakDays'] as int?) ?? state.dailyStreakDays,
        completedSessions:
            (map['completedSessions'] as int?) ?? state.completedSessions,
        weeklyMinutes: mins.length == 7 ? mins : state.weeklyMinutes,
      );
    } catch (_) {}
  }

  Future<void> _persist(PomodoroFocusState s) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode({
          'dailyStreakDays': s.dailyStreakDays,
          'completedSessions': s.completedSessions,
          'weeklyMinutes': s.weeklyMinutes,
        }),
      );
    } catch (_) {}
  }

  void setMode(PomodoroMode mode) {
    _ticker?.cancel();
    state = state.copyWith(
      mode: mode,
      remainingSeconds: mode.totalSeconds,
      isRunning: false,
    );
  }

  void setTopic(String topic) {
    state = state.copyWith(activeFocusTopic: topic);
  }

  void toggleStartPause() {
    if (state.isRunning) {
      _ticker?.cancel();
      state = state.copyWith(isRunning: false);
      return;
    }

    state = state.copyWith(isRunning: true);
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.remainingSeconds <= 1) {
        _ticker?.cancel();
        _logCompletedSession(minutes: state.mode.totalSeconds ~/ 60);
      } else {
        state = state.copyWith(remainingSeconds: state.remainingSeconds - 1);
      }
    });
  }

  void resetTimer() {
    _ticker?.cancel();
    state = state.copyWith(
      remainingSeconds: state.mode.totalSeconds,
      isRunning: false,
    );
  }

  /// Logs a focus session immediately (useful when finishing early or during demos).
  Future<void> completeAndLogNow() async {
    _ticker?.cancel();
    final elapsedMins = ((state.mode.totalSeconds - state.remainingSeconds) / 60)
        .ceil();
    final minsToLog = state.mode.isFocus
        ? (elapsedMins > 0 ? elapsedMins : (state.mode.totalSeconds ~/ 60))
        : 0;
    await _logCompletedSession(minutes: minsToLog);
  }

  Future<void> _logCompletedSession({required int minutes}) async {
    final todayIndex = (DateTime.now().weekday - 1).clamp(0, 6);
    final updatedWeek = [...state.weeklyMinutes];
    final wasZeroToday = updatedWeek[todayIndex] == 0;

    if (minutes > 0) {
      updatedWeek[todayIndex] = updatedWeek[todayIndex] + minutes;
    }

    final nextState = state.copyWith(
      isRunning: false,
      remainingSeconds: state.mode.totalSeconds,
      weeklyMinutes: updatedWeek,
      completedSessions:
          minutes > 0 ? state.completedSessions + 1 : state.completedSessions,
      dailyStreakDays: wasZeroToday && minutes > 0
          ? state.dailyStreakDays + 1
          : state.dailyStreakDays,
    );
    state = nextState;
    await _persist(nextState);
  }
}

final pomodoroFocusProvider =
    NotifierProvider<PomodoroFocusNotifier, PomodoroFocusState>(
      PomodoroFocusNotifier.new,
    );
