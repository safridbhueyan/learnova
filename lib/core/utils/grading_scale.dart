/// Configurable per-university grading system engine (Section 7).
///
/// Prevents hardcoded assumptions about grading scales (4.00 UGC, 4.00 US +/-,
/// 5.00, or 10.00 CGPA scales) and normalizes GPAs into `[0.0, 1.0]` for
/// cross-university ML recommendation parity.
class GradeBand {
  final String letter;
  final double gradePoint;
  final double minMarks;
  final double maxMarks;
  final bool isPassing;

  const GradeBand({
    required this.letter,
    required this.gradePoint,
    required this.minMarks,
    required this.maxMarks,
    this.isPassing = true,
  });

  factory GradeBand.fromJson(Map<String, dynamic> json) {
    final gp = (json['grade_point'] as num).toDouble();
    return GradeBand(
      letter: (json['letter'] as String).trim(),
      gradePoint: gp,
      minMarks: (json['min_marks'] as num?)?.toDouble() ?? 0.0,
      maxMarks: (json['max_marks'] as num?)?.toDouble() ?? 100.0,
      isPassing: json['is_passing'] as bool? ?? (gp > 0.0),
    );
  }

  Map<String, dynamic> toJson() => {
    'letter': letter,
    'grade_point': gradePoint,
    'min_marks': minMarks,
    'max_marks': maxMarks,
    'is_passing': isPassing,
  };
}

class GradingScale {
  final String id;
  final String name;
  final double maxGpa;
  final double minPassingGpa;
  final List<GradeBand> bands;

  const GradingScale({
    required this.id,
    required this.name,
    required this.maxGpa,
    required this.minPassingGpa,
    required this.bands,
  });

  /// Standard Bangladesh UGC 4.00 grading scale used across most public and
  /// private universities (A+ = 4.00 down to D = 2.00, F = 0.00).
  static const GradingScale ugcStandard4 = GradingScale(
    id: 'ugc_4_00',
    name: 'UGC Standard 4.00 Scale',
    maxGpa: 4.00,
    minPassingGpa: 2.00,
    bands: [
      GradeBand(letter: 'A+', gradePoint: 4.00, minMarks: 80, maxMarks: 100),
      GradeBand(letter: 'A', gradePoint: 3.75, minMarks: 75, maxMarks: 79.99),
      GradeBand(letter: 'A-', gradePoint: 3.50, minMarks: 70, maxMarks: 74.99),
      GradeBand(letter: 'B+', gradePoint: 3.25, minMarks: 65, maxMarks: 69.99),
      GradeBand(letter: 'B', gradePoint: 3.00, minMarks: 60, maxMarks: 64.99),
      GradeBand(letter: 'B-', gradePoint: 2.75, minMarks: 55, maxMarks: 59.99),
      GradeBand(letter: 'C+', gradePoint: 2.50, minMarks: 50, maxMarks: 54.99),
      GradeBand(letter: 'C', gradePoint: 2.25, minMarks: 45, maxMarks: 49.99),
      GradeBand(letter: 'D', gradePoint: 2.00, minMarks: 40, maxMarks: 44.99),
      GradeBand(
        letter: 'F',
        gradePoint: 0.00,
        minMarks: 0,
        maxMarks: 39.99,
        isPassing: false,
      ),
    ],
  );

  /// North American 4.00 +/- scale (NSU / BRACU / US universities variant).
  static const GradingScale northAmerican4 = GradingScale(
    id: 'na_4_00',
    name: 'North American 4.00 Scale',
    maxGpa: 4.00,
    minPassingGpa: 1.00,
    bands: [
      GradeBand(letter: 'A', gradePoint: 4.00, minMarks: 93, maxMarks: 100),
      GradeBand(letter: 'A-', gradePoint: 3.70, minMarks: 90, maxMarks: 92.99),
      GradeBand(letter: 'B+', gradePoint: 3.30, minMarks: 87, maxMarks: 89.99),
      GradeBand(letter: 'B', gradePoint: 3.00, minMarks: 83, maxMarks: 86.99),
      GradeBand(letter: 'B-', gradePoint: 2.70, minMarks: 80, maxMarks: 82.99),
      GradeBand(letter: 'C+', gradePoint: 2.30, minMarks: 77, maxMarks: 79.99),
      GradeBand(letter: 'C', gradePoint: 2.00, minMarks: 73, maxMarks: 76.99),
      GradeBand(letter: 'C-', gradePoint: 1.70, minMarks: 70, maxMarks: 72.99),
      GradeBand(letter: 'D+', gradePoint: 1.30, minMarks: 67, maxMarks: 69.99),
      GradeBand(letter: 'D', gradePoint: 1.00, minMarks: 60, maxMarks: 66.99),
      GradeBand(
        letter: 'F',
        gradePoint: 0.00,
        minMarks: 0,
        maxMarks: 59.99,
        isPassing: false,
      ),
    ],
  );

