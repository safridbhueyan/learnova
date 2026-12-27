class JobMatchModel {
  final String id;
  final String title;
  final String company;
  final String? companyLogoUrl;
  final String? bannerImagePath;
  final String location;
  final String type; // Internship, Full-Time, Part-Time, Contract
  final String workMode; // Remote, Hybrid, On-site
  final String careerTrack; // Flutter, Backend, Frontend, ML, Data Science, UI/UX, CP
  final String experienceLevel; // Entry / Intern, Junior (0-2 yrs), Mid
  final int matchPercentage;
  final String salaryRange;
  final String deadline;
  final String description;
  final List<String> requiredSkills;
  final List<String> matchingSkills;
  final List<String> missingSkills;
  final String aiMatchingNote;
  final bool isActive;
  final bool isPostedByRecruiter;
  final DateTime? postedAt;

  const JobMatchModel({
    required this.id,
    required this.title,
    required this.company,
    this.companyLogoUrl,
    this.bannerImagePath,
    required this.location,
    required this.type,
    this.workMode = 'Hybrid',
    this.careerTrack = 'Flutter',
    this.experienceLevel = 'Entry / Junior',
    required this.matchPercentage,
    required this.salaryRange,
    this.deadline = 'Open until filled',
    this.description =
        'Join a fast-moving engineering team building scalable user-facing products with modern architecture and mentorship.',
    required this.requiredSkills,
    required this.matchingSkills,
    required this.missingSkills,
    required this.aiMatchingNote,
    this.isActive = true,
    this.isPostedByRecruiter = false,
    this.postedAt,
  });

  JobMatchModel copyWith({
    String? id,
    String? title,
    String? company,
    String? companyLogoUrl,
    String? bannerImagePath,
    String? location,
    String? type,
    String? workMode,
    String? careerTrack,
    String? experienceLevel,
    int? matchPercentage,
    String? salaryRange,
    String? deadline,
    String? description,
    List<String>? requiredSkills,
    List<String>? matchingSkills,
    List<String>? missingSkills,
    String? aiMatchingNote,
    bool? isActive,
    bool? isPostedByRecruiter,
    DateTime? postedAt,
  }) {
    return JobMatchModel(
      id: id ?? this.id,
      title: title ?? this.title,
      company: company ?? this.company,
      companyLogoUrl: companyLogoUrl ?? this.companyLogoUrl,
      bannerImagePath: bannerImagePath ?? this.bannerImagePath,
      location: location ?? this.location,
      type: type ?? this.type,
      workMode: workMode ?? this.workMode,
      careerTrack: careerTrack ?? this.careerTrack,
      experienceLevel: experienceLevel ?? this.experienceLevel,
      matchPercentage: matchPercentage ?? this.matchPercentage,
      salaryRange: salaryRange ?? this.salaryRange,
      deadline: deadline ?? this.deadline,
      description: description ?? this.description,
      requiredSkills: requiredSkills ?? this.requiredSkills,
      matchingSkills: matchingSkills ?? this.matchingSkills,
      missingSkills: missingSkills ?? this.missingSkills,
      aiMatchingNote: aiMatchingNote ?? this.aiMatchingNote,
      isActive: isActive ?? this.isActive,
      isPostedByRecruiter: isPostedByRecruiter ?? this.isPostedByRecruiter,
      postedAt: postedAt ?? this.postedAt,
    );
  }
}
