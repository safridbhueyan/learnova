import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../src/core/models/job_match_model.dart';
import '../../../src/features/screens/learning_resources/provider/learning_resources_provider.dart';
import '../../../src/features/screens/student_profile/provider/student_profile_provider.dart';
import '../../learning/application/skill_roadmap_lock_provider.dart';

enum ApplicationStage {
  applied('Applied'),
  reviewing('Under Review'),
  shortlisted('Shortlisted'),
  interview('Interview Scheduled'),
  offer('Offer Extended'),
  rejected('Rejected');

  final String label;
  const ApplicationStage(this.label);
}

class JobApplicationRecord {
  final String id;
  final String jobId;
  final String jobTitle;
  final String company;
  final String candidateName;
  final String candidateEmail;
  final String candidateUniversity;
  final double candidateCgpa;
  final String candidateTrack;
  final List<String> candidateSkills;
  final int matchScore;
  final String coverLetter;
  final String portfolioUrl;
  final String cvFileName;
  final ApplicationStage stage;
  final DateTime appliedAt;
  final String? interviewSchedule;
  final String? interviewLink;
  final String? recruiterNote;

  const JobApplicationRecord({
    required this.id,
    required this.jobId,
    required this.jobTitle,
    required this.company,
    required this.candidateName,
    required this.candidateEmail,
    required this.candidateUniversity,
    required this.candidateCgpa,
    required this.candidateTrack,
    required this.candidateSkills,
    required this.matchScore,
    required this.coverLetter,
    required this.portfolioUrl,
    required this.cvFileName,
    required this.stage,
    required this.appliedAt,
    this.interviewSchedule,
    this.interviewLink,
    this.recruiterNote,
  });

  JobApplicationRecord copyWith({
    ApplicationStage? stage,
    String? interviewSchedule,
    String? interviewLink,
    String? recruiterNote,
  }) {
    return JobApplicationRecord(
      id: id,
      jobId: jobId,
      jobTitle: jobTitle,
      company: company,
      candidateName: candidateName,
      candidateEmail: candidateEmail,
      candidateUniversity: candidateUniversity,
      candidateCgpa: candidateCgpa,
      candidateTrack: candidateTrack,
      candidateSkills: candidateSkills,
      matchScore: matchScore,
      coverLetter: coverLetter,
      portfolioUrl: portfolioUrl,
      cvFileName: cvFileName,
      stage: stage ?? this.stage,
      appliedAt: appliedAt,
      interviewSchedule: interviewSchedule ?? this.interviewSchedule,
      interviewLink: interviewLink ?? this.interviewLink,
      recruiterNote: recruiterNote ?? this.recruiterNote,
    );
  }
}

class RecruiterCompanyProfile {
  final String companyName;
  final String industry;
  final String headquarters;
  final String website;
  final String bio;
  final String? logoPath;
  final bool verifiedOverride;

  const RecruiterCompanyProfile({
    this.companyName = 'TechNova Solutions Ltd.',
    this.industry = 'AI & Cloud Software Engineering',
    this.headquarters = 'Dhaka, Bangladesh (Hybrid)',
    this.website = 'https://technova.dev',
    this.bio =
        'High-growth product engineering studio hiring top university CSE talent across Mobile, Backend, AI/ML, and UI/UX.',
    this.logoPath,
    this.verifiedOverride = false,
  });

  RecruiterCompanyProfile copyWith({
    String? companyName,
    String? industry,
    String? headquarters,
    String? website,
    String? bio,
    String? logoPath,
    bool clearLogo = false,
    bool? verifiedOverride,
  }) {
    return RecruiterCompanyProfile(
      companyName: companyName ?? this.companyName,
      industry: industry ?? this.industry,
      headquarters: headquarters ?? this.headquarters,
      website: website ?? this.website,
      bio: bio ?? this.bio,
      logoPath: clearLogo ? null : (logoPath ?? this.logoPath),
      verifiedOverride: verifiedOverride ?? this.verifiedOverride,
    );
  }
}

