import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../application/class_routine_provider.dart';

/// On-device Google ML Kit spatial table parser for university class routines.
/// Handles both standard rows and merged multi-day rows (where one Course Code,
/// Course Title, and Teacher Code span 2+ Day/Room/TimeSlot sub-rows).
class LocalRoutineOcrParser {
  static final RegExp _dayRegex = RegExp(
    r'^(sun(?:day)?|mon(?:day)?|tue(?:s(?:day)?)?|wed(?:nesday)?|thu(?:rs(?:day)?)?|fri(?:day)?|sat(?:urday)?)$',
    caseSensitive: false,
  );
  static final RegExp _timeRegex = RegExp(
    r'\b\d{1,2}:\d{1,2}\s*(?:AM|PM)\s*[-–to]+\s*\d{1,2}:\d{1,2}\s*(?:AM|PM)\b',
    caseSensitive: false,
  );
  static final RegExp _courseCodeRegex = RegExp(
    r'^[A-Z]{2,5}\s*-?\s*\d{3,4}[A-Z]?$',
  );
  static final RegExp _roomRegex = RegExp(
    r'^(?:Room\s*)?[A-Z]{0,3}\d{3,4}[A-Z]?$',
    caseSensitive: false,
  );
  static final RegExp _teacherCodeRegex = RegExp(r'^[A-Z]{2,6}$');

  static Future<List<RoutineClassSlot>> extractFromImage(
    String imagePath,
  ) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final recognized = await recognizer.processImage(inputImage);

      final lines = <TextLine>[];
      for (final block in recognized.blocks) {
        lines.addAll(block.lines);
      }
      if (lines.isEmpty) return const [];

      // Collect anchor tokens with 2D positions
      final dayLines = <TextLine>[];
      final timeLines = <TextLine>[];
      final roomLines = <TextLine>[];
      final codeLines = <TextLine>[];
      final teacherLines = <TextLine>[];
      final titleLines = <TextLine>[];

      for (final line in lines) {
        final t = line.text.trim();
        if (t.isEmpty) continue;
        final lower = t.toLowerCase();
        if (lower == 'course' ||
            lower == 'code' ||
            lower == 'course code' ||
            lower == 'course title' ||
            lower == 'teacher' ||
            lower == 'teacher code' ||
            lower == 'day' ||
            lower == 'room' ||
            lower == 'time slot' ||
            lower == 'section') {
          continue;
        }

        if (_dayRegex.hasMatch(t)) {
          dayLines.add(line);
        } else if (_timeRegex.hasMatch(t)) {
          timeLines.add(line);
        } else if (_courseCodeRegex.hasMatch(t.toUpperCase())) {
          codeLines.add(line);
        } else if (_roomRegex.hasMatch(t)) {
          roomLines.add(line);
        } else if (_teacherCodeRegex.hasMatch(t) &&
            !t.startsWith('8B') &&
            !RegExp(r'^\d').hasMatch(t)) {
          teacherLines.add(line);
        } else if (t.length >= 4 && !RegExp(r'^\d+[A-Z]\d?$').hasMatch(t)) {
          titleLines.add(line);
        }
      }

      if (dayLines.isEmpty) return const [];

      // Sort days top-to-bottom
      dayLines.sort(
        (a, b) => a.boundingBox.center.dy.compareTo(b.boundingBox.center.dy),
      );

      final results = <RoutineClassSlot>[];
      for (int i = 0; i < dayLines.length; i++) {
        final dayLine = dayLines[i];
        final cy = dayLine.boundingBox.center.dy;
        final dayX = dayLine.boundingBox.center.dx;
        final rowTol = (dayLine.boundingBox.height * 2.2).clamp(24.0, 70.0);

        final matchedTime = _nearestByY(timeLines, cy, rowTol);
        final matchedRoom = _nearestByY(
          roomLines.where((r) => r.boundingBox.center.dx > dayX - 20).toList(),
          cy,
          rowTol,
        );

        // Merged cells (Course Code, Title, Teacher) can sit centered between 2 sub-rows
        final mergeTol = (dayLine.boundingBox.height * 5.2).clamp(65.0, 180.0);
        final matchedCode = _nearestByY(codeLines, cy, mergeTol);
        final matchedTeacher = _nearestByY(
          teacherLines
              .where((t) => t.boundingBox.center.dx < dayX)
              .toList(),
          cy,
          mergeTol,
        );

        // Collect title lines near the course code Y (or day Y)
        final anchorY = matchedCode?.boundingBox.center.dy ?? cy;
        final nearbyTitles = titleLines
            .where(
              (l) =>
                  l.boundingBox.center.dx < dayX &&
                  (l.boundingBox.center.dy - anchorY).abs() <= rowTol * 1.3,
            )
            .toList()
          ..sort(
            (a, b) =>
                a.boundingBox.center.dy.compareTo(b.boundingBox.center.dy),
          );

        final rawTitle = nearbyTitles.map((l) => l.text.trim()).join(' ').trim();
        final courseCode = matchedCode?.text.trim() ?? 'CSE';
        final timeSlot = _normalizeTimeSlot(
          matchedTime?.text.trim() ?? '10:00 AM',
        );
        final roomRaw = matchedRoom?.text.trim() ?? 'TBA';
        final room = RegExp(r'^\d+$').hasMatch(roomRaw)
            ? 'Room $roomRaw'
            : roomRaw;
        final profRaw = matchedTeacher?.text.trim() ?? 'TBA';
        final professor = profRaw == 'TBA' ? 'TBA' : 'Faculty $profRaw';

        results.add(
          RoutineClassSlot.fromJson({
            'id': 'mlkit_${DateTime.now().millisecondsSinceEpoch}_$i',
            'day': dayLine.text.trim(),
            'courseCode': courseCode,
            'courseTitle': rawTitle.isNotEmpty ? rawTitle : courseCode,
            'timeSlot': timeSlot,
            'room': room,
            'professor': professor,
          }),
        );
      }

      return results;
    } finally {
      await recognizer.close();
    }
  }

  static TextLine? _nearestByY(
    List<TextLine> candidates,
    double targetY,
    double maxDist,
  ) {
    TextLine? best;
    double bestDist = double.infinity;
    for (final c in candidates) {
      final d = (c.boundingBox.center.dy - targetY).abs();
      if (d < bestDist && d <= maxDist) {
        bestDist = d;
        best = c;
      }
    }
    return best;
  }

  static String _normalizeTimeSlot(String raw) {
    // Converts shorthand like "9:1 AM - 10:0 AM" -> "9:01 AM - 10:00 AM"
    return raw.replaceAllMapped(
      RegExp(r'(\d{1,2}):(\d)\b'),
      (m) => '${m.group(1)}:0${m.group(2)}',
    );
  }
}
