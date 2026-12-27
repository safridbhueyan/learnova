import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/gemini_ai_service.dart';
import '../data/local_routine_ocr_parser.dart';

class RoutineClassSlot {
  final String id;
  final String day; // Sunday .. Saturday
  final String courseCode;
  final String courseTitle;
  final String timeSlot;
  final String room;
  final String professor;

  const RoutineClassSlot({
    required this.id,
    required this.day,
    required this.courseCode,
    required this.courseTitle,
    required this.timeSlot,
    required this.room,
    required this.professor,
  });

  String get startTimeLabel {
    final parts = timeSlot.split('-');
    return parts.first.trim();
  }

  String flashcardSentence({required bool isToday}) {
    final dayPrefix = isToday ? 'Today' : 'On $day';
    return '$dayPrefix at $startTimeLabel is your $courseCode ($courseTitle) class in $room by $professor.';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'day': day,
    'courseCode': courseCode,
    'courseTitle': courseTitle,
    'timeSlot': timeSlot,
    'room': room,
    'professor': professor,
  };

  factory RoutineClassSlot.fromJson(Map<String, dynamic> map) =>
      RoutineClassSlot(
        id: map['id']?.toString() ?? '',
        day: _normalizeDay(map['day']?.toString() ?? 'Sunday'),
        courseCode: map['courseCode']?.toString() ??
            map['course_code']?.toString() ??
            'CSE',
        courseTitle: map['courseTitle']?.toString() ??
            map['course_title']?.toString() ??
            'Course',
        timeSlot: map['timeSlot']?.toString() ??
            map['time_slot']?.toString() ??
            '10:00 AM',
        room: map['room']?.toString() ?? 'TBA',
        professor: map['professor']?.toString() ?? 'TBA',
      );

  static String _normalizeDay(String raw) {
    final l = raw.trim().toLowerCase();
    if (l.startsWith('sun')) return 'Sunday';
    if (l.startsWith('mon')) return 'Monday';
    if (l.startsWith('tue')) return 'Tuesday';
    if (l.startsWith('wed')) return 'Wednesday';
    if (l.startsWith('thu')) return 'Thursday';
    if (l.startsWith('fri')) return 'Friday';
    if (l.startsWith('sat')) return 'Saturday';
    return 'Sunday';
  }
}

class ExamCountdownItem {
  final String id;
  final String title;
  final String courseCode;
  final String type; // Midterm, Final, Assignment, Quiz
  final DateTime dueDate;
  final String roomOrNote;

  const ExamCountdownItem({
    required this.id,
    required this.title,
    required this.courseCode,
    required this.type,
    required this.dueDate,
    this.roomOrNote = '',
  });

  int get daysRemaining {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return target.difference(today).inDays;
  }

  String get countdownBadge {
    final d = daysRemaining;
    if (d < 0) return 'Completed';
    if (d == 0) return 'TODAY';
    if (d == 1) return 'TOMORROW';
    return '${d}d left';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'courseCode': courseCode,
    'type': type,
    'dueDate': dueDate.toIso8601String(),
    'roomOrNote': roomOrNote,
  };

  factory ExamCountdownItem.fromJson(Map<String, dynamic> map) =>
      ExamCountdownItem(
        id: map['id']?.toString() ?? '',
        title: map['title']?.toString() ?? '',
        courseCode: map['courseCode']?.toString() ?? '',
        type: map['type']?.toString() ?? 'Midterm',
        dueDate:
            DateTime.tryParse(map['dueDate']?.toString() ?? '') ??
            DateTime.now().add(const Duration(days: 5)),
        roomOrNote: map['roomOrNote']?.toString() ?? '',
      );
}

class ClassRoutineState {
  final List<RoutineClassSlot> classes;
  final List<ExamCountdownItem> exams;
  final String selectedDay;
  final bool isScanningRoutine;
  final String? scanStatusMessage;

  const ClassRoutineState({
    required this.classes,
    required this.exams,
    required this.selectedDay,
    this.isScanningRoutine = false,
    this.scanStatusMessage,
  });

  List<RoutineClassSlot> classesForDay(String day) =>
      classes.where((c) => c.day == day).toList();