class TalentCandidateProfile {
  final String id;
  final String fullName;
  final String university;
  final String semester;
  final double cgpa;
  final String primaryTrack;
  final int roadmapCompleted;
  final int roadmapTotal;
  final int readinessScore;
  final List<String> verifiedSkills;
  final String portfolioUrl;
  final bool invited;

  const TalentCandidateProfile({
    required this.id,
    required this.fullName,
    required this.university,
    required this.semester,
    required this.cgpa,
    required this.primaryTrack,
    required this.roadmapCompleted,
    required this.roadmapTotal,
    required this.readinessScore,
    required this.verifiedSkills,
    required this.portfolioUrl,
    this.invited = false,
  });

  TalentCandidateProfile copyWith({bool? invited}) {
    return TalentCandidateProfile(
      id: id,
      fullName: fullName,
      university: university,
      semester: semester,
      cgpa: cgpa,
      primaryTrack: primaryTrack,
      roadmapCompleted: roadmapCompleted,
      roadmapTotal: roadmapTotal,
      readinessScore: readinessScore,
      verifiedSkills: verifiedSkills,
      portfolioUrl: portfolioUrl,
      invited: invited ?? this.invited,
    );
  }
}

class JobEcosystemState {
  final List<JobMatchModel> jobs;
  final Set<String> savedJobIds;
  final List<JobApplicationRecord> applications;
  final RecruiterCompanyProfile companyProfile;
  final List<TalentCandidateProfile> talentPool;

  const JobEcosystemState({
    required this.jobs,
    this.savedJobIds = const {},
    this.applications = const [],
    this.companyProfile = const RecruiterCompanyProfile(),
    this.talentPool = const [],
  });

  bool isSaved(String jobId) => savedJobIds.contains(jobId);

  JobApplicationRecord? applicationForJob(String jobId, String studentEmail) {
    for (final app in applications) {
      if (app.jobId == jobId &&
          app.candidateEmail.toLowerCase() == studentEmail.toLowerCase()) {
        return app;
      }
    }
    return null;
  }

  JobEcosystemState copyWith({
    List<JobMatchModel>? jobs,
    Set<String>? savedJobIds,
    List<JobApplicationRecord>? applications,
    RecruiterCompanyProfile? companyProfile,
    List<TalentCandidateProfile>? talentPool,
  }) {
    return JobEcosystemState(
      jobs: jobs ?? this.jobs,
      savedJobIds: savedJobIds ?? this.savedJobIds,
      applications: applications ?? this.applications,
      companyProfile: companyProfile ?? this.companyProfile,
      talentPool: talentPool ?? this.talentPool,
    );
  }
}

class JobEcosystemNotifier extends Notifier<JobEcosystemState> {
  @override
  JobEcosystemState build() {
    return JobEcosystemState(
      jobs: _seedJobs,
      savedJobIds: const {'job_02'},
      applications: _seedApplications,
      companyProfile: const RecruiterCompanyProfile(),
      talentPool: _seedTalentPool,
    );
  }

  /// Dynamically scores a job against the current student's profile & roadmap.
  JobMatchModel scoreJobForStudent(
    JobMatchModel raw, {
    required String studentTrack,
    required double cgpa,
    required int completedRoadmapSteps,
  }) {
    final studentStack = LearningResourcesNotifier.mapCareerTrackToStack(
      studentTrack,
    );
    final studentSkillSet = _inferredStudentSkills(
      studentStack,
      completedRoadmapSteps,
    );

    final matching = <String>[];
    final missing = <String>[];

    for (final req in raw.requiredSkills) {
      final reqLower = req.toLowerCase();
      final hasMatch = studentSkillSet.any(
        (s) => reqLower.contains(s) || s.contains(reqLower),
      );
      if (hasMatch) {
        matching.add(req);
      } else {
        missing.add(req);
      }
    }

    final skillRatio = raw.requiredSkills.isEmpty
        ? 0.75
        : matching.length / raw.requiredSkills.length;
    final trackBonus =
        raw.careerTrack.toLowerCase() == studentStack.toLowerCase() ? 18 : 4;
    final cgpaBonus = cgpa >= 3.5 ? 10 : (cgpa >= 3.0 ? 6 : 3);
    final roadmapBonus = (completedRoadmapSteps * 3).clamp(0, 12);

    final score = ((skillRatio * 60) + trackBonus + cgpaBonus + roadmapBonus)
        .round()
        .clamp(42, 98);

    final note = missing.isEmpty
        ? 'Outstanding $score% match! Your $studentStack profile covers all ${raw.requiredSkills.length} required skills.'
        : 'Strong $score% compatibility (${matching.length}/${raw.requiredSkills.length} skills matched). Upskilling in ${missing.take(2).join(' & ')} will push you above 92%.';

    return raw.copyWith(
      matchPercentage: score,
      matchingSkills: matching,
      missingSkills: missing,
      aiMatchingNote: note,
    );
  }

