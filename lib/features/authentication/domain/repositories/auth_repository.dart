import '../../../../core/constants/enums.dart';
import '../../../../core/errors/result.dart';
import '../entities/auth_session_state.dart';

/// Domain contract for authentication and session lifecycle operations.
abstract interface class AuthRepository {
  /// Emits [AuthSessionState] updates whenever the underlying auth session changes.
  Stream<AuthSessionState> watchSessionChanges();

  /// Resolves the current session state on startup or manual refresh.
  Future<Result<AuthSessionState>> resolveCurrentSession();

  /// Registers a new Student or Recruiter account via email and password.
  Future<Result<AuthSessionState>> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
  });

  /// Authenticates an existing user with email and password.
  Future<Result<AuthSessionState>> signInWithEmail({
    required String email,
    required String password,
  });

  /// Resends the signup confirmation email.
  Future<Result<void>> resendVerificationEmail({required String email});

  /// Sends a password reset link / OTP email.
  Future<Result<void>> sendPasswordResetEmail({required String email});

  /// Updates the authenticated user's password during password recovery.
  Future<Result<AuthSessionState>> updatePassword({
    required String newPassword,
  });

  /// Marks onboarding completed in `public.profiles` (and auth user metadata fallback).
  Future<Result<AuthSessionState>> markOnboardingCompleted();

  /// Signs out of the current session across the device.
  Future<Result<void>> signOut();
}
