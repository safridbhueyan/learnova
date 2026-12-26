import '../../../../core/utils/grading_scale.dart';
import '../../domain/entities/ocr_result_models.dart';

/// Pure-Dart multi-format university transcript & marksheet parser.
///
/// Extracts university metadata, semester headers, SGPA/CGPA, and structured
/// course rows with per-field confidence scoring and uncertainty flags.
///
/// Designed to handle:
/// - Standard `CODE  TITLE  CREDITS  GRADE  GP` transcripts
/// - Detailed marksheets with `MIDTERM / FINAL / QUIZ / TOTAL / GRADE / GP`
/// - Bangladesh UGC BNQF hyphenated codes (e.g. `CSE 0613 1201`) and lab suffixes (`CSE115L`)
/// - Skewed/wrapped multi-line titles (e.g. `Calculus 1` followed by grade row)
/// - Common ML Kit OCR artifacts (`A*`/`At`/`A +` -> `A+`, `3,75` -> `3.75`, `4.O0` -> `4.00`)
/// - Code-less or partially-blurry rows without silently dropping valid courses
abstract final class TranscriptTextParser {
  static const List<String> canonicalSemesterSlots = [
    '1st Semester',
    '2nd Semester',
    '3rd Semester',
    '4th Semester',
    '5th Semester',
    '6th Semester',
    '7th Semester',
    '8th Semester',
  ];

  // Matches standard codes (CSE-301, CSE301L, MAT 201) AND BNQF codes (CSE 0613 1201).
  static final RegExp _courseCodeRegex = RegExp(
    r'\b([A-Za-z]{2,5})\s*[-:.|_]?\s*(?:([0-9OIl]{4})\s*[-:.]?\s*)?([0-9OIlS]{3,4}[A-Za-z]?)\b',
  );

  // Valid standalone letter grades (never adjacent to another letter).
  static final RegExp _letterGradeTokenRegex = RegExp(
    r'(?<![A-Za-z0-9])(A\+|A-|A|B\+|B-|B|C\+|C-|C|D\+|D|F|O|P)(?![A-Za-z0-9])',
  );

  static final List<String> _noiseKeywords = [
    'controller of examination',
    'grading system',
    'grade point average',
    'cumulative grade',
    'date of issue',
    'date of publication',
    'registrar',
    'signature',
    'transcript of academic',
    'grade sheet',
    'mark sheet',
    'marksheet',
    'student name',
    'student id',
    'registration no',
    'course title',
    'course code',
    'credit hours',
    'letter grade',
    'total credits',
    'earned credits',
    'page ',
    'remarks',
    'cgpa:',
    'sgpa:',
    'percentage:',
  ];

  static OcrTranscriptExtraction parse({
    required List<String> horizontalRows,
    required String originalFilePath,
    String? croppedImagePath,
    required String mimeType,
    required GradingScale scale,
    String fallbackSemesterSlot = '7th Semester',
    int processingTimeMs = 0,
  }) {
    final cleanedRows = horizontalRows
        .map(_normalizeOcrLine)
        .where((line) => line.trim().length >= 2)
        .toList();

    final rawJoined = cleanedRows.join('\n');
    final detectedUni = _detectUniversity(cleanedRows);
    final semesterInfo = _detectSemester(cleanedRows, fallbackSemesterSlot);
    final detectedGpa = _detectExplicitGpa(cleanedRows, scale.maxGpa);

    final courses = _extractCourseRows(cleanedRows, scale);

    var overallConfidence = 0.0;
    if (courses.isNotEmpty) {
      final sum = courses.fold<double>(0.0, (acc, c) => acc + c.confidence);
      overallConfidence = (sum / courses.length).clamp(0.0, 1.0);
    }

    return OcrTranscriptExtraction(
      originalFilePath: originalFilePath,
      croppedImagePath: croppedImagePath,
      mimeType: mimeType,
      rawText: rawJoined,
      detectedUniversity: detectedUni,
      detectedSemesterLabel: semesterInfo.rawLabel,
      mappedSemesterSlot: semesterInfo.slot,
      detectedGpa: detectedGpa,
      gradingScaleId: scale.id,
      courses: courses,
      overallConfidence: overallConfidence,
      processingTimeMs: processingTimeMs,
    );
  }

