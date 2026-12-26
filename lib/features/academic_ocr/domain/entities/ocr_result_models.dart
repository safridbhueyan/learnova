import 'package:equatable/equatable.dart';
import '../../../../core/utils/grading_scale.dart';

/// Represents a single course row extracted by OCR (or edited during review)
/// before final confirmation and persistence.
class ExtractedCourseDraft extends Equatable {
  final String id;
  final String courseCode;
  final String courseTitle;
  final String subjectDomain;
  final double credits;
  final String letterGrade;
  final double gradePoint;
  final double? marksObtained;
  final double confidence;
  final List<String> uncertainFields;
  final bool isManuallyEdited;

  const ExtractedCourseDraft({
    required this.id,
    required this.courseCode,
    required this.courseTitle,
    required this.subjectDomain,
    required this.credits,
    required this.letterGrade,
    required this.gradePoint,
    this.marksObtained,
    required this.confidence,
    this.uncertainFields = const [],
    this.isManuallyEdited = false,
  });

  /// Flags uncertain OCR extractions for explicit human review (Section 7).
  bool get needsReview =>
      !isManuallyEdited && (confidence < 0.78 || uncertainFields.isNotEmpty);

  ExtractedCourseDraft copyWith({
    String? id,
    String? courseCode,
    String? courseTitle,
    String? subjectDomain,
    double? credits,
    String? letterGrade,
    double? gradePoint,
    double? marksObtained,
    bool clearMarks = false,
    double? confidence,
    List<String>? uncertainFields,
    bool? isManuallyEdited,
  }) {
    return ExtractedCourseDraft(
      id: id ?? this.id,
      courseCode: courseCode ?? this.courseCode,
      courseTitle: courseTitle ?? this.courseTitle,
      subjectDomain: subjectDomain ?? this.subjectDomain,
      credits: credits ?? this.credits,
      letterGrade: letterGrade ?? this.letterGrade,
      gradePoint: gradePoint ?? this.gradePoint,
      marksObtained: clearMarks ? null : (marksObtained ?? this.marksObtained),
      confidence: confidence ?? this.confidence,
      uncertainFields: uncertainFields ?? this.uncertainFields,
      isManuallyEdited: isManuallyEdited ?? this.isManuallyEdited,
    );
  }

  Map<String, dynamic> toStructuredJson() => {
    'course_code': courseCode,
    'course_name': courseTitle,
    'subject_domain': subjectDomain,
    'credit': credits,
    'grade': letterGrade,
    'grade_point': gradePoint,
    if (marksObtained != null) 'marks_obtained': marksObtained,
    'confidence': double.parse(confidence.toStringAsFixed(3)),
    'manually_verified': isManuallyEdited || !needsReview,
  };

  @override
  List<Object?> get props => [
    id,
    courseCode,
    courseTitle,
    subjectDomain,
    credits,
    letterGrade,
    gradePoint,
    marksObtained,
    confidence,
    uncertainFields,
    isManuallyEdited,
  ];
}

/// Complete structured output from an image or PDF transcript OCR pass.
class OcrTranscriptExtraction extends Equatable {
  final String originalFilePath;
  final String? croppedImagePath;
  final String mimeType;
  final String rawText;
  final String? detectedUniversity;
  final String? detectedSemesterLabel;
  final String mappedSemesterSlot;
  final double? detectedGpa;
  final String gradingScaleId;
  final List<ExtractedCourseDraft> courses;
  final double overallConfidence;
  final int processingTimeMs;

  const OcrTranscriptExtraction({
    required this.originalFilePath,
    this.croppedImagePath,
    required this.mimeType,
    required this.rawText,
    this.detectedUniversity,
    this.detectedSemesterLabel,
    required this.mappedSemesterSlot,
    this.detectedGpa,
    required this.gradingScaleId,
    required this.courses,
    required this.overallConfidence,
    required this.processingTimeMs,
  });

  double calculateVerifiedGpa(GradingScale scale) {
    if (courses.isEmpty) return detectedGpa ?? 0.0;
    return scale.calculateWeightedGpa(
      courses.map((c) => (credits: c.credits, gradePoint: c.gradePoint)),
    );
  }

  double get totalCredits =>
      courses.fold<double>(0.0, (sum, item) => sum + item.credits);

  int get uncertainCourseCount => courses.where((c) => c.needsReview).length;

  /// Produces Section 7's canonical structured JSON payload for Supabase `ocr_extractions`.
  Map<String, dynamic> toStructuredJson(GradingScale scale) => {
    'university': detectedUniversity,
    'semester': detectedSemesterLabel ?? mappedSemesterSlot,
    'semester_slot': mappedSemesterSlot,
    'grading_scale_id': scale.id,
    'courses': courses.map((c) => c.toStructuredJson()).toList(),
    'semester_gpa': calculateVerifiedGpa(scale),
    'total_credits': totalCredits,
    'overall_confidence': double.parse(overallConfidence.toStringAsFixed(3)),
  };

  OcrTranscriptExtraction copyWith({
    String? detectedUniversity,
    String? detectedSemesterLabel,
    String? mappedSemesterSlot,
    String? gradingScaleId,
    List<ExtractedCourseDraft>? courses,
    double? overallConfidence,
  }) {
    return OcrTranscriptExtraction(
      originalFilePath: originalFilePath,
      croppedImagePath: croppedImagePath,
      mimeType: mimeType,
      rawText: rawText,
      detectedUniversity: detectedUniversity ?? this.detectedUniversity,
      detectedSemesterLabel:
          detectedSemesterLabel ?? this.detectedSemesterLabel,
      mappedSemesterSlot: mappedSemesterSlot ?? this.mappedSemesterSlot,
      detectedGpa: detectedGpa,
      gradingScaleId: gradingScaleId ?? this.gradingScaleId,
      courses: courses ?? this.courses,
      overallConfidence: overallConfidence ?? this.overallConfidence,
      processingTimeMs: processingTimeMs,
    );
  }

  @override
  List<Object?> get props => [
    originalFilePath,
    croppedImagePath,
    mimeType,
    rawText,
    detectedUniversity,
    detectedSemesterLabel,
    mappedSemesterSlot,
    detectedGpa,
    gradingScaleId,
    courses,
    overallConfidence,
    processingTimeMs,
  ];
}
