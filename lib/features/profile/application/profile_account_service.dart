import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errors/failures.dart';
import '../../../core/errors/result.dart';
import '../../../core/network/supabase_and_dio_providers.dart';
import '../../../src/features/screens/student_profile/provider/student_profile_provider.dart';
import '../../authentication/application/auth_controller.dart';

class ProfileSettingsUiState {
  final bool isUploadingAvatar;
  final bool isSaving;
  final bool isDiscoverableByRecruiters;
  final String? feedbackMessage;
  final bool isError;

  const ProfileSettingsUiState({
    this.isUploadingAvatar = false,
    this.isSaving = false,
    this.isDiscoverableByRecruiters = true,
    this.feedbackMessage,
    this.isError = false,
  });

  ProfileSettingsUiState copyWith({
    bool? isUploadingAvatar,
    bool? isSaving,
    bool? isDiscoverableByRecruiters,
    String? feedbackMessage,
    bool? isError,
    bool clearFeedback = false,
  }) {
    return ProfileSettingsUiState(
      isUploadingAvatar: isUploadingAvatar ?? this.isUploadingAvatar,
      isSaving: isSaving ?? this.isSaving,
      isDiscoverableByRecruiters:
          isDiscoverableByRecruiters ?? this.isDiscoverableByRecruiters,
      feedbackMessage: clearFeedback
          ? null
          : (feedbackMessage ?? this.feedbackMessage),
      isError: clearFeedback ? false : (isError ?? this.isError),
    );
  }
}

final profileSettingsProvider =
    NotifierProvider.autoDispose<ProfileSettingsNotifier, ProfileSettingsUiState>(
      ProfileSettingsNotifier.new,
    );

