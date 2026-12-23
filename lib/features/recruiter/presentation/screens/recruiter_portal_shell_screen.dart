import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../authentication/application/auth_controller.dart';

class RecruiterPortalShellScreen extends ConsumerWidget {
  const RecruiterPortalShellScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentUserProfileProvider);
    final verification =
        profile?.recruiterVerificationStatus ??
        RecruiterVerificationStatus.pending;
    final isVerified = verification == RecruiterVerificationStatus.verified;

    return Scaffold(
      backgroundColor: AppColor.background,
      appBar: AppBar(
        title: const Text('Learnova Recruiter Hub'),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(vertical: 20.h),
        child: ResponsiveCenter(
          maxContentWidth: 760,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(20.r),
                decoration: BoxDecoration(
                  gradient: AppColor.primaryGradient,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LearnovaBadgePill(
                      label: verification.label,
                      foregroundColor: isVerified
                          ? AppColor.mastered
                          : AppColor.warning,
                      backgroundColor: isVerified
                          ? AppColor.masteredLight
                          : AppColor.warningLight,
                      icon: isVerified
                          ? Icons.verified_rounded
                          : Icons.hourglass_top_rounded,
                    ),
                    14.verticalSpace,
                    Text(
                      'Welcome, ${profile?.fullName ?? 'Recruiter'}',
                      style: TextStyle(
                        fontSize: 20.sp.clamp(18.0, 24.0),
                        fontWeight: FontWeight.w800,
                        color: AppColor.textOnPrimary,
                      ),
                    ),
                    6.verticalSpace,
                    Text(
                      profile?.email ?? '',
                      style: TextStyle(
                        fontSize: 13.sp.clamp(12.0, 15.0),
                        color: AppColor.textOnPrimary.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              18.verticalSpace,
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(18.r),
                decoration: BoxDecoration(
                  color: AppColor.surface,
                  borderRadius: BorderRadius.circular(18.r),
                  border: Border.all(color: AppColor.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isVerified
                          ? 'Verified Recruiter Workspace'
                          : 'Verification Gate Active',
                      style: TextStyle(
                        fontSize: 16.sp.clamp(15.0, 18.0),
                        fontWeight: FontWeight.w700,
                        color: AppColor.textPrimary,
                      ),
                    ),
                    8.verticalSpace,
                    Text(
                      isVerified
                          ? 'Your recruiter account is verified. Company profile management, job postings, and AI-matched candidate pipelines expand in Phase 9.'
                          : 'Per Learnova security policy, recruiter accounts must be verified by an administrator before publishing public job listings or viewing private candidate CVs.',
                      style: TextStyle(
                        fontSize: 13.sp.clamp(12.0, 14.5),
                        color: AppColor.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    16.verticalSpace,
                    LearnovaOutlinedButton(
                      id: 'recruiter_refresh_verification_btn',
                      label: 'Refresh Verification Status',
                      leadingIcon: Icons.refresh_rounded,
                      onPressed: () {
                        ref
                            .read(authControllerProvider.notifier)
                            .refreshSession();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