  ClassRoutineState copyWith({
    List<RoutineClassSlot>? classes,
    List<ExamCountdownItem>? exams,
    String? selectedDay,
    bool? isScanningRoutine,
    String? scanStatusMessage,
    bool clearStatus = false,
  }) => ClassRoutineState(
    classes: classes ?? this.classes,
    exams: exams ?? this.exams,
    selectedDay: selectedDay ?? this.selectedDay,
    isScanningRoutine: isScanningRoutine ?? this.isScanningRoutine,
    scanStatusMessage: clearStatus
        ? null
        : (scanStatusMessage ?? this.scanStatusMessage),
  );
}

class ClassRoutineNotifier extends Notifier<ClassRoutineState> {
  static const _classesKey = 'learnova_routine_classes_v1';
  static const _examsKey = 'learnova_routine_exams_v1';
  static const List<String> weekDays = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  final GeminiAiService _ai = GeminiAiService();

  static String get todayName {
    return switch (DateTime.now().weekday) {
      DateTime.sunday => 'Sunday',
      DateTime.monday => 'Monday',
      DateTime.tuesday => 'Tuesday',
      DateTime.wednesday => 'Wednesday',
      DateTime.thursday => 'Thursday',
      DateTime.friday => 'Friday',
      _ => 'Saturday',
    };
  }

  @override
  ClassRoutineState build() {
    Future.microtask(_loadSaved);
    return ClassRoutineState(
      classes: _seedClasses,
      exams: _seedExams,
      selectedDay: todayName,
    );
  }

  Future<void> _loadSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawClasses = prefs.getString(_classesKey);
      final rawExams = prefs.getString(_examsKey);

      List<RoutineClassSlot>? loadedClasses;
      List<ExamCountdownItem>? loadedExams;

      if (rawClasses != null && rawClasses.isNotEmpty) {
        loadedClasses = (jsonDecode(rawClasses) as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(RoutineClassSlot.fromJson)
            .toList();
      }
      if (rawExams != null && rawExams.isNotEmpty) {
        loadedExams = (jsonDecode(rawExams) as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(ExamCountdownItem.fromJson)
            .toList();
      }
      if (loadedClasses != null || loadedExams != null) {
        state = state.copyWith(
          classes: loadedClasses ?? state.classes,
          exams: loadedExams ?? state.exams,
        );
      }
    } catch (_) {}
  }