  /// Normalizes common ML Kit OCR typographical artifacts on printed transcripts.
  static String _normalizeOcrLine(String raw) {
    var s = raw.replaceAll('\t', '  ').replaceAll('|', '  ');
    // Normalize unicode dashes & plus artifacts around letter grades
    s = s.replaceAll('–', '-').replaceAll('—', '-').replaceAll('†', '+');
    // Fix "A +", "A *", "At" when standing alone as a grade column
    s = s.replaceAll(RegExp(r'(?<=\s|^)([ABCD])\s+\+(?=\s|$)'), r'$1+');
    s = s.replaceAll(RegExp(r'(?<=\s|^)([ABCD])\s+-(?=\s|$)'), r'$1-');
    s = s.replaceAll(RegExp(r'(?<=\s|^)([ABCD])t(?=\s|$)'), r'$1+');
    s = s.replaceAll(RegExp(r'(?<=\s|^)([ABCD])\*(?=\s|$)'), r'$1+');
    // Fix decimal comma / letter O / S inside grade-point numbers ("3,75", "4.O0", "3.7S")
    s = s.replaceAllMapped(
      RegExp(r'\b([0-9]),([0-9]{1,2})\b'),
      (m) => '${m[1]}.${m[2]}',
    );
    s = s.replaceAllMapped(
      RegExp(r'\b([0-4])\.([0-9OIS])([0-9OIS])\b'),
      (m) {
        final d1 = m[2]!.replaceAll('O', '0').replaceAll('I', '1').replaceAll('S', '5');
        final d2 = m[3]!.replaceAll('O', '0').replaceAll('I', '1').replaceAll('S', '5');
        return '${m[1]}.$d1$d2';
      },
    );
    return s.replaceAll(RegExp(r'\s{2,}'), '   ').trim();
  }

  static String? _detectUniversity(List<String> lines) {
    const knownAliases = <String, String>{
      'INFORMATION TECHNOLOGY AND SCIENCES':
          'University of Information Technology and Sciences (UITS)',
      'UITS': 'University of Information Technology and Sciences (UITS)',
      'ENGINEERING AND TECHNOLOGY':
          'Bangladesh University of Engineering and Technology (BUET)',
      'BUET': 'Bangladesh University of Engineering and Technology (BUET)',
      'NORTH SOUTH UNIVERSITY': 'North South University (NSU)',
      'NSU': 'North South University (NSU)',
      'BRAC UNIVERSITY': 'BRAC University',
      'DAFFODIL': 'Daffodil International University (DIU)',
      'AMERICAN INTERNATIONAL':
          'American International University-Bangladesh (AIUB)',
      'AUST': 'Ahsanullah University of Science and Technology (AUST)',
      'EAST WEST UNIVERSITY': 'East West University (EWU)',
      'UNITED INTERNATIONAL': 'United International University (UIU)',
      'ISLAMIC UNIVERSITY OF TECHNOLOGY':
          'Islamic University of Technology (IUT)',
      'UNIVERSITY OF DHAKA': 'University of Dhaka',
    };

    for (final line in lines.take(18)) {
      final upper = line.toUpperCase();
      for (final entry in knownAliases.entries) {
        if (upper.contains(entry.key)) {
          return entry.value;
        }
      }
      if (RegExp(
        r'\b(UNIVERSITY|INSTITUTE OF TECHNOLOGY|COLLEGE OF ENGINEERING)\b',
        caseSensitive: false,
      ).hasMatch(line)) {
        return line.trim();
      }
    }
    return null;
  }