  Set<String> _inferredStudentSkills(String stack, int completedSteps) {
    final base = <String>{'git', 'problem solving', 'oop', 'sql'};
    switch (stack) {
      case 'Flutter':
        base.addAll(['flutter', 'dart', 'riverpod', 'firebase', 'ui', 'state management']);
        if (completedSteps >= 2) base.addAll(['supabase', 'rest api', 'clean architecture']);
        if (completedSteps >= 4) base.addAll(['animations', 'ci/cd', 'testing']);
      case 'Backend':
        base.addAll(['node.js', 'express', 'postgresql', 'rest api', 'docker']);
        if (completedSteps >= 2) base.addAll(['nestjs', 'typescript', 'jwt', 'redis']);
        if (completedSteps >= 4) base.addAll(['golang', 'microservices', 'ci/cd']);
      case 'Frontend':
        base.addAll(['react', 'javascript', 'html', 'css', 'tailwind']);
        if (completedSteps >= 2) base.addAll(['next.js', 'typescript', 'supabase', 'responsive']);
      case 'Machine Learning':
      case 'Data Science':
        base.addAll(['python', 'pandas', 'numpy', 'scikit-learn', 'statistics']);
        if (completedSteps >= 2) base.addAll(['pytorch', 'xgboost', 'fastapi', 'mlops']);
      case 'UI/UX':
        base.addAll(['figma', 'wireframing', 'ui/ux', 'design systems', 'prototyping']);
        if (completedSteps >= 2) base.addAll(['color theory', 'grid systems', 'user research']);
      case 'CP':
      case 'Algorithms':
        base.addAll(['c++', 'python', 'algorithms', 'data structures', 'dynamic programming']);
      default:
        base.addAll(['flutter', 'dart', 'python', 'rest api']);
    }
    return base;
  }

  void toggleSaveJob(String jobId) {
    final updated = {...state.savedJobIds};
    if (updated.contains(jobId)) {
      updated.remove(jobId);
    } else {
      updated.add(jobId);
    }
    state = state.copyWith(savedJobIds: updated);
  }

  void submitApplication({
    required JobMatchModel job,
    required String candidateName,
    required String candidateEmail,
    required String university,
    required double cgpa,
    required String track,
    required String coverLetter,
    required String portfolioUrl,
    required String cvFileName,
  }) {
    final existing = state.applicationForJob(job.id, candidateEmail);
    if (existing != null) return;

    final record = JobApplicationRecord(
      id: 'app_${DateTime.now().millisecondsSinceEpoch}',
      jobId: job.id,
      jobTitle: job.title,
      company: job.company,
      candidateName: candidateName,
      candidateEmail: candidateEmail,
      candidateUniversity: university,
      candidateCgpa: cgpa,
      candidateTrack: track,
      candidateSkills: job.matchingSkills,
      matchScore: job.matchPercentage,
      coverLetter: coverLetter,
      portfolioUrl: portfolioUrl,
      cvFileName: cvFileName,
      stage: ApplicationStage.applied,
      appliedAt: DateTime.now(),
    );

    state = state.copyWith(applications: [record, ...state.applications]);
  }

