import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../app/theme/theme_mode_provider.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../core/widgets/learnova_text_field.dart';
import '../../../../features/authentication/application/auth_controller.dart';
import '../../../../features/profile/application/profile_account_service.dart';
import '../../../../features/profile/presentation/screens/verified_resume_screen.dart';
import '../../../core/theme/theme_extension/color_scheme.dart';
import '../marksheet/provider/marksheet_provider.dart';
import 'provider/student_profile_provider.dart';
import 'widgets/add_skill_dialog.dart';
import 'widgets/project_card_widget.dart';
import 'widgets/skill_chip_group_widget.dart';

class StudentProfileScreen extends ConsumerWidget {
  const StudentProfileScreen({super.key});

  Future<void> _pickAndUploadAvatar(
    BuildContext context,
    WidgetRef ref,
    ImageSource source,
  ) async {
    Navigator.of(context).pop();
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 88,
    );
    if (file == null) return;

    await ref.read(profileSettingsProvider.notifier).uploadAvatar(file.path);
  }

  void _showAvatarSourceSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColor.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Update Profile Picture',
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColor.textPrimary,
                ),
              ),
              14.verticalSpace,
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from Gallery'),
                onTap: () => _pickAndUploadAvatar(
                  sheetContext,
                  ref,
                  ImageSource.gallery,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Take a Photo'),
                onTap: () => _pickAndUploadAvatar(
                  sheetContext,
                  ref,
                  ImageSource.camera,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditProfileSheet(
    BuildContext context,
    WidgetRef ref, {
    required String name,
    required String university,
    required String department,
    required String semester,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColor.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (_) => _EditProfileSheet(
        initialName: name,
        initialUniversity: university,
        initialDepartment: department,
        initialSemester: semester,
      ),
    );
  }

  void _showChangeEmailSheet(BuildContext context, String currentEmail) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColor.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (_) => _ChangeEmailSheet(currentEmail: currentEmail),
    );
  }

  void _showChangePasswordSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColor.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (_) => const _ChangePasswordSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProfileProvider);
    final marksheet = ref.watch(marksheetProvider);
    final palette = ref.watch(activeCareerThemeProvider);
    final settings = ref.watch(profileSettingsProvider);
    final liveCgpa = marksheet.cumulativeCGPA > 0
        ? marksheet.cumulativeCGPA.toStringAsFixed(2)
        : student.cgpa;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(18.w, 14.h, 18.w, 28.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      'Profile & Settings',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 22.sp.clamp(19.0, 26.0),
                        fontWeight: FontWeight.w800,
                        color: AppColor.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Sign Out of Learnova?'),
                          content: const Text(
                            'You will need to sign in again to access your career recommendations, marksheets, and saved profile.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(false),
                              child: const Text('Cancel'),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColor.missing,
                                foregroundColor: AppColor.textOnPrimary,
                              ),
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(true),
                              child: const Text('Sign Out'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed == true) {
                        await ref
                            .read(authControllerProvider.notifier)
                            .signOut();
                      }
                    },
                    icon: Icon(
                      Icons.logout_rounded,
                      color: AppColor.missing,
                      size: 17.sp,
                    ),
                    label: Text(
                      'Sign Out',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColor.missing,
                      ),
                    ),
                  ),
                ],
              ),

              if (settings.feedbackMessage != null) ...[
                8.verticalSpace,
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(12.r),
                  decoration: BoxDecoration(
                    color: settings.isError
                        ? AppColor.missingLight
                        : AppColor.masteredLight,
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        settings.isError
                            ? Icons.error_outline_rounded
                            : Icons.check_circle_outline_rounded,
                        color: settings.isError
                            ? AppColor.missing
                            : AppColor.mastered,
                        size: 18.sp,
                      ),
                      8.horizontalSpace,
                      Expanded(
                        child: Text(
                          settings.feedbackMessage!,
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: settings.isError
                                ? AppColor.missing
                                : AppColor.mastered,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => ref
                            .read(profileSettingsProvider.notifier)
                            .clearFeedback(),
                        icon: Icon(
                          Icons.close_rounded,
                          size: 16.sp,
                          color: settings.isError
                              ? AppColor.missing
                              : AppColor.mastered,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              14.verticalSpace,

              // Dynamic Career-Themed Identity Hero Card with Avatar Upload
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: double.infinity,
                padding: EdgeInsets.all(20.r),
                decoration: BoxDecoration(
                  gradient: palette.heroGradient,
                  borderRadius: BorderRadius.circular(24.r),
                  boxShadow: [
                    BoxShadow(
                      color: palette.primary.withValues(alpha: 0.20),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: settings.isUploadingAvatar
                              ? null
                              : () => _showAvatarSourceSheet(context, ref),
                          child: Stack(
                            children: [
                              _buildAvatarCircle(
                                name: student.name,
                                avatarUrl: student.avatarUrl,
                                fallbackColor: palette.primaryLight,
                                isLoading: settings.isUploadingAvatar,
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  padding: EdgeInsets.all(6.r),
                                  decoration: BoxDecoration(
                                    color: palette.accent,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: palette.primaryDark,
                                      width: 2,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.camera_alt_rounded,
                                    size: 13.sp,
                                    color: AppColor.textOnPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        14.horizontalSpace,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                student.name,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 18.sp,
                                  fontWeight: FontWeight.w800,
                                  color: AppColor.textOnPrimary,
                                ),
                              ),
                              2.verticalSpace,
                              Text(
                                student.email,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5.sp,
                                  color: AppColor.textOnPrimary.withValues(
                                    alpha: 0.74,
                                  ),
                                ),
                              ),
                              6.verticalSpace,
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8.w,
                                  vertical: 3.h,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${palette.label} Theme Active',
                                  style: TextStyle(
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w700,
                                    color: palette.accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    16.verticalSpace,
                    Container(
                      padding: EdgeInsets.all(12.r),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildHeroStat('University', student.university),
                          _buildHeroStat(
                            'Semester',
                            marksheet.selectedSemester,
                          ),
                          _buildHeroStat('CGPA', liveCgpa),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              16.verticalSpace,

              // Account & Security Settings Card
              Text(
                'Account & Security',
                style: TextStyle(
                  fontSize: 15.5.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColor.textPrimary,
                ),
              ),
              10.verticalSpace,
              Material(
                color: AppColor.surface,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20.r),
                  side: BorderSide(color: AppColor.cardBorder),
                ),
                child: Column(
                  children: [
                    _buildSettingsTile(
                      icon: Icons.person_outline_rounded,
                      iconColor: palette.primary,
                      title: 'Edit Name & Academic Info',
                      subtitle:
                          '${student.name} • ${student.university} • ${student.department}',
                      onTap: () => _showEditProfileSheet(
                        context,
                        ref,
                        name: student.name,
                        university: student.university,
                        department: student.department,
                        semester: marksheet.selectedSemester,
                      ),
                    ),
                    Divider(height: 1, color: AppColor.divider),
                    _buildSettingsTile(
                      icon: Icons.photo_camera_outlined,
                      iconColor: palette.accentSecondary,
                      title: 'Upload Profile Picture',
                      subtitle: 'Camera or Gallery (max 5 MB)',
                      onTap: () => _showAvatarSourceSheet(context, ref),
                    ),
                    Divider(height: 1, color: AppColor.divider),
                    _buildSettingsTile(
                      icon: Icons.alternate_email_rounded,
                      iconColor: AppColor.info,
                      title: 'Change Email Address',
                      subtitle: student.email,
                      onTap: () =>
                          _showChangeEmailSheet(context, student.email),
                    ),
                    Divider(height: 1, color: AppColor.divider),
                    _buildSettingsTile(
                      icon: Icons.lock_outline_rounded,
                      iconColor: AppColor.warning,
                      title: 'Change Password',
                      subtitle: 'Update your login password securely',
                      onTap: () => _showChangePasswordSheet(context),
                    ),
                    Divider(height: 1, color: AppColor.divider),
                    _buildSettingsTile(
                      icon: Icons.qr_code_2_rounded,
                      iconColor: AppColor.mastered,
                      title: 'Verified PDF Resume & QR',
                      subtitle: 'Export ATS PDF with verified CGPA & QR code',
                      onTap: () {
                        Navigator.of(context, rootNavigator: true).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const VerifiedResumeScreen(),
                          ),
                        );
                      },
                    ),
                    Divider(height: 1, color: AppColor.divider),
                    _buildSettingsTile(
                      icon: Icons.palette_outlined,
                      iconColor: palette.primary,
                      title: 'Career Track & App Theme',
                      subtitle:
                          '${student.targetCareer} (${palette.label} theme)',
                      onTap: () => context.go(AppRoutes.career),
                    ),
                    Divider(height: 1, color: AppColor.divider),
                    SwitchListTile(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 4.h,
                      ),
                      secondary: Container(
                        padding: EdgeInsets.all(8.r),
                        decoration: BoxDecoration(
                          color: palette.primarySubtle,
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Icon(
                          Theme.of(context).brightness == Brightness.dark
                              ? Icons.dark_mode_rounded
                              : Icons.light_mode_rounded,
                          size: 18.sp,
                          color: palette.primary,
                        ),
                      ),
                      title: Text(
                        'Dark Mode',
                        style: TextStyle(
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColor.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        Theme.of(context).brightness == Brightness.dark
                            ? 'Obsidian Midnight Dark Theme active'
                            : 'Switch between Light & Obsidian Dark',
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          color: AppColor.textSecondary,
                        ),
                      ),
                      value: ref.watch(themeModeProvider) == ThemeMode.dark,
                      activeThumbColor: palette.primary,
                      onChanged: (isDark) => ref
                          .read(themeModeProvider.notifier)
                          .setThemeMode(
                            isDark ? ThemeMode.dark : ThemeMode.light,
                          ),
                    ),
                    Divider(height: 1, color: AppColor.divider),
                    SwitchListTile(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 4.h,
                      ),
                      secondary: Container(
                        padding: EdgeInsets.all(8.r),
                        decoration: BoxDecoration(
                          color: palette.primarySubtle,
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Icon(
                          Icons.visibility_outlined,
                          size: 18.sp,
                          color: palette.primary,
                        ),
                      ),
                      title: Text(
                        'Visible to Verified Recruiters',
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColor.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Show skills & portfolio only (grades stay private)',
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: AppColor.textSecondary,
                        ),
                      ),
                      value: settings.isDiscoverableByRecruiters,
                      onChanged: (val) => ref
                          .read(profileSettingsProvider.notifier)
                          .toggleDiscoverability(val),
                    ),
                    Divider(height: 1, color: AppColor.divider),
                    ListTile(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 4.h,
                      ),
                      leading: Container(
                        padding: EdgeInsets.all(8.r),
                        decoration: BoxDecoration(
                          color: AppColor.missingLight,
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Icon(
                          Icons.logout_rounded,
                          size: 18.sp,
                          color: AppColor.missing,
                        ),
                      ),
                      title: Text(
                        'Log Out',
                        style: TextStyle(
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColor.missing,
                        ),
                      ),
                      subtitle: Text(
                        'Sign out of your Learnova account',
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          color: AppColor.textSecondary,
                        ),
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: AppColor.missing,
                        size: 20.sp,
                      ),
                      onTap: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Log Out of Learnova?'),
                            content: const Text(
                              'You will need to sign in again to access your career recommendations, marksheets, and saved profile.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(dialogContext).pop(false),
                                child: const Text('Cancel'),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColor.missing,
                                  foregroundColor: AppColor.textOnPrimary,
                                ),
                                onPressed: () =>
                                    Navigator.of(dialogContext).pop(true),
                                child: const Text('Log Out'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true) {
                          await ref
                              .read(authControllerProvider.notifier)
                              .signOut();
                        }
                      },
                    ),
                  ],
                ),
              ),
              16.verticalSpace,

              // Academic Quick Links
              Row(
                children: [
                  Expanded(
                    child: _buildActionTile(
                      icon: Icons.receipt_long_rounded,
                      label: 'Marksheet Ledger',
                      color: palette.primary,
                      onTap: () => context.push(AppRoutes.marksheets),
                    ),
                  ),
                  10.horizontalSpace,
                  Expanded(
                    child: _buildActionTile(
                      icon: Icons.document_scanner_rounded,
                      label: 'Transcript OCR',
                      color: palette.primary,
                      onTap: () => context.push(AppRoutes.ocrScanner),
                    ),
                  ),
                ],
              ),
              22.verticalSpace,

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      'Technical Skills (${student.skills.length})',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColor.textPrimary,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (context) => const AddSkillDialog(),
                      );
                    },
                    icon: Icon(
                      Icons.add_rounded,
                      color: palette.primary,
                      size: 18.r,
                    ),
                    label: Text(
                      'Add Skill',
                      style: TextStyle(
                        color: palette.primary,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              8.verticalSpace,
              SkillChipGroupWidget(
                skills: student.skills,
                onSkillTap: (skill) {
                  ref
                      .read(studentProfileProvider.notifier)
                      .removeSkill(skill.name);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Removed skill: ${skill.name}')),
                  );
                },
              ),
              22.verticalSpace,

              Text(
                'Portfolio Projects',
                style: TextStyle(
                  fontSize: 15.5.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColor.textPrimary,
                ),
              ),
              10.verticalSpace,
              ...student.projects.map(
                (project) => ProjectCardWidget(project: project),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarCircle({
    required String name,
    required String? avatarUrl,
    required Color fallbackColor,
    required bool isLoading,
  }) {
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'S';

    Widget content;
    if (isLoading) {
      content = const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppColor.textOnPrimary,
          ),
        ),
      );
    } else if (avatarUrl != null && avatarUrl.startsWith('http')) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(20.r),
        child: CachedNetworkImage(
          imageUrl: avatarUrl,
          fit: BoxFit.cover,
          errorWidget: (_, _, _) => Center(
            child: Text(
              initial,
              style: TextStyle(
                fontSize: 24.sp,
                fontWeight: FontWeight.w900,
                color: AppColor.textOnPrimary,
              ),
            ),
          ),
        ),
      );
    } else if (avatarUrl != null && File(avatarUrl).existsSync()) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(20.r),
        child: Image.file(File(avatarUrl), fit: BoxFit.cover),
      );
    } else {
      content = Center(
        child: Text(
          initial,
          style: TextStyle(
            fontSize: 24.sp,
            fontWeight: FontWeight.w900,
            color: AppColor.textOnPrimary,
          ),
        ),
      );
    }

    return Container(
      width: 66.r,
      height: 66.r,
      decoration: BoxDecoration(
        color: fallbackColor,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.25),
          width: 2,
        ),
      ),
      child: content,
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 3.h),
      leading: Container(
        padding: EdgeInsets.all(8.r),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Icon(icon, size: 18.sp, color: iconColor),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 13.sp,
          fontWeight: FontWeight.w700,
          color: AppColor.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11.sp,
          color: AppColor.textSecondary,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 19.sp,
        color: AppColor.textMuted,
      ),
      onTap: onTap,
    );
  }

  Widget _buildHeroStat(String label, String value) {
    return Flexible(
      child: Column(
        children: [
          Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w800,
              color: AppColor.textOnPrimary,
            ),
          ),
          2.verticalSpace,
          Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.sp,
              color: AppColor.textOnPrimary.withValues(alpha: 0.68),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 13.h, horizontal: 12.w),
        decoration: BoxDecoration(
          color: AppColor.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColor.cardBorder),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18.sp, color: color),
            8.horizontalSpace,
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColor.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditProfileSheet extends ConsumerStatefulWidget {
  final String initialName;
  final String initialUniversity;
  final String initialDepartment;
  final String initialSemester;

  const _EditProfileSheet({
    required this.initialName,
    required this.initialUniversity,
    required this.initialDepartment,
    required this.initialSemester,
  });

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _uniController;
  late final TextEditingController _deptController;
  late final TextEditingController _semController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _uniController = TextEditingController(text: widget.initialUniversity);
    _deptController = TextEditingController(text: widget.initialDepartment);
    _semController = TextEditingController(text: widget.initialSemester);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _uniController.dispose();
    _deptController.dispose();
    _semController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(profileSettingsProvider);
    final palette = ref.watch(activeCareerThemeProvider);

    return Padding(
      padding: EdgeInsets.only(
        left: 20.w,
        right: 20.w,
        top: 20.h,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20.h,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Edit Personal & Academic Info',
              style: TextStyle(
                fontSize: 17.sp,
                fontWeight: FontWeight.w800,
                color: AppColor.textPrimary,
              ),
            ),
            14.verticalSpace,
            LearnovaTextField(
              fieldId: 'profile_edit_name',
              label: 'Full Name',
              hintText: 'Enter your full name',
              controller: _nameController,
              prefixIcon: Icons.person_outline_rounded,
            ),
            12.verticalSpace,
            LearnovaTextField(
              fieldId: 'profile_edit_uni',
              label: 'University',
              hintText: 'e.g. UITS',
              controller: _uniController,
              prefixIcon: Icons.school_outlined,
            ),
            12.verticalSpace,
            LearnovaTextField(
              fieldId: 'profile_edit_dept',
              label: 'Department',
              hintText: 'e.g. Computer Science & Engineering',
              controller: _deptController,
              prefixIcon: Icons.account_tree_outlined,
            ),
            12.verticalSpace,
            LearnovaTextField(
              fieldId: 'profile_edit_sem',
              label: 'Current Semester',
              hintText: 'e.g. 7th Semester',
              controller: _semController,
              prefixIcon: Icons.calendar_today_outlined,
            ),
            18.verticalSpace,
            LearnovaPrimaryButton(
              id: 'save_profile_info_btn',
              label: 'Save Changes',
              backgroundColor: palette.primary,
              isLoading: settings.isSaving,
              onPressed: () async {
                final res = await ref
                    .read(profileSettingsProvider.notifier)
                    .updatePersonalAndAcademic(
                      fullName: _nameController.text,
                      university: _uniController.text,
                      department: _deptController.text,
                      semester: _semController.text,
                    );
                if (!context.mounted) return;
                res.when(
                  success: (_) => Navigator.of(context).pop(),
                  failure: (err) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(err.message)),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ChangeEmailSheet extends ConsumerStatefulWidget {
  final String currentEmail;

  const _ChangeEmailSheet({required this.currentEmail});

  @override
  ConsumerState<_ChangeEmailSheet> createState() => _ChangeEmailSheetState();
}

class _ChangeEmailSheetState extends ConsumerState<_ChangeEmailSheet> {
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.currentEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(profileSettingsProvider);
    final palette = ref.watch(activeCareerThemeProvider);

    return Padding(
      padding: EdgeInsets.only(
        left: 20.w,
        right: 20.w,
        top: 20.h,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20.h,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Change Email Address',
            style: TextStyle(
              fontSize: 17.sp,
              fontWeight: FontWeight.w800,
              color: AppColor.textPrimary,
            ),
          ),
          6.verticalSpace,
          Text(
            'Supabase will send a confirmation link to your new email before updating your login address.',
            style: TextStyle(
              fontSize: 12.sp,
              color: AppColor.textSecondary,
            ),
          ),
          14.verticalSpace,
          LearnovaTextField(
            fieldId: 'profile_new_email',
            label: 'New Email Address',
            hintText: 'student@university.edu',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            prefixIcon: Icons.alternate_email_rounded,
          ),
          18.verticalSpace,
          LearnovaPrimaryButton(
            id: 'save_new_email_btn',
            label: 'Send Confirmation Link',
            backgroundColor: palette.primary,
            isLoading: settings.isSaving,
            onPressed: () async {
              final res = await ref
                  .read(profileSettingsProvider.notifier)
                  .updateEmailAddress(_emailController.text);
              if (!context.mounted) return;
              res.when(
                success: (_) => Navigator.of(context).pop(),
                failure: (err) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(err.message)),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ChangePasswordSheet extends ConsumerStatefulWidget {
  const _ChangePasswordSheet();

  @override
  ConsumerState<_ChangePasswordSheet> createState() =>
      _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends ConsumerState<_ChangePasswordSheet> {
  late final TextEditingController _newPasswordController;
  late final TextEditingController _confirmPasswordController;

  @override
  void initState() {
    super.initState();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
  }

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(profileSettingsProvider);
    final palette = ref.watch(activeCareerThemeProvider);

    return Padding(
      padding: EdgeInsets.only(
        left: 20.w,
        right: 20.w,
        top: 20.h,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20.h,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Change Password',
              style: TextStyle(
                fontSize: 17.sp,
                fontWeight: FontWeight.w800,
                color: AppColor.textPrimary,
              ),
            ),
            14.verticalSpace,
            LearnovaTextField(
              fieldId: 'profile_change_pw_new',
              label: 'New Password',
              hintText: 'Minimum 6 characters',
              controller: _newPasswordController,
              isPassword: true,
              prefixIcon: Icons.lock_outline_rounded,
            ),
            12.verticalSpace,
            LearnovaTextField(
              fieldId: 'profile_change_pw_confirm',
              label: 'Confirm New Password',
              hintText: 'Re-enter new password',
              controller: _confirmPasswordController,
              isPassword: true,
              prefixIcon: Icons.lock_reset_rounded,
            ),
            18.verticalSpace,
            LearnovaPrimaryButton(
              id: 'save_new_pw_btn',
              label: 'Update Password',
              backgroundColor: palette.primary,
              isLoading: settings.isSaving,
              onPressed: () async {
                final res = await ref
                    .read(profileSettingsProvider.notifier)
                    .changePassword(
                      newPassword: _newPasswordController.text,
                      confirmPassword: _confirmPasswordController.text,
                    );
                if (!context.mounted) return;
                res.when(
                  success: (_) => Navigator.of(context).pop(),
                  failure: (err) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(err.message)),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
