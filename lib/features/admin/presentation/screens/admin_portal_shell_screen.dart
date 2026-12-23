import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../authentication/application/auth_controller.dart';

class AdminPortalShellScreen extends ConsumerWidget {
  const AdminPortalShellScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentUserProfileProvider);

    return Scaffold(
      backgroundColor: AppColor.background,
      appBar: AppBar(
        title: const Text('Learnova Admin Console'),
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
          maxContentWidth: 820,
          child: Container(
            padding: EdgeInsets.all(20.r),
            decoration: BoxDecoration(
              color: AppColor.surface,
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(color: AppColor.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LearnovaBadgePill(
                  label: 'Administrator Access',
                  foregroundColor: AppColor.adminAccent,
                  backgroundColor: AppColor.adminSubtle,
                  icon: Icons.admin_panel_settings_rounded,
                ),
                12.verticalSpace,
                Text(
                  'Signed in as ${profile?.fullName ?? 'Administrator'} (${profile?.email ?? ''})',
                  style: TextStyle(
                    fontSize: 16.sp.clamp(15.0, 19.0),
                    fontWeight: FontWeight.w700,
                    color: AppColor.textPrimary,
                  ),
                ),
                8.verticalSpace,
                Text(
                  'Server-verified administrator session active. Recruiter verification, career taxonomy curation, YouTube playlist moderation, and ML model version governance wire into this console in Phases 7–11.',
                  style: TextStyle(
                    fontSize: 13.sp.clamp(12.0, 14.5),
                    color: AppColor.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