  /// Recruiter posts a new job that immediately goes live in the Student Marketplace.
  void publishRecruiterJob({
    required String title,
    required String location,
    required String type,
    required String workMode,
    required String careerTrack,
    required String experienceLevel,
    required String salaryRange,
    required String deadline,
    required String description,
    required List<String> requiredSkills,
    String? companyLogoUrl,
    String? bannerImagePath,
  }) {
    final resolvedLogo = (companyLogoUrl != null && companyLogoUrl.isNotEmpty)
        ? companyLogoUrl
        : state.companyProfile.logoPath;
    final newJob = JobMatchModel(
      id: 'job_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      company: state.companyProfile.companyName,
      companyLogoUrl: resolvedLogo,
      bannerImagePath: bannerImagePath,
      location: location.trim(),
      type: type,
      workMode: workMode,
      careerTrack: careerTrack,
      experienceLevel: experienceLevel,
      matchPercentage: 85,
      salaryRange: salaryRange.trim(),
      deadline: deadline.trim().isEmpty ? 'Open until filled' : deadline.trim(),
      description: description.trim(),
      requiredSkills: requiredSkills.isEmpty
          ? const ['Git', 'Problem Solving']
          : requiredSkills,
      matchingSkills: const [],
      missingSkills: const [],
      aiMatchingNote: 'Newly published by ${state.companyProfile.companyName}.',
      isActive: true,
      isPostedByRecruiter: true,
      postedAt: DateTime.now(),
    );
    state = state.copyWith(jobs: [newJob, ...state.jobs]);
  }

  void toggleJobActiveStatus(String jobId) {
    final updated = state.jobs
        .map((j) => j.id == jobId ? j.copyWith(isActive: !j.isActive) : j)
        .toList();
    state = state.copyWith(jobs: updated);
  }

  void deleteJob(String jobId) {
    state = state.copyWith(
      jobs: state.jobs.where((j) => j.id != jobId).toList(),
    );
  }

  void updateApplicationStage({
    required String applicationId,
    required ApplicationStage stage,
    String? interviewSchedule,
    String? interviewLink,
    String? recruiterNote,
  }) {
    final updated = state.applications.map((app) {
      if (app.id == applicationId) {
        return app.copyWith(
          stage: stage,
          interviewSchedule: interviewSchedule,
          interviewLink: interviewLink,
          recruiterNote: recruiterNote,
        );
      }
      return app;
    }).toList();
    state = state.copyWith(applications: updated);
  }

  void updateCompanyProfile(RecruiterCompanyProfile profile) {
    final updatedJobs = profile.logoPath != null
        ? state.jobs
              .map(
                (j) => j.isPostedByRecruiter &&
                        j.company == state.companyProfile.companyName
                    ? j.copyWith(
                        company: profile.companyName,
                        companyLogoUrl: profile.logoPath,
                      )
                    : j,
              )
              .toList()
        : state.jobs;
    state = state.copyWith(companyProfile: profile, jobs: updatedJobs);
  }

  void inviteTalentCandidate(String candidateId) {
    final updated = state.talentPool
        .map((c) => c.id == candidateId ? c.copyWith(invited: true) : c)
        .toList();
    state = state.copyWith(talentPool: updated);
  }