  static ({String? rawLabel, String slot}) _detectSemester(
    List<String> lines,
    String fallbackSlot,
  ) {
    const ordinalWords = <String, int>{
      'FIRST': 1,
      '1ST': 1,
      'SECOND': 2,
      '2ND': 2,
      'THIRD': 3,
      '3RD': 3,
      'FOURTH': 4,
      '4TH': 4,
      'FIFTH': 5,
      '5TH': 5,
      'SIXTH': 6,
      '6TH': 6,
      'SEVENTH': 7,
      '7TH': 7,
      'EIGHTH': 8,
      '8TH': 8,
    };

    String? seasonalLabel;

    for (final line in lines.take(25)) {
      final upper = line.toUpperCase();

      final levelTerm = RegExp(
        r'LEVEL\s*[-:]?\s*([1-4])\s*[,/]?\s*TERM\s*[-:]?\s*([1-2])',
      ).firstMatch(upper);
      if (levelTerm != null) {
        final lvl = int.parse(levelTerm.group(1)!);
        final trm = int.parse(levelTerm.group(2)!);
        final semNum = ((lvl - 1) * 2 + trm).clamp(1, 8);
        return (
          rawLabel: 'Level $lvl Term $trm',
          slot: canonicalSemesterSlots[semNum - 1],
        );
      }

      for (final entry in ordinalWords.entries) {
        if (RegExp('\\b${entry.key}\\s+SEMESTER\\b').hasMatch(upper)) {
          final slot = canonicalSemesterSlots[entry.value - 1];
          return (rawLabel: slot, slot: slot);
        }
      }

      final semNumMatch = RegExp(r'\bSEMESTER\s*[:#-]?\s*0?([1-8])\b')
          .firstMatch(upper);
      if (semNumMatch != null) {
        final idx = int.parse(semNumMatch.group(1)!);
        final slot = canonicalSemesterSlots[idx - 1];
        return (rawLabel: slot, slot: slot);
      }

      final seasonMatch = RegExp(
        r'\b(SPRING|SUMMER|FALL|AUTUMN|WINTER)\s*[-,]?\s*(20\d{2})\b',
      ).firstMatch(upper);
      if (seasonMatch != null) {
        final season = seasonMatch.group(1)!;
        final titleSeason =
            season[0] + season.substring(1).toLowerCase();
        seasonalLabel ??= '$titleSeason ${seasonMatch.group(2)}';
      }
    }

    return (rawLabel: seasonalLabel, slot: fallbackSlot);
  }

  static double? _detectExplicitGpa(List<String> lines, double maxGpa) {
    final gpaRegex = RegExp(
      r'\b(?:SGPA|SEMESTER\s+GPA|GPA|CGPA)\s*[:=-]?\s*(\d{1,2}\.\d{1,2})\b',
      caseSensitive: false,
    );
    for (final line in lines) {
      final m = gpaRegex.firstMatch(line);
      if (m != null) {
        final val = double.tryParse(m.group(1)!);
        if (val != null && val >= 0.0 && val <= maxGpa) {
          return val;
        }
      }
    }
    return null;
  }

  static List<ExtractedCourseDraft> _extractCourseRows(
    List<String> lines,
    GradingScale scale,
  ) {
    final results = <ExtractedCourseDraft>[];
    final seenCodes = <String>{};
    final usedLineIndices = <int>{};

    // Pass 1: Explicit course-code rows (highest precision)
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (_isHeaderOrNoiseLine(line)) continue;

      final codeMatch = _courseCodeRegex.firstMatch(line);
      if (codeMatch != null) {
        final deptPrefix = codeMatch.group(1)!.toUpperCase();
        if (_isExcludedCodePrefix(deptPrefix)) continue;

        final bnqfPart = codeMatch.group(2);
        final numRaw = codeMatch
            .group(3)!
            .toUpperCase()
            .replaceAll('O', '0')
            .replaceAll('I', '1')
            .replaceAll('L', '1')
            .replaceAll('S', '5');
        final courseCode = bnqfPart != null
            ? '$deptPrefix-${bnqfPart.replaceAll('O', '0')}-$numRaw'
            : '$deptPrefix-$numRaw';

        if (seenCodes.contains(courseCode)) {
          usedLineIndices.add(i);
          continue;
        }

        var remainder = line.substring(codeMatch.end).trim();
        var mergedNext = false;

        // Only consider a line complete if it has a grade/GP/marks indicator
        // (ignores lone numbers like "Calculus 1" or "Physics 2").
        if (!_hasStrongGradeIndicator(remainder, scale) &&
            i + 1 < lines.length &&
            !_courseCodeRegex.hasMatch(lines[i + 1]) &&
            !_isHeaderOrNoiseLine(lines[i + 1])) {
          remainder = '$remainder   ${lines[i + 1]}'.trim();
          mergedNext = true;
        }

        final parsed = _parseCourseTail(
          courseCode: courseCode,
          tail: remainder,
          scale: scale,
          rowIndex: results.length + 1,
        );
        if (parsed != null) {
          seenCodes.add(courseCode);
          usedLineIndices.add(i);
          if (mergedNext) usedLineIndices.add(i + 1);
          results.add(parsed);
        }
      }
    }

    // Pass 2: Check ALL remaining unused lines for code-less or blurred-code subjects
    for (var i = 0; i < lines.length; i++) {
      if (usedLineIndices.contains(i)) continue;
      final line = lines[i];
      if (_isHeaderOrNoiseLine(line)) continue;

      final fallback = _tryParseCodelessLine(
        line: line,
        scale: scale,
        rowIndex: results.length + 1,
      );
      if (fallback != null) {
        final dupTitle = results.any(
          (r) =>
              r.courseTitle.toLowerCase() ==
              fallback.courseTitle.toLowerCase(),
        );
        if (!dupTitle) {
          results.add(fallback);
        }
      }
    }