  Future<void> _persistClasses(List<RoutineClassSlot> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _classesKey,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> _persistExams(List<ExamCountdownItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _examsKey,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  void selectDay(String day) =>
      state = state.copyWith(selectedDay: day, clearStatus: true);

  Future<void> addClass(RoutineClassSlot slot) async {
    final next = [...state.classes, slot];
    state = state.copyWith(classes: next, selectedDay: slot.day);
    await _persistClasses(next);
  }

  Future<void> deleteClass(String id) async {
    final next = state.classes.where((c) => c.id != id).toList();
    state = state.copyWith(classes: next);
    await _persistClasses(next);
  }

  Future<void> addExam(ExamCountdownItem item) async {
    final next = [...state.exams, item]
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    state = state.copyWith(exams: next);
    await _persistExams(next);
  }

  Future<void> deleteExam(String id) async {
    final next = state.exams.where((e) => e.id != id).toList();
    state = state.copyWith(exams: next);
    await _persistExams(next);
  }

  /// Hybrid Routine OCR: tries Learnova AI Vision first, and automatically falls
  /// back to on-device Google ML Kit spatial table OCR (works even offline!).
  Future<void> scanRoutinePhoto(String imagePath) async {
    state = state.copyWith(
      isScanningRoutine: true,
      scanStatusMessage: 'Learnova OCR is reading your class routine...',
    );

    List<RoutineClassSlot> extracted = const [];
    String engineLabel = 'Learnova AI Vision';

    // 1. Primary: Cloud Learnova AI Vision
    try {
      final bytes = await File(imagePath).readAsBytes();
      final lower = imagePath.toLowerCase();
      final mime = lower.endsWith('.png')
          ? 'image/png'
          : (lower.endsWith('.webp') ? 'image/webp' : 'image/jpeg');

      final rawList = await _ai.extractClassRoutineFromImage(
        imageBytes: bytes,
        mimeType: mime,
      );

      if (rawList.isNotEmpty) {
        extracted = List.generate(rawList.length, (i) {
          final m = rawList[i];
          return RoutineClassSlot.fromJson({
            ...m,
            'id': 'ocr_${DateTime.now().millisecondsSinceEpoch}_$i',
          });
        });
      }
    } catch (_) {
      // Fall through to on-device ML Kit spatial table OCR.
    }

    // 2. Fallback: On-device Google ML Kit spatial table OCR (100% offline!)
    if (extracted.isEmpty) {
      try {
        extracted = await LocalRoutineOcrParser.extractFromImage(imagePath);
        engineLabel = 'On-Device ML Kit OCR';
      } catch (_) {}
    }

    if (extracted.isEmpty) {
      state = state.copyWith(
        isScanningRoutine: false,
        scanStatusMessage:
            'No classes detected in this photo. Crop tightly around the table rows or add manually.',
      );
      return;
    }

    state = state.copyWith(
      classes: extracted,
      selectedDay: extracted.first.day,
      isScanningRoutine: false,
      scanStatusMessage:
          'Extracted ${extracted.length} classes via $engineLabel!',
    );
    await _persistClasses(extracted);
  }

  static final List<RoutineClassSlot> _seedClasses = [
    const RoutineClassSlot(
      id: 'cls_1',
      day: 'Sunday',
      courseCode: 'CSE311',
      courseTitle: 'Database Management Systems',
      timeSlot: '02:00 PM - 03:30 PM',
      room: 'Room UB20403',
      professor: 'Prof. Dr. Tariq Rahman',
    ),
    const RoutineClassSlot(
      id: 'cls_2',
      day: 'Sunday',
      courseCode: 'CSE221',
      courseTitle: 'Algorithms',
      timeSlot: '03:45 PM - 05:15 PM',
      room: 'Room UB20210',
      professor: 'Dr. Farhana Yasmin',
    ),
    const RoutineClassSlot(
      id: 'cls_3',
      day: 'Monday',
      courseCode: 'CSE420',
      courseTitle: 'Software Engineering',
      timeSlot: '11:00 AM - 12:30 PM',
      room: 'Room 501',
      professor: 'Prof. Mahmudul Islam',
    ),
    const RoutineClassSlot(
      id: 'cls_4',
      day: 'Tuesday',
      courseCode: 'CSE422',
      courseTitle: 'Artificial Intelligence',
      timeSlot: '02:00 PM - 03:30 PM',
      room: 'Lab 304',
      professor: 'Dr. Nusrat Jahan',
    ),
    const RoutineClassSlot(
      id: 'cls_5',
      day: 'Wednesday',
      courseCode: 'CSE311',
      courseTitle: 'Database Lab',
      timeSlot: '09:30 AM - 11:30 AM',
      room: 'CS Lab 2',
      professor: 'Prof. Dr. Tariq Rahman',
    ),
  ];

  static final List<ExamCountdownItem> _seedExams = [
    ExamCountdownItem(
      id: 'ex_1',
      title: 'Algorithms Midterm Exam',
      courseCode: 'CSE221',
      type: 'Midterm',
      dueDate: DateTime.now().add(const Duration(days: 4)),
      roomOrNote: 'Hall A • Covers Divide & Conquer + DP',
    ),
    ExamCountdownItem(
      id: 'ex_2',
      title: 'Database ER & Normalization Lab',
      courseCode: 'CSE311',
      type: 'Assignment',
      dueDate: DateTime.now().add(const Duration(days: 2)),
      roomOrNote: 'Submit PDF + SQL schema on portal',
    ),
    ExamCountdownItem(
      id: 'ex_3',
      title: 'Software Engineering Final Defense',
      courseCode: 'CSE420',
      type: 'Final',
      dueDate: DateTime.now().add(const Duration(days: 14)),
      roomOrNote: 'Room 501 • Live app demo',
    ),
  ];
}

final classRoutineProvider =
    NotifierProvider<ClassRoutineNotifier, ClassRoutineState>(
      ClassRoutineNotifier.new,
    );