  static final List<JobMatchModel> _seedJobs = [
    const JobMatchModel(
      id: 'job_01',
      title: 'Junior Flutter Developer',
      company: 'TechNova Solutions Ltd.',
      companyLogoUrl: 'https://ui-avatars.com/api/?name=Tech+Nova&background=4F46E5&color=fff&bold=true&size=128',
      location: 'Dhaka',
      type: 'Full-Time',
      workMode: 'Hybrid',
      careerTrack: 'Flutter',
      experienceLevel: 'Junior (0-2 yrs)',
      matchPercentage: 89,
      salaryRange: '\$700 - \$1,100 / mo',
      deadline: '30 Jan 2027',
      description:
          'Build production iOS & Android apps with Flutter, Riverpod, Clean Architecture, and Supabase realtime backends.',
      requiredSkills: ['Flutter', 'Dart', 'Riverpod', 'Supabase', 'REST API', 'Git'],
      matchingSkills: ['Flutter', 'Dart', 'Riverpod', 'Git'],
      missingSkills: ['Supabase', 'REST API'],
      aiMatchingNote: 'High compatibility with your mobile engineering track.',
      isPostedByRecruiter: true,
    ),
    const JobMatchModel(
      id: 'job_02',
      title: 'Backend Engineer Intern (Node / NestJS)',
      company: 'CloudScale Systems',
      companyLogoUrl: 'https://ui-avatars.com/api/?name=Cloud+Scale&background=0284C7&color=fff&bold=true&size=128',
      location: 'Remote (Global)',
      type: 'Internship',
      workMode: 'Remote',
      careerTrack: 'Backend',
      experienceLevel: 'Intern / Final Year',
      matchPercentage: 92,
      salaryRange: '\$450 - \$650 / mo',
      deadline: '15 Feb 2027',
      description:
          'Architect high-throughput REST APIs using NestJS, PostgreSQL, Docker, and automated CI/CD pipelines.',
      requiredSkills: ['Node.js', 'NestJS', 'PostgreSQL', 'Docker', 'REST API', 'Git'],
      matchingSkills: ['Node.js', 'PostgreSQL', 'Git'],
      missingSkills: ['NestJS', 'Docker'],
      aiMatchingNote: 'Ideal internship for students completing the Backend playlist.',
      isPostedByRecruiter: true,
    ),
    const JobMatchModel(
      id: 'job_03',
      title: 'Associate AI / ML Engineer',
      company: 'DeepPulse Analytics',
      companyLogoUrl: 'https://ui-avatars.com/api/?name=Deep+Pulse&background=7C3AED&color=fff&bold=true&size=128',
      location: 'Dhaka / Remote',
      type: 'Full-Time',
      workMode: 'Hybrid',
      careerTrack: 'Machine Learning',
      experienceLevel: 'Entry / Junior',
      matchPercentage: 84,
      salaryRange: '\$900 - \$1,400 / mo',
      deadline: '20 Feb 2027',
      description:
          'Train and serve explainable recommendation models using Python, Scikit-learn, XGBoost, and FastAPI.',
      requiredSkills: ['Python', 'Scikit-learn', 'Pandas', 'FastAPI', 'SQL', 'Statistics'],
      matchingSkills: ['Python', 'SQL'],
      missingSkills: ['FastAPI', 'Scikit-learn'],
      aiMatchingNote: 'Great fit for students with strong Math & AI academic records.',
    ),
    const JobMatchModel(
      id: 'job_04',
      title: 'Product UI/UX Designer',
      company: 'PixelCraft Studio',
      companyLogoUrl: 'https://ui-avatars.com/api/?name=Pixel+Craft&background=EC4899&color=fff&bold=true&size=128',
      location: 'Remote',
      type: 'Full-Time',
      workMode: 'Remote',
      careerTrack: 'UI/UX',
      experienceLevel: 'Entry / Junior',
      matchPercentage: 86,
      salaryRange: '\$650 - \$950 / mo',
      deadline: '10 Feb 2027',
      description:
          'Design modern mobile & web design systems in Figma with responsive 8pt grids, prototypes, and usability testing.',
      requiredSkills: ['Figma', 'UI/UX', 'Wireframing', 'Design Systems', 'Prototyping'],
      matchingSkills: ['Figma', 'UI/UX'],
      missingSkills: ['Design Systems'],
      aiMatchingNote: 'Portfolio-first role with strong mentorship.',
    ),
    const JobMatchModel(
      id: 'job_05',
      title: 'Frontend Next.js Engineer',
      company: 'Selise Digital Platforms',
      companyLogoUrl: 'https://ui-avatars.com/api/?name=Selise+Digital&background=0D9488&color=fff&bold=true&size=128',
      location: 'Dhaka',
      type: 'Full-Time',
      workMode: 'Hybrid',
      careerTrack: 'Frontend',
      experienceLevel: 'Junior (0-2 yrs)',
      matchPercentage: 83,
      salaryRange: '\$800 - \$1,250 / mo',
      deadline: '28 Feb 2027',
      description:
          'Ship sleek, accessible web apps in React, Next.js, TailwindCSS, and Supabase Realtime.',
      requiredSkills: ['React', 'Next.js', 'TypeScript', 'Tailwind', 'Supabase', 'Git'],
      matchingSkills: ['React', 'Git'],
      missingSkills: ['Next.js', 'TypeScript'],
      aiMatchingNote: 'Fast-track interview for candidates with live deployed projects.',
    ),
    const JobMatchModel(
      id: 'job_06',
      title: 'Algorithms & Systems Software Intern',
      company: 'BrainStation 23',
      companyLogoUrl: 'https://ui-avatars.com/api/?name=Brain+Station&background=0F172A&color=10B981&bold=true&size=128',
      location: 'Dhaka',
      type: 'Internship',
      workMode: 'On-site',
      careerTrack: 'CP',
      experienceLevel: 'Intern / Final Year',
      matchPercentage: 88,
      salaryRange: '\$400 - \$600 / mo',
      deadline: '05 Feb 2027',
      description:
          'Optimize low-latency data structures, search indices, and backend concurrency pipelines.',
      requiredSkills: ['C++', 'Algorithms', 'Data Structures', 'SQL', 'Problem Solving'],
      matchingSkills: ['Algorithms', 'SQL', 'Problem Solving'],
      missingSkills: ['C++'],
      aiMatchingNote: 'Competitive programming & ICPC experience strongly valued.',
    ),
  ];

