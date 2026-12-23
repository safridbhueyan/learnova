import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/network/supabase_and_dio_providers.dart';
import '../../../../../features/authentication/application/auth_controller.dart';
import '../../student_profile/provider/student_profile_provider.dart';

class OnboardingState {
  final int currentStep; // 0: Academic, 1: Interests, 2: Skills, 3: Target Career, 4: Results Upload
  final String university;
  final String department;
  final String semester;
  final String cgpa;
  final List<String> selectedInterests;
  final List<String> selectedSkills;
  final String targetCareer;
  final bool hasUploadedResults;
  final bool isAnalyzingResults;
  final String? uploadedFileName;
  final bool isCompleted;

  const OnboardingState({
    required this.currentStep,
    required this.university,
    required this.department,
    required this.semester,
    required this.cgpa,
    required this.selectedInterests,
    required this.selectedSkills,
    required this.targetCareer,
    this.hasUploadedResults = false,
    this.isAnalyzingResults = false,
    this.uploadedFileName,
    required this.isCompleted,
  });

  OnboardingState copyWith({
    int? currentStep,
    String? university,
    String? department,
    String? semester,
    String? cgpa,
    List<String>? selectedInterests,
    List<String>? selectedSkills,
    String? targetCareer,
    bool? hasUploadedResults,
    bool? isAnalyzingResults,
    String? uploadedFileName,
    bool? isCompleted,
  }) {
    return OnboardingState(
      currentStep: currentStep ?? this.currentStep,
      university: university ?? this.university,
      department: department ?? this.department,
      semester: semester ?? this.semester,
      cgpa: cgpa ?? this.cgpa,
      selectedInterests: selectedInterests ?? this.selectedInterests,
      selectedSkills: selectedSkills ?? this.selectedSkills,
      targetCareer: targetCareer ?? this.targetCareer,
      hasUploadedResults: hasUploadedResults ?? this.hasUploadedResults,
      isAnalyzingResults: isAnalyzingResults ?? this.isAnalyzingResults,
      uploadedFileName: uploadedFileName ?? this.uploadedFileName,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

class OnboardingNotifier extends Notifier<OnboardingState> {
  @override
  OnboardingState build() {
    return const OnboardingState(
      currentStep: 0,
      university: '',
      department: '',
      semester: '',
      cgpa: '',
      selectedInterests: ['Mobile Development', 'Artificial Intelligence'],
      selectedSkills: ['Dart', 'Flutter', 'Supabase'],
      targetCareer: 'Flutter Developer',
      hasUploadedResults: false,
      isAnalyzingResults: false,
      uploadedFileName: null,
      isCompleted: false,
    );
  }

  void nextStep() {
    if (state.currentStep < 4) {
      state = state.copyWith(currentStep: state.currentStep + 1);
    } else {
      completeOnboarding();
    }
  }

  void previousStep() {
    if (state.currentStep > 0) {
      state = state.copyWith(currentStep: state.currentStep - 1);
    }
  }

  void updateAcademic({
    String? uni,
    String? dept,
    String? sem,
    String? cgpaVal,
  }) {
    state = state.copyWith(
      university: uni ?? state.university,
      department: dept ?? state.department,
      semester: sem ?? state.semester,
      cgpa: cgpaVal ?? state.cgpa,
    );
  }

  void toggleInterest(String interest) {
    final list = List<String>.from(state.selectedInterests);
    if (list.contains(interest)) {
      list.remove(interest);
    } else {
      list.add(interest);
    }
    state = state.copyWith(selectedInterests: list);
  }

  void toggleSkill(String skill) {
    final list = List<String>.from(state.selectedSkills);
    if (list.contains(skill)) {
      list.remove(skill);
    } else {
      list.add(skill);
    }
    state = state.copyWith(selectedSkills: list);
  }

  void selectTargetCareer(String careerTitle) {
    state = state.copyWith(targetCareer: careerTitle);
  }

  Future<void> simulateResultUploadAndAnalysis(String sourceName) async {
    state = state.copyWith(
      isAnalyzingResults: true,
      uploadedFileName: sourceName,
    );
    await Future<void>.delayed(const Duration(milliseconds: 600));
    state = state.copyWith(
      isAnalyzingResults: false,
      hasUploadedResults: true,
    );
    await completeOnboarding();
  }

  Future<void> skipResultUpload() async {
    state = state.copyWith(hasUploadedResults: false);
    await completeOnboarding();
  }

  Future<void> completeOnboarding() async {
    _syncToStudentProfile();
    state = state.copyWith(isCompleted: true);
    await _persistOnboardingToSupabase();
    await ref.read(authControllerProvider.notifier).markOnboardingCompleted();
  }

  void _syncToStudentProfile() {
    final profileNotifier = ref.read(studentProfileProvider.notifier);
    profileNotifier.updateTargetCareer(state.targetCareer);
    profileNotifier.updateAcademicInfo(
      university: state.university.trim().isNotEmpty ? state.university : null,
      department: state.department.trim().isNotEmpty ? state.department : null,
      semester: state.semester.trim().isNotEmpty ? state.semester : null,
      cgpa: state.cgpa.trim().isNotEmpty ? state.cgpa : null,
    );
    profileNotifier.updateInterests(state.selectedInterests);
  }

  Future<void> _persistOnboardingToSupabase() async {
    final client = ref.read(supabaseClientProvider);
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;

    try {
      final parsedCgpa = double.tryParse(state.cgpa.trim());
      await client.from('student_profiles').upsert({
        'user_id': user.id,
        if (state.university.trim().isNotEmpty)
          'university_name_custom': state.university.trim(),
        if (state.department.trim().isNotEmpty)
          'department_name_custom': state.department.trim(),
        if (parsedCgpa != null) 'current_cgpa': parsedCgpa.clamp(0.0, 10.0),
      });
    } catch (e) {
      debugPrint('Supabase onboarding sync notice: $e');
    }
  }
}

final onboardingProvider =
    NotifierProvider<OnboardingNotifier, OnboardingState>(
      OnboardingNotifier.new,
    );
