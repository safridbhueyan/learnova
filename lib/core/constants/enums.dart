// Core platform enums aligned 1:1 with PostgreSQL enums in Supabase.

enum UserRole {
  student('student', 'Student'),
  recruiter('recruiter', 'Recruiter'),
  admin('admin', 'Administrator');

  final String dbValue;
  final String label;
  const UserRole(this.dbValue, this.label);

  static UserRole fromDb(String? value) {
    return UserRole.values.firstWhere(
      (role) => role.dbValue == value,
      orElse: () => UserRole.student,
    );
  }
}

enum RecruiterVerificationStatus {
  pending('pending', 'Pending Verification'),
  verified('verified', 'Verified'),
  rejected('rejected', 'Rejected'),
  suspended('suspended', 'Suspended');

  final String dbValue;
  final String label;
  const RecruiterVerificationStatus(this.dbValue, this.label);

  static RecruiterVerificationStatus fromDb(String? value) {
    return RecruiterVerificationStatus.values.firstWhere(
      (status) => status.dbValue == value,
      orElse: () => RecruiterVerificationStatus.pending,
    );
  }
}

/// Five-tier skill proficiency scale (Section 9).
///
/// Professional proficiency cannot be awarded solely from video completion;
/// it requires verified assessment and/or evaluated project evidence.
enum SkillProficiencyLevel {
  beginner('beginner', 'Beginner', 0, 29),
  elementary('elementary', 'Elementary', 30, 49),
  intermediate('intermediate', 'Intermediate', 50, 69),
  advanced('advanced', 'Advanced', 70, 89),
  professional('professional', 'Professional', 90, 100);

  final String dbValue;
  final String label;
  final int minScore;
  final int maxScore;

  const SkillProficiencyLevel(
    this.dbValue,
    this.label,
    this.minScore,
    this.maxScore,
  );

  static SkillProficiencyLevel fromDb(String? value) {
    return SkillProficiencyLevel.values.firstWhere(
      (level) => level.dbValue == value,
      orElse: () => SkillProficiencyLevel.beginner,
    );
  }

  /// Derives proficiency level from a 0..100 score while enforcing the rule
  /// that unverified/video-only progress caps at [SkillProficiencyLevel.advanced].
  static SkillProficiencyLevel fromScore(
    int score, {
    required bool hasVerifiedAssessmentOrProject,
  }) {
    final clamped = score.clamp(0, 100);
    if (clamped >= 90) {
      return hasVerifiedAssessmentOrProject
          ? SkillProficiencyLevel.professional
          : SkillProficiencyLevel.advanced;
    }
    if (clamped >= 70) return SkillProficiencyLevel.advanced;
    if (clamped >= 50) return SkillProficiencyLevel.intermediate;
    if (clamped >= 30) return SkillProficiencyLevel.elementary;
    return SkillProficiencyLevel.beginner;
  }
}

enum DifficultyLevel {
  beginner('beginner', 'Beginner'),
  intermediate('intermediate', 'Intermediate'),
  advanced('advanced', 'Advanced'),
  professional('professional', 'Professional');

  final String dbValue;
  final String label;
  const DifficultyLevel(this.dbValue, this.label);

  static DifficultyLevel fromDb(String? value) {
    return DifficultyLevel.values.firstWhere(
      (level) => level.dbValue == value,
      orElse: () => DifficultyLevel.beginner,
    );
  }
}

enum OcrProcessingStatus {
  queued('queued', 'Queued'),
  processing('processing', 'Extracting Text'),
  needsReview('needs_review', 'Review Required'),
  verified('verified', 'Verified'),
  failed('failed', 'Extraction Failed');

  final String dbValue;
  final String label;
  const OcrProcessingStatus(this.dbValue, this.label);

  static OcrProcessingStatus fromDb(String? value) {
    return OcrProcessingStatus.values.firstWhere(
      (status) => status.dbValue == value,
      orElse: () => OcrProcessingStatus.queued,
    );
  }
}

enum WorkMode {
  remote('remote', 'Remote'),
  onsite('onsite', 'Onsite'),
  hybrid('hybrid', 'Hybrid');

  final String dbValue;
  final String label;
  const WorkMode(this.dbValue, this.label);

  static WorkMode fromDb(String? value) {
    return WorkMode.values.firstWhere(
      (mode) => mode.dbValue == value,
      orElse: () => WorkMode.hybrid,
    );
  }
}

enum EmploymentType {
  fullTime('full_time', 'Full-Time'),
  partTime('part_time', 'Part-Time'),
  internship('internship', 'Internship'),
  contract('contract', 'Contract'),
  freelance('freelance', 'Freelance');

  final String dbValue;
  final String label;
  const EmploymentType(this.dbValue, this.label);

  static EmploymentType fromDb(String? value) {
    return EmploymentType.values.firstWhere(
      (type) => type.dbValue == value,
      orElse: () => EmploymentType.fullTime,
    );
  }
}

enum JobPostStatus {
  draft('draft', 'Draft'),
  pendingApproval('pending_approval', 'Pending Approval'),
  published('published', 'Published'),
  closed('closed', 'Closed'),
  rejected('rejected', 'Rejected');

  final String dbValue;
  final String label;
  const JobPostStatus(this.dbValue, this.label);

  static JobPostStatus fromDb(String? value) {
    return JobPostStatus.values.firstWhere(
      (status) => status.dbValue == value,
      orElse: () => JobPostStatus.draft,
    );
  }
}

enum JobApplicationStatus {
  submitted('submitted', 'Submitted'),
  underReview('under_review', 'Under Review'),
  shortlisted('shortlisted', 'Shortlisted'),
  interviewScheduled('interview_scheduled', 'Interview Scheduled'),
  offered('offered', 'Offered'),
  hired('hired', 'Hired'),
  rejected('rejected', 'Rejected'),
  withdrawn('withdrawn', 'Withdrawn');

  final String dbValue;
  final String label;
  const JobApplicationStatus(this.dbValue, this.label);

  static JobApplicationStatus fromDb(String? value) {
    return JobApplicationStatus.values.firstWhere(
      (status) => status.dbValue == value,
      orElse: () => JobApplicationStatus.submitted,
    );
  }
}

enum NotificationCategory {
  careerRecommendation('career_recommendation', 'Career Recommendation'),
  semesterReminder('semester_reminder', 'Semester Result Reminder'),
  ocrCompleted('ocr_completed', 'OCR Scan Ready'),
  newLearningModule('new_learning_module', 'New Learning Module'),
  learningMilestone('learning_milestone', 'Learning Milestone'),
  assessmentResult('assessment_result', 'Assessment Result'),
  jobMatch('job_match', 'Matching Job Opportunity'),
  applicationUpdate('application_update', 'Application Status Update'),
  interviewInvitation('interview_invitation', 'Interview Invitation');

  final String dbValue;
  final String label;
  const NotificationCategory(this.dbValue, this.label);

  static NotificationCategory fromDb(String? value) {
    return NotificationCategory.values.firstWhere(
      (cat) => cat.dbValue == value,
      orElse: () => NotificationCategory.careerRecommendation,
    );
  }
}