  static final List<JobApplicationRecord> _seedApplications = [
    JobApplicationRecord(
      id: 'app_seed_1',
      jobId: 'job_01',
      jobTitle: 'Junior Flutter Developer',
      company: 'TechNova Solutions Ltd.',
      candidateName: 'Nafisa Rahman',
      candidateEmail: 'nafisa.cse@university.edu',
      candidateUniversity: 'BUET • CSE',
      candidateCgpa: 3.84,
      candidateTrack: 'Mobile Application Development',
      candidateSkills: const ['Flutter', 'Dart', 'Riverpod', 'Supabase', 'Git'],
      matchScore: 93,
      coverLetter:
          'Built 3 production Flutter apps using Riverpod and Supabase Auth with automated widget tests.',
      portfolioUrl: 'https://github.com/nafisa-flutter',
      cvFileName: 'Nafisa_Rahman_CV_2026.pdf',
      stage: ApplicationStage.shortlisted,
      appliedAt: DateTime(2026, 12, 24),
      recruiterNote: 'Strong clean architecture portfolio — ready for technical round.',
    ),
    JobApplicationRecord(
      id: 'app_seed_2',
      jobId: 'job_02',
      jobTitle: 'Backend Engineer Intern (Node / NestJS)',
      company: 'CloudScale Systems',
      candidateName: 'Tanvir Ahmed',
      candidateEmail: 'tanvir.dev@university.edu',
      candidateUniversity: 'BRAC University • CSE',
      candidateCgpa: 3.71,
      candidateTrack: 'Backend Development',
      candidateSkills: const ['Node.js', 'NestJS', 'PostgreSQL', 'Docker', 'Git'],
      matchScore: 91,
      coverLetter:
          'Completed the Learnova Backend track and deployed a Dockerized NestJS + PostgreSQL API.',
      portfolioUrl: 'https://github.com/tanvir-backend',
      cvFileName: 'Tanvir_Ahmed_Resume.pdf',
      stage: ApplicationStage.interview,
      appliedAt: DateTime(2026, 12, 25),
      interviewSchedule: 'Tue, 30 Dec • 3:00 PM',
      interviewLink: 'https://meet.google.com/learnova-tech-round',
      recruiterNote: 'System design + NestJS live coding interview.',
    ),
    JobApplicationRecord(
      id: 'app_seed_3',
      jobId: 'job_01',
      jobTitle: 'Junior Flutter Developer',
      company: 'TechNova Solutions Ltd.',
      candidateName: 'Farhan Kabir',
      candidateEmail: 'farhan.k@university.edu',
      candidateUniversity: 'NSU • CSE',
      candidateCgpa: 3.56,
      candidateTrack: 'Mobile Application Development',
      candidateSkills: const ['Flutter', 'Dart', 'Firebase', 'Git'],
      matchScore: 82,
      coverLetter:
          'Passionate about responsive UI and animations in Flutter; eager to contribute to TechNova.',
      portfolioUrl: 'https://github.com/farhan-mobile',
      cvFileName: 'Farhan_Kabir_CV.pdf',
      stage: ApplicationStage.applied,
      appliedAt: DateTime(2026, 12, 26),
    ),
  ];

