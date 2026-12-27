import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/theme_mode_provider.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../core/widgets/learnova_text_field.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../src/core/animations/app_animations.dart';
import '../../application/auth_controller.dart';
import '../../application/auth_form_ui_provider.dart';
import '../../domain/entities/auth_session_state.dart';

class SupabaseAuthScreen extends ConsumerStatefulWidget {
  final String? initialModeParam;

  const SupabaseAuthScreen({
    super.key,
    this.initialModeParam,
  });

  @override
  ConsumerState<SupabaseAuthScreen> createState() => _SupabaseAuthScreenState();
}

class _SupabaseAuthScreenState extends ConsumerState<SupabaseAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TextEditingController _confirmPasswordController;

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
    _confirmPasswordController = TextEditingController();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyModeParam(widget.initialModeParam);
    });
  }

  @override
  void didUpdateWidget(covariant SupabaseAuthScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialModeParam != widget.initialModeParam) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _applyModeParam(widget.initialModeParam);
      });
    }
  }

  void _applyModeParam(String? param) {
    if (!mounted || param == null) return;
    final notifier = ref.read(authFormUiProvider.notifier);
    switch (param) {
      case 'register':
        notifier.setMode(AuthFormMode.register);
      case 'forgot':
        notifier.setMode(AuthFormMode.forgotPassword);
      case 'reset-password':
        notifier.setMode(AuthFormMode.resetPassword);
      case 'verify-email':
        notifier.setMode(AuthFormMode.verifyEmail);
      case 'login':
      default:
        notifier.setMode(AuthFormMode.signIn);
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Email address is required.';
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final raw = value ?? '';
    if (raw.isEmpty) return 'Password is required.';
    if (raw.length < 6) return 'Password must be at least 6 characters.';
    return null;
  }

  Future<void> _handleSignIn() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final uiNotifier = ref.read(authFormUiProvider.notifier);
    uiNotifier.setSubmitting(true);

    final result = await ref.read(authControllerProvider.notifier).signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );

    if (!mounted) return;
    result.when(
      success: (sessionState) {
        if (sessionState is AuthEmailVerificationPending) {
          uiNotifier.showInfo(
            'Please verify your email address (${sessionState.email}) before signing in.',
            nextMode: AuthFormMode.verifyEmail,
            email: sessionState.email,
          );
        } else {
          uiNotifier.setSubmitting(false);
        }
      },
      failure: (err) => uiNotifier.showError(err.message),
    );
  }

  Future<void> _handleRegister() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final uiState = ref.read(authFormUiProvider);
    final uiNotifier = ref.read(authFormUiProvider.notifier);
    uiNotifier.setSubmitting(true);

    final result = await ref.read(authControllerProvider.notifier).signUp(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          fullName: _fullNameController.text.trim(),
          role: uiState.selectedRole,
        );

    if (!mounted) return;
    result.when(
      success: (sessionState) {
        if (sessionState is AuthEmailVerificationPending) {
          uiNotifier.showInfo(
            'Account created! Check ${sessionState.email} for your verification link.',
            nextMode: AuthFormMode.verifyEmail,
            email: sessionState.email,
          );
        } else {
          uiNotifier.setSubmitting(false);
        }
      },
      failure: (err) => uiNotifier.showError(err.message),
    );
  }

  Future<void> _handleForgotPassword() async {
    final emailErr = _validateEmail(_emailController.text);
    if (emailErr != null) {
      ref.read(authFormUiProvider.notifier).showError(emailErr);
      return;
    }

    final uiNotifier = ref.read(authFormUiProvider.notifier);
    uiNotifier.setSubmitting(true);
    final result = await ref
        .read(authControllerProvider.notifier)
        .sendPasswordResetEmail(_emailController.text.trim());

    if (!mounted) return;
    result.when(
      success: (_) => uiNotifier.showInfo(
        'Password recovery instructions have been sent to ${_emailController.text.trim()}.',
      ),
      failure: (err) => uiNotifier.showError(err.message),
    );
  }

  Future<void> _handleResetPassword() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final uiNotifier = ref.read(authFormUiProvider.notifier);
    uiNotifier.setSubmitting(true);

    final result = await ref
        .read(authControllerProvider.notifier)
        .updatePassword(_passwordController.text);

    if (!mounted) return;
    result.when(
      success: (_) => uiNotifier.showInfo(
        'Your password has been updated.',
        nextMode: AuthFormMode.signIn,
      ),
      failure: (err) => uiNotifier.showError(err.message),
    );
  }

  Future<void> _handleResendVerification(String targetEmail) async {
    if (targetEmail.trim().isEmpty) {
      ref
          .read(authFormUiProvider.notifier)
          .showError('Enter your registered email address first.');
      return;
    }
    final uiNotifier = ref.read(authFormUiProvider.notifier);
    uiNotifier.setSubmitting(true);

    final result = await ref
        .read(authControllerProvider.notifier)
        .resendVerificationEmail(targetEmail);

    if (!mounted) return;
    result.when(
      success: (_) => uiNotifier.showInfo(
        'A fresh verification email has been sent to $targetEmail.',
      ),
      failure: (err) => uiNotifier.showError(err.message),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uiState = ref.watch(authFormUiProvider);
    final sessionState = ref.watch(authControllerProvider).valueOrNull;
    ref.watch(themeModeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final effectiveMode = switch (sessionState) {
      AuthPasswordRecoveryRequired() => AuthFormMode.resetPassword,
      AuthEmailVerificationPending() => AuthFormMode.verifyEmail,
      _ => uiState.mode,
    };

    final pendingEmail = sessionState is AuthEmailVerificationPending
        ? sessionState.email
        : (uiState.pendingVerificationEmail.isNotEmpty
              ? uiState.pendingVerificationEmail
              : _emailController.text.trim());

    return Scaffold(
      backgroundColor: AppColor.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(vertical: 20.h),
            child: ResponsiveCenter(
              maxContentWidth: 480,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton.icon(
                        onPressed: () => context.go(AppRoutes.welcome),
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          size: 18.sp.clamp(16.0, 20.0),
                        ),
                        label: const Text('Welcome Overview'),
                      ),
                      IconButton(
                        tooltip: isDark
                            ? 'Switch to Light Mode'
                            : 'Switch to Dark Mode',
                        onPressed: () => ref
                            .read(themeModeProvider.notifier)
                            .toggleLightDark(Theme.of(context).brightness),
                        icon: Icon(
                          isDark
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                          color: isDark ? AppColor.accent : AppColor.primary,
                          size: 21.sp.clamp(19.0, 24.0),
                        ),
                      ),
                    ],
                  ),
                  8.verticalSpace,
                  _buildHeader(),
                  20.verticalSpace,
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(22.r),
                    decoration: BoxDecoration(
                      color: AppColor.surface,
                      borderRadius: BorderRadius.circular(22.r),
                      border: Border.all(color: AppColor.cardBorder),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColor.shadow,
                          blurRadius: 24,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (effectiveMode == AuthFormMode.signIn ||
                              effectiveMode == AuthFormMode.register) ...[
                            _buildModeSegmentedToggle(effectiveMode),
                            18.verticalSpace,
                          ],
                          if (uiState.errorMessage != null) ...[
                            _buildBanner(
                              message: uiState.errorMessage!,
                              isError: true,
                            ),
                            14.verticalSpace,
                          ],
                          if (uiState.infoMessage != null) ...[
                            _buildBanner(
                              message: uiState.infoMessage!,
                              isError: false,
                            ),
                            14.verticalSpace,
                          ],
                          CustomAnimatedSwitcher(
                            child: switch (effectiveMode) {
                              AuthFormMode.signIn => _buildSignInBody(uiState),
                              AuthFormMode.register =>
                                _buildRegisterBody(uiState),
                              AuthFormMode.forgotPassword =>
                                _buildForgotPasswordBody(uiState),
                              AuthFormMode.resetPassword =>
                                _buildResetPasswordBody(uiState),
                              AuthFormMode.verifyEmail =>
                                _buildVerifyEmailBody(uiState, pendingEmail),
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  18.verticalSpace,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        size: 15.sp.clamp(14.0, 17.0),
                        color: AppColor.primary,
                      ),
                      6.horizontalSpace,
                      Flexible(
                        child: Text(
                          'Secured with Supabase Auth & Row Level Security',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5.sp.clamp(11.0, 13.5),
                            fontWeight: FontWeight.w600,
                            color: AppColor.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          width: 60.r.clamp(52.0, 68.0),
          height: 60.r.clamp(52.0, 68.0),
          decoration: BoxDecoration(
            gradient: AppColor.primaryGradient,
            borderRadius: BorderRadius.circular(18.r),
          ),
          child: Icon(
            Icons.psychology_alt_rounded,
            color: AppColor.textOnPrimary,
            size: 32.sp.clamp(26.0, 36.0),
          ),
        ),
        12.verticalSpace,
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontSize: 24.sp.clamp(21.0, 28.0),
              fontWeight: FontWeight.w800,
              color: AppColor.primary,
            ),
            children: const [
              TextSpan(text: 'Learn'),
              TextSpan(
                text: 'ova',
                style: TextStyle(color: AppColor.accent),
              ),
            ],
          ),
        ),
        4.verticalSpace,
        Text(
          'AI Career Recommendation & Talent Ecosystem',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5.sp.clamp(12.0, 14.5),
            color: AppColor.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildModeSegmentedToggle(AuthFormMode activeMode) {
    final isSignIn = activeMode == AuthFormMode.signIn;
    return Container(
      padding: EdgeInsets.all(4.r),
      decoration: BoxDecoration(
        color: AppColor.surfaceLight,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => ref
                  .read(authFormUiProvider.notifier)
                  .setMode(AuthFormMode.signIn),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(vertical: 10.h),
                decoration: BoxDecoration(
                  color: isSignIn ? AppColor.primary : AppColor.transparent,
                  borderRadius: BorderRadius.circular(11.r),
                ),
                child: Center(
                  child: Text(
                    'Sign In',
                    style: TextStyle(
                      fontSize: 13.sp.clamp(12.0, 15.0),
                      fontWeight: FontWeight.w700,
                      color: isSignIn
                          ? AppColor.textOnPrimary
                          : AppColor.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => ref
                  .read(authFormUiProvider.notifier)
                  .setMode(AuthFormMode.register),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(vertical: 10.h),
                decoration: BoxDecoration(
                  color: !isSignIn ? AppColor.primary : AppColor.transparent,
                  borderRadius: BorderRadius.circular(11.r),
                ),
                child: Center(
                  child: Text(
                    'Create Account',
                    style: TextStyle(
                      fontSize: 13.sp.clamp(12.0, 15.0),
                      fontWeight: FontWeight.w700,
                      color: !isSignIn
                          ? AppColor.textOnPrimary
                          : AppColor.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBanner({required String message, required bool isError}) {
    final bg = isError ? AppColor.missingLight : AppColor.masteredLight;
    final fg = isError ? AppColor.missing : AppColor.mastered;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            color: fg,
            size: 18.sp.clamp(16.0, 20.0),
          ),
          8.horizontalSpace,
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.5.sp.clamp(12.0, 14.0),
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignInBody(AuthFormUiState uiState) {
    return Column(
      key: const ValueKey('auth_sign_in'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LearnovaTextField(
          fieldId: 'signin_email',
          label: 'Email Address',
          hintText: 'student@university.edu',
          controller: _emailController,
          prefixIcon: Icons.alternate_email_rounded,
          keyboardType: TextInputType.emailAddress,
          validator: _validateEmail,
        ),
        14.verticalSpace,
        LearnovaTextField(
          fieldId: 'signin_password',
          label: 'Password',
          hintText: 'Enter your password',
          controller: _passwordController,
          prefixIcon: Icons.lock_outline_rounded,
          isPassword: true,
          textInputAction: TextInputAction.done,
          validator: _validatePassword,
          onFieldSubmitted: (_) => _handleSignIn(),
        ),
        6.verticalSpace,
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => ref
                .read(authFormUiProvider.notifier)
                .setMode(AuthFormMode.forgotPassword),
            child: Text(
              'Forgot Password?',
              style: TextStyle(
                fontSize: 12.sp.clamp(11.5, 14.0),
                fontWeight: FontWeight.w700,
                color: AppColor.primary,
              ),
            ),
          ),
        ),
        8.verticalSpace,
        LearnovaPrimaryButton(
          id: 'submit_sign_in_btn',
          label: 'Sign In to Learnova',
          trailingIcon: Icons.arrow_forward_rounded,
          isLoading: uiState.isSubmitting,
          onPressed: _handleSignIn,
        ),
      ],
    );
  }

  Widget _buildRegisterBody(AuthFormUiState uiState) {
    final isStudent = uiState.selectedRole == UserRole.student;
    return Column(
      key: const ValueKey('auth_register'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select Your Account Role',
          style: TextStyle(
            fontSize: 12.5.sp.clamp(12.0, 14.5),
            fontWeight: FontWeight.w700,
            color: AppColor.textPrimary,
          ),
        ),
        8.verticalSpace,
        Row(
          children: [
            Expanded(
              child: _RoleOptionCard(
                title: 'Student',
                subtitle: 'Career AI & Jobs',
                icon: Icons.school_outlined,
                isSelected: isStudent,
                onTap: () => ref
                    .read(authFormUiProvider.notifier)
                    .setRole(UserRole.student),
              ),
            ),
            10.horizontalSpace,
            Expanded(
              child: _RoleOptionCard(
                title: 'Recruiter',
                subtitle: 'Hire Verified Talent',
                icon: Icons.business_center_outlined,
                isSelected: !isStudent,
                onTap: () => ref
                    .read(authFormUiProvider.notifier)
                    .setRole(UserRole.recruiter),
              ),
            ),
          ],
        ),
        if (!isStudent) ...[
          10.verticalSpace,
          Container(
            padding: EdgeInsets.all(10.r),
            decoration: BoxDecoration(
              color: AppColor.recruiterSubtle,
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  size: 16.sp.clamp(15.0, 18.0),
                  color: AppColor.recruiterAccent,
                ),
                8.horizontalSpace,
                Expanded(
                  child: Text(
                    'Recruiter accounts undergo administrator verification before publishing public jobs or viewing candidate CVs.',
                    style: TextStyle(
                      fontSize: 11.5.sp.clamp(11.0, 13.0),
                      color: AppColor.recruiterAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        14.verticalSpace,
        LearnovaTextField(
          fieldId: 'register_full_name',
          label: isStudent ? 'Full Name' : 'Your Full Name',
          hintText: isStudent ? 'e.g. Nusrat Jahan' : 'e.g. Tanvir Ahmed',
          controller: _fullNameController,
          prefixIcon: Icons.person_outline_rounded,
          validator: (v) => (v == null || v.trim().length < 2)
              ? 'Please enter your full name.'
              : null,
        ),
        14.verticalSpace,
        LearnovaTextField(
          fieldId: 'register_email',
          label: isStudent ? 'University or Personal Email' : 'Work Email',
          hintText: isStudent ? 'student@university.edu' : 'talent@company.com',
          controller: _emailController,
          prefixIcon: Icons.alternate_email_rounded,
          keyboardType: TextInputType.emailAddress,
          validator: _validateEmail,
        ),
        14.verticalSpace,
        LearnovaTextField(
          fieldId: 'register_password',
          label: 'Password',
          hintText: 'Minimum 6 characters',
          controller: _passwordController,
          prefixIcon: Icons.lock_outline_rounded,
          isPassword: true,
          validator: _validatePassword,
        ),
        14.verticalSpace,
        LearnovaTextField(
          fieldId: 'register_confirm_password',
          label: 'Confirm Password',
          hintText: 'Re-enter your password',
          controller: _confirmPasswordController,
          prefixIcon: Icons.lock_person_outlined,
          isPassword: true,
          textInputAction: TextInputAction.done,
          validator: (value) {
            if (value != _passwordController.text) {
              return 'Passwords do not match.';
            }
            return null;
          },
          onFieldSubmitted: (_) => _handleRegister(),
        ),
        18.verticalSpace,
        LearnovaPrimaryButton(
          id: 'submit_register_btn',
          label: isStudent
              ? 'Create Student Account'
              : 'Create Recruiter Account',
          trailingIcon: Icons.person_add_alt_1_rounded,
          isLoading: uiState.isSubmitting,
          onPressed: _handleRegister,
        ),
      ],
    );
  }

  Widget _buildForgotPasswordBody(AuthFormUiState uiState) {
    return Column(
      key: const ValueKey('auth_forgot_pw'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Reset Your Password',
          style: TextStyle(
            fontSize: 17.sp.clamp(16.0, 20.0),
            fontWeight: FontWeight.w800,
            color: AppColor.textPrimary,
          ),
        ),
        6.verticalSpace,
        Text(
          'Enter your registered email address and we will send a secure password recovery link.',
          style: TextStyle(
            fontSize: 12.5.sp.clamp(12.0, 14.5),
            color: AppColor.textSecondary,
          ),
        ),
        16.verticalSpace,
        LearnovaTextField(
          fieldId: 'forgot_email',
          label: 'Registered Email',
          hintText: 'student@university.edu',
          controller: _emailController,
          prefixIcon: Icons.mail_outline_rounded,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
        ),
        18.verticalSpace,
        LearnovaPrimaryButton(
          id: 'submit_forgot_pw_btn',
          label: 'Send Reset Instructions',
          leadingIcon: Icons.send_rounded,
          isLoading: uiState.isSubmitting,
          onPressed: _handleForgotPassword,
        ),
        10.verticalSpace,
        LearnovaOutlinedButton(
          id: 'back_to_signin_from_forgot',
          label: 'Back to Sign In',
          onPressed: () => ref
              .read(authFormUiProvider.notifier)
              .setMode(AuthFormMode.signIn),
        ),
      ],
    );
  }

  Widget _buildResetPasswordBody(AuthFormUiState uiState) {
    return Column(
      key: const ValueKey('auth_reset_pw'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Set a New Password',
          style: TextStyle(
            fontSize: 17.sp.clamp(16.0, 20.0),
            fontWeight: FontWeight.w800,
            color: AppColor.textPrimary,
          ),
        ),
        14.verticalSpace,
        LearnovaTextField(
          fieldId: 'new_password',
          label: 'New Password',
          hintText: 'Minimum 6 characters',
          controller: _passwordController,
          prefixIcon: Icons.lock_reset_rounded,
          isPassword: true,
          validator: _validatePassword,
        ),
        14.verticalSpace,
        LearnovaTextField(
          fieldId: 'confirm_new_password',
          label: 'Confirm New Password',
          hintText: 'Re-enter new password',
          controller: _confirmPasswordController,
          prefixIcon: Icons.lock_outline_rounded,
          isPassword: true,
          validator: (v) =>
              v != _passwordController.text ? 'Passwords do not match.' : null,
        ),
        18.verticalSpace,
        LearnovaPrimaryButton(
          id: 'save_new_password_btn',
          label: 'Update Password',
          isLoading: uiState.isSubmitting,
          onPressed: _handleResetPassword,
        ),
      ],
    );
  }

  Widget _buildVerifyEmailBody(AuthFormUiState uiState, String pendingEmail) {
    return Column(
      key: const ValueKey('auth_verify_email'),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: EdgeInsets.all(16.r),
          decoration: BoxDecoration(
            color: AppColor.primarySubtle,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.mark_email_unread_outlined,
            size: 34.sp.clamp(28.0, 40.0),
            color: AppColor.primary,
          ),
        ),
        14.verticalSpace,
        Text(
          'Verify Your Email Address',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 17.sp.clamp(16.0, 20.0),
            fontWeight: FontWeight.w800,
            color: AppColor.textPrimary,
          ),
        ),
        8.verticalSpace,
        Text(
          pendingEmail.isNotEmpty
              ? 'Open the confirmation link sent to $pendingEmail, then sign in below.'
              : 'Open the confirmation link sent to your inbox, then sign in below.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.sp.clamp(12.0, 14.5),
            color: AppColor.textSecondary,
            height: 1.45,
          ),
        ),
        18.verticalSpace,
        LearnovaPrimaryButton(
          id: 'verified_continue_signin_btn',
          label: 'Proceed to Sign In',
          leadingIcon: Icons.login_rounded,
          onPressed: () {
            ref.read(authFormUiProvider.notifier).setMode(AuthFormMode.signIn);
          },
        ),
        10.verticalSpace,
        LearnovaOutlinedButton(
          id: 'resend_verification_btn',
          label: 'Resend Verification Email',
          leadingIcon: Icons.refresh_rounded,
          isLoading: uiState.isSubmitting,
          onPressed: () => _handleResendVerification(pendingEmail),
        ),
      ],
    );
  }
}

class _RoleOptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleOptionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.all(12.r),
        decoration: BoxDecoration(
          color: isSelected ? AppColor.primarySubtle : AppColor.surface,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: isSelected ? AppColor.primary : AppColor.cardBorder,
            width: isSelected ? 1.6 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  icon,
                  color: isSelected ? AppColor.primary : AppColor.textSecondary,
                  size: 20.sp.clamp(18.0, 22.0),
                ),
                if (isSelected)
                  Icon(
                    Icons.check_circle_rounded,
                    color: AppColor.primary,
                    size: 16.sp.clamp(15.0, 18.0),
                  ),
              ],
            ),
            8.verticalSpace,
            Text(
              title,
              style: TextStyle(
                fontSize: 13.5.sp.clamp(12.5, 15.5),
                fontWeight: FontWeight.w700,
                color: AppColor.textPrimary,
              ),
            ),
            2.verticalSpace,
            Text(
              subtitle,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.sp.clamp(10.5, 12.5),
                color: AppColor.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