  /// 10.00 CGPA scale (common across Indian & select international universities).
  static const GradingScale tenPointScale = GradingScale(
    id: 'cgpa_10_00',
    name: '10-Point CGPA Scale',
    maxGpa: 10.00,
    minPassingGpa: 4.00,
    bands: [
      GradeBand(letter: 'O', gradePoint: 10.0, minMarks: 90, maxMarks: 100),
      GradeBand(letter: 'A+', gradePoint: 9.0, minMarks: 80, maxMarks: 89.99),
      GradeBand(letter: 'A', gradePoint: 8.0, minMarks: 70, maxMarks: 79.99),
      GradeBand(letter: 'B+', gradePoint: 7.0, minMarks: 60, maxMarks: 69.99),
      GradeBand(letter: 'B', gradePoint: 6.0, minMarks: 55, maxMarks: 59.99),
      GradeBand(letter: 'C', gradePoint: 5.0, minMarks: 50, maxMarks: 54.99),
      GradeBand(letter: 'P', gradePoint: 4.0, minMarks: 40, maxMarks: 49.99),
      GradeBand(
        letter: 'F',
        gradePoint: 0.0,
        minMarks: 0,
        maxMarks: 39.99,
        isPassing: false,
      ),
    ],
  );

  static const List<GradingScale> presets = [
    ugcStandard4,
    northAmerican4,
    tenPointScale,
  ];

  factory GradingScale.fromJson(Map<String, dynamic> json) {
    final rawBands = (json['bands'] as List<dynamic>? ?? const []);
    return GradingScale(
      id: json['id'] as String? ?? 'custom',
      name: json['name'] as String? ?? 'Custom University Scale',
      maxGpa: (json['max_gpa'] as num?)?.toDouble() ?? 4.0,
      minPassingGpa: (json['min_passing_gpa'] as num?)?.toDouble() ?? 2.0,
      bands: rawBands
          .map((item) => GradeBand.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'max_gpa': maxGpa,
    'min_passing_gpa': minPassingGpa,
    'bands': bands.map((b) => b.toJson()).toList(),
  };

  /// Looks up a [GradeBand] by letter grade (case-insensitive). Returns `null`
  /// when the letter grade is unknown so OCR/validation flags it for manual review
  /// instead of silently defaulting to 4.00.
  GradeBand? findByLetter(String rawLetter) {
    final normalized = rawLetter.trim().toUpperCase();
    for (final band in bands) {
      if (band.letter.toUpperCase() == normalized) {
        return band;
      }
    }
    return null;
  }

  /// Looks up a [GradeBand] from numeric marks (`0..100`).
  GradeBand? findByMarks(double marks) {
    final clamped = marks.clamp(0.0, 100.0);
    for (final band in bands) {
      if (clamped >= band.minMarks && clamped <= band.maxMarks) {
        return band;
      }
    }
    return bands.isEmpty ? null : bands.last;
  }

  /// Normalizes any grade point or GPA on this scale into `[0.0, 1.0]`.
  double normalizeGpa(double gpa) {
    if (maxGpa <= 0) return 0.0;
    return (gpa / maxGpa).clamp(0.0, 1.0);
  }

  /// Computes credit-weighted GPA across a list of `(credits, gradePoint)` entries.
  double calculateWeightedGpa(
    Iterable<({double credits, double gradePoint})> courses,
  ) {
    var totalCredits = 0.0;
    var weightedPoints = 0.0;
    for (final course in courses) {
      if (course.credits <= 0) continue;
      totalCredits += course.credits;
      weightedPoints += course.credits * course.gradePoint.clamp(0.0, maxGpa);
    }
    if (totalCredits <= 0) return 0.0;
    return double.parse((weightedPoints / totalCredits).toStringAsFixed(2));
  }
}
