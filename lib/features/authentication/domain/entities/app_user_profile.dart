import 'package:equatable/equatable.dart';
import '../../../../core/constants/enums.dart';

/// Canonical authenticated user profile combining Supabase Auth session metadata
/// with `public.profiles` (and `public.recruiter_profiles` when applicable).
class AppUserProfile extends Equatable {
  final String id;
  final String email;
  final String fullName;
  final String? avatarUrl;
  final UserRole role;
  final String country;
  final String preferredLanguage;
  final bool onboardingCompleted;
  final bool isActive;
  final bool emailConfirmed;
  final RecruiterVerificationStatus? recruiterVerificationStatus;
  final String? companyId;

  const AppUserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    this.avatarUrl,
    required this.role,
    this.country = 'Bangladesh',
    this.preferredLanguage = 'en',
    this.onboardingCompleted = false,
    this.isActive = true,
    this.emailConfirmed = true,
    this.recruiterVerificationStatus,
    this.companyId,
  });

  bool get isVerifiedRecruiter =>
      role == UserRole.recruiter &&
      recruiterVerificationStatus == RecruiterVerificationStatus.verified;

  AppUserProfile copyWith({
    String? id,
    String? email,
    String? fullName,
    String? avatarUrl,
    UserRole? role,
    String? country,
    String? preferredLanguage,
    bool? onboardingCompleted,
    bool? isActive,
    bool? emailConfirmed,
    RecruiterVerificationStatus? recruiterVerificationStatus,
    String? companyId,
  }) {
    return AppUserProfile(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role ?? this.role,
      country: country ?? this.country,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      isActive: isActive ?? this.isActive,
      emailConfirmed: emailConfirmed ?? this.emailConfirmed,
      recruiterVerificationStatus:
          recruiterVerificationStatus ?? this.recruiterVerificationStatus,
      companyId: companyId ?? this.companyId,
    );
  }

  @override
  List<Object?> get props => [
    id,
    email,
    fullName,
    avatarUrl,
    role,
    country,
    preferredLanguage,
    onboardingCompleted,
    isActive,
    emailConfirmed,
    recruiterVerificationStatus,
    companyId,
  ];
}