    return results;
  }

  static bool _isExcludedCodePrefix(String prefix) {
    const blocked = {
      'GPA',
      'CGP',
      'SGP',
      'SEM',
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
      'REG',
      'ROLL',
      'YEAR',
      'TERM',
      'PAGE',
      'DATE',
      'TIME',
      'ROOM',
      'SEC',
    };
    return blocked.contains(prefix);
  }

  static bool _isHeaderOrNoiseLine(String line) {
    final lower = line.toLowerCase();
    for (final keyword in _noiseKeywords) {
      if (lower.contains(keyword)) return true;
    }
    return false;
  }

  /// True only when [text] contains an explicit letter grade (near the end),
  /// a decimal GPA (`0.00`..`maxGpa`), or a plausible marks number (`>= 20`).
  static bool _hasStrongGradeIndicator(String text, GradingScale scale) {
    if (text.trim().isEmpty) return false;
    final letterMatches = _letterGradeTokenRegex.allMatches(text);
    for (final m in letterMatches) {
      final token = m.group(1)!;
      // Ignore single-letter words like "A" or "C" inside the very start of a title
      if (token.length == 1 && m.start < 4) continue;
      if (scale.findByLetter(token) != null) return true;
    }
    for (final m in RegExp(r'\b\d{1,3}(?:\.\d{1,2})\b').allMatches(text)) {
      final v = double.tryParse(m.group(0)!);
      if (v != null && v >= 0.0 && v <= 100.0) return true;
    }
    for (final m in RegExp(r'\b\d{2,3}\b').allMatches(text)) {
      final v = double.tryParse(m.group(0)!);
      if (v != null && v >= 20.0 && v <= 100.0) return true;
    }
    return false;
  }

  static ExtractedCourseDraft? _parseCourseTail({
    required String courseCode,
    required String tail,
    required GradingScale scale,
    required int rowIndex,
  }) {
    if (tail.trim().isEmpty) return null;

    final uncertain = <String>[];
    var working = tail;

    // 1. Detect explicit letter grade from the RIGHT side of the row only.
    // Prevents "C Programming" or "Introduction to A" from being misread as grades.
    String? detectedLetter;
    final letterMatches = _letterGradeTokenRegex.allMatches(working).toList();
    for (final m in letterMatches.reversed) {
      final candidate = m.group(1)!;
      final isMultiCharGrade = candidate.length == 2; // A+, A-, B+, B-, C+, C-, D+
      final isRightHalf = m.start >= (working.length * 0.40);
      final looksSeparated =
          m.start > 0 &&
          (working[m.start - 1] == ' ' &&
              ((m.start >= 2 && working[m.start - 2] == ' ') ||
                  isRightHalf));

      if (!isMultiCharGrade && !isRightHalf && !looksSeparated) {
        continue;
      }

      if (scale.findByLetter(candidate) != null) {
        detectedLetter = candidate;
        working =
            '${working.substring(0, m.start)} ${working.substring(m.end)}';
        break;
      }
    }

    // 2. Parse numeric tokens in the trailing metrics region.
    final numberMatches = RegExp(r'\b\d{1,3}(?:\.\d{1,2})?\b')
        .allMatches(working)
        .toList();

    double? detectedCredits;
    double? detectedGp;
    double? detectedMarks;
    int firstTrailingMetricStart = working.length;

    final trailingCandidates = <({double val, bool hasDecimal, int start})>[];

    for (final m in numberMatches) {
      final raw = m.group(0)!;
      final val = double.tryParse(raw);
      if (val == null) continue;
      final isTitleDigit =
          !raw.contains('.') &&
          val <= 4 &&
          m.start < (working.length * 0.45) &&
          numberMatches.length > 1;
      if (isTitleDigit) continue;

      trailingCandidates.add((
        val: val,
        hasDecimal: raw.contains('.'),
        start: m.start,
      ));
    }

    // Identify total marks: on multi-column marksheets (Midterm, Final, Quiz, Total),
    // the TOTAL is the LARGEST plausible score in [maxGpa+1 .. 100], preferring rightmost ties.
    double? bestMark;
    for (final cand in trailingCandidates) {
      if (cand.val > scale.maxGpa && cand.val <= 100.0 && cand.val >= 20.0) {
        if (bestMark == null || cand.val >= bestMark) {
          bestMark = cand.val;
        }
        if (cand.start < firstTrailingMetricStart) {
          firstTrailingMetricStart = cand.start;
        }
      }
    }
    detectedMarks = bestMark;

    // Identify credits and grade point from remaining trailing numbers <= maxGpa.
    final smallNums = trailingCandidates
        .where((c) => c.val >= 0.0 && c.val <= scale.maxGpa)
        .toList();

    for (final cand in smallNums) {
      if (cand.start < firstTrailingMetricStart) {
        firstTrailingMetricStart = cand.start;
      }
    }

    // Prefer the RIGHTMOST valid GP value (when there are both Credits and GP).
    if (smallNums.isNotEmpty) {
      final lastSmall = smallNums.last;
      if (smallNums.length >= 2) {
        detectedCredits = _normalizeCreditCandidate(smallNums.first.val);
        detectedGp = lastSmall.val;
      } else {
        final only = lastSmall.val;
        final matchesCreditPattern =
            only == 0.75 ||
            only == 1.0 ||
            only == 1.5 ||
            only == 2.0 ||
            only == 3.0 ||
            only == 4.0;
        if (detectedLetter != null && matchesCreditPattern && !lastSmall.hasDecimal) {
          detectedCredits = only;
        } else if (detectedLetter == null && lastSmall.hasDecimal) {
          detectedGp = only;
        } else if (matchesCreditPattern) {
          detectedCredits = only;
        } else {
          detectedGp = only;
        }
      }
    }

    var titlePart = working
        .substring(0, firstTrailingMetricStart.clamp(0, working.length))
        .replaceAll(RegExp(r'^[-:|.\s]+|[-:|.\s]+$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (titlePart.length < 3) {
      titlePart = _inferTitleFromCode(courseCode);
      uncertain.add('course_title');
    }

    // 3. Resolve GradeBand in priority order: Letter -> Marks -> Grade Point.
    // Never silently drop a valid course row whose grade was blurry!
    GradeBand? band;
    if (detectedLetter != null) {
      band = scale.findByLetter(detectedLetter);
    }
    if (band == null && detectedMarks != null) {
      band = scale.findByMarks(detectedMarks);
      uncertain.add('letter_grade');
    }
    if (band == null && detectedGp != null) {
      band = _closestBandByGradePoint(scale, detectedGp);
      uncertain.add('letter_grade');
    }

    if (band == null) {
      // Only emit if there's a real course title (not noise).
      if (titlePart.length < 4 || !RegExp(r'[A-Za-z]{3,}').hasMatch(titlePart)) {
        return null;
      }
      band = scale.bands.last;
      uncertain.addAll(const ['letter_grade', 'grade_point']);
    }

    final credits = detectedCredits ?? 3.0;
    if (detectedCredits == null) {
      uncertain.add('credits');
    }

    // Cross-validate explicit GP vs resolved letter grade band.
    if (detectedGp != null && (detectedGp - band.gradePoint).abs() > 0.30) {
      uncertain.add('grade_point');
    }

    var confidence = 0.95;
    confidence -= uncertain.toSet().length * 0.14;
    if (detectedMarks != null && detectedLetter != null) {
      confidence += 0.03;
    }

    return ExtractedCourseDraft(
      id: 'ocr_row_${rowIndex}_$courseCode',
      courseCode: courseCode,
      courseTitle: titlePart,
      subjectDomain: classifySubjectDomain(courseCode, titlePart),
      credits: credits,
      letterGrade: band.letter,
      gradePoint: band.gradePoint,
      marksObtained: detectedMarks,
      confidence: confidence.clamp(0.40, 0.98),
      uncertainFields: uncertain.toSet().toList(),
    );
  }

  static double _normalizeCreditCandidate(double raw) {
    if (raw == 0.75 || raw == 1.5 || raw == 2.0 || raw == 3.0 || raw == 4.0) {
      return raw;
    }
    if (raw >= 0.5 && raw <= 6.0) {
      return (raw * 2).round() / 2.0;
    }
    return 3.0;
  }

  static ExtractedCourseDraft? _tryParseCodelessLine({
    required String line,
    required GradingScale scale,
    required int rowIndex,
  }) {
    final letterMatches = _letterGradeTokenRegex.allMatches(line).toList();
    if (letterMatches.isEmpty) return null;

    final lastMatch = letterMatches.last;
    final letter = lastMatch.group(1)!;
    final band = scale.findByLetter(letter);
    if (band == null) return null;

    // Grade must appear on the right side of a real subject title.
    if (lastMatch.start < 6 || lastMatch.start < line.length * 0.38) {
      return null;
    }

    final beforeGrade = line.substring(0, lastMatch.start);
    final nums = RegExp(r'\b\d{1,3}(?:\.\d{1,2})?\b')
        .allMatches(beforeGrade)
        .map((m) => double.tryParse(m.group(0)!))
        .whereType<double>()
        .toList();

    double? marks;
    for (final v in nums) {
      if (v > scale.maxGpa && v <= 100.0 && v >= 20.0) {
        if (marks == null || v >= marks) marks = v;
      }
    }

    final titleCandidate = beforeGrade
        .replaceAll(RegExp(r'\b\d{1,3}(?:\.\d{1,2})?\b'), '')
        .replaceAll(RegExp(r'[-:|()%.\s]+$'), '')
        .replaceAll(RegExp(r'^\s*[-:|()%.\d]+\s*'), '')
        .trim();

    if (titleCandidate.length < 5 ||
        !RegExp(r'[A-Za-z]{3,}').hasMatch(titleCandidate)) {
      return null;
    }

    final autoCode = 'SUB-${rowIndex.toString().padLeft(2, '0')}';
    return ExtractedCourseDraft(
      id: 'ocr_codeless_$rowIndex',
      courseCode: autoCode,
      courseTitle: titleCandidate,
      subjectDomain: classifySubjectDomain(autoCode, titleCandidate),
      credits: 3.0,
      letterGrade: band.letter,
      gradePoint: band.gradePoint,
      marksObtained: marks,
      confidence: 0.72,
      uncertainFields: const ['course_code', 'credits'],
    );
  }

  static GradeBand? _closestBandByGradePoint(GradingScale scale, double gp) {
    GradeBand? best;
    var bestDiff = 999.0;
    for (final band in scale.bands) {
      final diff = (band.gradePoint - gp).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        best = band;
      }
    }
    return bestDiff <= 0.35 ? best : null;
  }

  static String _inferTitleFromCode(String code) {
    if (code.startsWith('CSE') || code.startsWith('CS')) {
      return 'Computer Science Course ($code)';
    }
    if (code.startsWith('MAT')) return 'Mathematics Course ($code)';
    if (code.startsWith('EEE')) return 'Electrical Engineering Course ($code)';
    if (code.startsWith('SWE')) return 'Software Engineering Course ($code)';
    return 'Academic Course ($code)';
  }

  /// Classifies course code + title into canonical subject domains for ML & Tech Stack scoring.
  static String classifySubjectDomain(String code, String title) {
    final text = '${code.toLowerCase()} ${title.toLowerCase()}';
    if (text.contains('data structure')) return 'data_structures';
    if (text.contains('algorithm') || text.contains('competitive')) {
      return 'algorithms';
    }
    if (text.contains('artificial intelligence') ||
        text.contains('machine learning') ||
        text.contains('neural') ||
        text.contains('deep learning') ||
        text.contains('data mining') ||
        text.contains('pattern recognition') ||
        text.contains('nlp')) {
      return 'ai_ml';
    }
    if (text.contains('database') ||
        text.contains('sql') ||
        text.contains('dbms')) {
      return 'databases';
    }
    if (text.contains('network') || text.contains('communication')) {
      return 'computer_networks';
    }
    if (text.contains('cloud') ||
        text.contains('devops') ||
        text.contains('distributed') ||
        text.contains('operating system')) {
      return 'cloud_devops';
    }
    if (text.contains('security') ||
        text.contains('cyber') ||
        text.contains('cryptography')) {
      return 'security';
    }
    if (text.contains('ui') ||
        text.contains('ux') ||
        text.contains('human computer') ||
        text.contains('hci') ||
        text.contains('graphics') ||
        text.contains('multimedia')) {
      return 'design';
    }
    if (text.contains('statistics') || text.contains('probability')) {
      return 'statistics';
    }
    if (text.contains('math') ||
        text.contains('calculus') ||
        text.contains('linear algebra') ||
        text.contains('discrete')) {
      return 'mathematics';
    }
    if (text.contains('software') ||
        text.contains('architecture') ||
        text.contains('system analysis') ||
        text.contains('testing') ||
        text.contains('quality')) {
      return 'software_engineering';
    }
    if (text.contains('programming') ||
        text.contains('object oriented') ||
        text.contains('oop') ||
        text.contains('mobile') ||
        text.contains('web') ||
        text.contains('flutter') ||
        text.contains('java') ||
        text.contains('python')) {
      return 'programming';
    }
    return 'general';
  }
}