class ProfileSettingsNotifier
    extends AutoDisposeNotifier<ProfileSettingsUiState> {
  @override
  ProfileSettingsUiState build() => const ProfileSettingsUiState();

  void clearFeedback() {
    state = state.copyWith(clearFeedback: true);
  }

  /// Uploads a profile avatar to Supabase Storage `avatars` bucket and saves
  /// `avatar_url` to `public.profiles` + Auth metadata. Falls back smoothly to
  /// local file path preview when unauthenticated/offline.
  Future<Result<String>> uploadAvatar(String localFilePath) async {
    final file = File(localFilePath);
    if (!file.existsSync()) {
      return const FailureResult(
        ValidationFailure(message: 'Selected image file could not be read.'),
      );
    }

    state = state.copyWith(isUploadingAvatar: true, clearFeedback: true);

    final client = ref.read(supabaseClientProvider);
    final user = client?.auth.currentUser;

    // Immediate local visual feedback
    ref.read(studentProfileProvider.notifier).updateAvatarUrl(localFilePath);

    if (client == null || user == null) {
      state = state.copyWith(
        isUploadingAvatar: false,
        feedbackMessage: 'Profile photo updated locally.',
        isError: false,
      );
      return Success(localFilePath);
    }

    try {
      final sizeBytes = await file.length();
      if (sizeBytes > 5 * 1024 * 1024) {
        state = state.copyWith(
          isUploadingAvatar: false,
          feedbackMessage: 'Profile image must be 5 MB or smaller.',
          isError: true,
        );
        return const FailureResult(
          ValidationFailure(message: 'Profile image must be 5 MB or smaller.'),
        );
      }

      final ext = p.extension(localFilePath).toLowerCase();
      final safeExt = (ext == '.png' || ext == '.webp') ? ext : '.jpg';
      final contentType = safeExt == '.png'
          ? 'image/png'
          : (safeExt == '.webp' ? 'image/webp' : 'image/jpeg');
      final storagePath =
          '${user.id}/avatar_${DateTime.now().millisecondsSinceEpoch}$safeExt';

      await client.storage.from('avatars').upload(
            storagePath,
            file,
            fileOptions: FileOptions(contentType: contentType, upsert: true),
          );

      final publicUrl = client.storage.from('avatars').getPublicUrl(storagePath);

      try {
        await client
            .from('profiles')
            .update({'avatar_url': publicUrl})
            .eq('id', user.id);
      } catch (_) {}

      try {
        await client.auth.updateUser(
          UserAttributes(
            data: {...?user.userMetadata, 'avatar_url': publicUrl},
          ),
        );
      } catch (_) {}

      ref.read(studentProfileProvider.notifier).updateAvatarUrl(publicUrl);
      await ref.read(authControllerProvider.notifier).refreshSession();

      state = state.copyWith(
        isUploadingAvatar: false,
        feedbackMessage: 'Profile picture uploaded and synced!',
        isError: false,
      );
      return Success(publicUrl);
    } catch (e) {
      state = state.copyWith(
        isUploadingAvatar: false,
        feedbackMessage:
            'Saved photo locally (cloud upload pending: ${e.toString()})',
        isError: false,
      );
      return Success(localFilePath);
    }
  }

  /// Updates full name & academic profile fields in both Riverpod & Supabase.
  Future<Result<void>> updatePersonalAndAcademic({
    required String fullName,
    required String university,
    required String department,
    required String semester,
  }) async {
    final trimmedName = fullName.trim();
    if (trimmedName.length < 2) {
      return const FailureResult(
        ValidationFailure(message: 'Full name must be at least 2 characters.'),
      );
    }

    state = state.copyWith(isSaving: true, clearFeedback: true);

    ref.read(studentProfileProvider.notifier).updatePersonalName(trimmedName);
    ref.read(studentProfileProvider.notifier).updateAcademicInfo(
          university: university.trim(),
          department: department.trim(),
          semester: semester.trim(),
        );

    final client = ref.read(supabaseClientProvider);
    final user = client?.auth.currentUser;
    if (client != null && user != null) {
      try {
        await client
            .from('profiles')
            .update({'full_name': trimmedName})
            .eq('id', user.id);
      } catch (_) {}

      try {
        await client.auth.updateUser(
          UserAttributes(
            data: {...?user.userMetadata, 'full_name': trimmedName},
          ),
        );
      } catch (_) {}

      try {
        await client.from('student_profiles').upsert({
          'user_id': user.id,
          if (university.trim().isNotEmpty)
            'university_name_custom': university.trim(),
          if (department.trim().isNotEmpty)
            'department_name_custom': department.trim(),
        });
      } catch (_) {}

      await ref.read(authControllerProvider.notifier).refreshSession();
    }

    state = state.copyWith(
      isSaving: false,
      feedbackMessage: 'Profile details updated successfully.',
      isError: false,
    );
    return const Success(null);
  }

  /// Updates the user's login email address via Supabase Auth (triggers verification).
  Future<Result<void>> updateEmailAddress(String newEmail) async {
    final trimmed = newEmail.trim();
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(trimmed)) {
      return const FailureResult(
        ValidationFailure(message: 'Enter a valid email address.'),
      );
    }

    state = state.copyWith(isSaving: true, clearFeedback: true);

    final client = ref.read(supabaseClientProvider);
    if (client == null || client.auth.currentUser == null) {
      state = state.copyWith(
        isSaving: false,
        feedbackMessage: 'Sign in with Supabase to change your email address.',
        isError: true,
      );
      return const FailureResult(
        AuthFailure(message: 'No active Supabase session found.'),
      );
    }

    try {
      await client.auth.updateUser(UserAttributes(email: trimmed));
      state = state.copyWith(
        isSaving: false,
        feedbackMessage:
            'Confirmation link sent to $trimmed. Verify to complete the email change.',
        isError: false,
      );
      return const Success(null);
    } on AuthException catch (e) {
      state = state.copyWith(
        isSaving: false,
        feedbackMessage: e.message,
        isError: true,
      );
      return FailureResult(AuthFailure(message: e.message, code: e.code));
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        feedbackMessage: 'Unable to update email: $e',
        isError: true,
      );
      return FailureResult(UnexpectedFailure(cause: e));
    }
  }

  /// Updates the user's account password via Supabase Auth.
  Future<Result<void>> changePassword({
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (newPassword.length < 6) {
      return const FailureResult(
        ValidationFailure(
          message: 'New password must be at least 6 characters.',
        ),
      );
    }
    if (newPassword != confirmPassword) {
      return const FailureResult(
        ValidationFailure(message: 'Passwords do not match.'),
      );
    }

    state = state.copyWith(isSaving: true, clearFeedback: true);
    final result = await ref
        .read(authControllerProvider.notifier)
        .updatePassword(newPassword);

    return result.when(
      success: (_) {
        state = state.copyWith(
          isSaving: false,
          feedbackMessage: 'Password updated successfully!',
          isError: false,
        );
        return const Success(null);
      },
      failure: (err) {
        state = state.copyWith(
          isSaving: false,
          feedbackMessage: err.message,
          isError: true,
        );
        return FailureResult(err);
      },
    );
  }

  /// Updates recruiter discoverability privacy setting.
  Future<void> toggleDiscoverability(bool value) async {
    state = state.copyWith(isDiscoverableByRecruiters: value);
    final client = ref.read(supabaseClientProvider);
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      await client
          .from('student_profiles')
          .update({'is_discoverable_by_recruiters': value})
          .eq('user_id', user.id);
    } catch (_) {}
  }
}