  static const List<TalentCandidateProfile> _seedTalentPool = [
    TalentCandidateProfile(
      id: 'tal_1',
      fullName: 'Nafisa Rahman',
      university: 'BUET • CSE',
      semester: '8th Semester',
      cgpa: 3.84,
      primaryTrack: 'Flutter',
      roadmapCompleted: 6,
      roadmapTotal: 6,
      readinessScore: 95,
      verifiedSkills: ['Flutter', 'Dart', 'Riverpod', 'Supabase', 'Clean Arch'],
      portfolioUrl: 'https://github.com/nafisa-flutter',
    ),
    TalentCandidateProfile(
      id: 'tal_2',
      fullName: 'Tanvir Ahmed',
      university: 'BRAC University • CSE',
      semester: '7th Semester',
      cgpa: 3.71,
      primaryTrack: 'Backend',
      roadmapCompleted: 6,
      roadmapTotal: 7,
      readinessScore: 91,
      verifiedSkills: ['Node.js', 'NestJS', 'PostgreSQL', 'Docker', 'Go'],
      portfolioUrl: 'https://github.com/tanvir-backend',
    ),
    TalentCandidateProfile(
      id: 'tal_3',
      fullName: 'Maliha Chowdhury',
      university: 'University of Dhaka • CSE',
      semester: '8th Semester',
      cgpa: 3.92,
      primaryTrack: 'Machine Learning',
      roadmapCompleted: 4,
      roadmapTotal: 4,
      readinessScore: 94,
      verifiedSkills: ['Python', 'PyTorch', 'Scikit-learn', 'XGBoost', 'FastAPI'],
      portfolioUrl: 'https://github.com/maliha-ml',
    ),
    TalentCandidateProfile(
      id: 'tal_4',
      fullName: 'Samiul Islam',
      university: 'IUT • SWE',
      semester: '7th Semester',
      cgpa: 3.68,
      primaryTrack: 'UI/UX',
      roadmapCompleted: 5,
      roadmapTotal: 5,
      readinessScore: 89,
      verifiedSkills: ['Figma', 'Design Systems', 'Grid Systems', 'Prototyping'],
      portfolioUrl: 'https://dribbble.com/samiul-ux',
    ),
  ];
}

final jobEcosystemProvider =
    NotifierProvider<JobEcosystemNotifier, JobEcosystemState>(
      JobEcosystemNotifier.new,
    );

/// Derived provider scoring every active job dynamically for the current student.
final scoredStudentJobsProvider = Provider<List<JobMatchModel>>((ref) {
  final ecosystem = ref.watch(jobEcosystemProvider);
  final student = ref.watch(studentProfileProvider);
  final roadmap = ref.watch(skillRoadmapLockProvider);
  final notifier = ref.read(jobEcosystemProvider.notifier);

  final scored = ecosystem.jobs
      .where((j) => j.isActive)
      .map(
        (job) => notifier.scoreJobForStudent(
          job,
          studentTrack: student.targetCareer,
          cgpa: double.tryParse(student.cgpa) ?? 3.5,
          completedRoadmapSteps: roadmap.completedCount,
        ),
      )
      .toList();

  scored.sort((a, b) => b.matchPercentage.compareTo(a.matchPercentage));
  return scored;
});
