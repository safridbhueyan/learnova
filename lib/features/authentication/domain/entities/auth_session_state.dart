import 'package:equatable/equatable.dart';
import '../../../../core/constants/enums.dart';
import 'app_user_profile.dart';

/// Represents the current lifecycle state of user authentication and session
/// bootstrap across Learnova.
sealed class AuthSessionState extends Equatable {
  const AuthSessionState();
}

/// Session is currently being restored or resolved.
final class AuthBootstrapping extends AuthSessionState {
  const AuthBootstrapping();

  @override
  List<Object?> get props => const [];
}

/// No authenticated user session exists.
final class AuthUnauthenticated extends AuthSessionState {
  const AuthUnauthenticated();

  @override
  List<Object?> get props => const [];
}

/// User registered successfully, and Supabase requires email confirmation
/// before granting an active JWT session.
final class AuthEmailVerificationPending extends AuthSessionState {
  final String email;
  final UserRole requestedRole;

  const AuthEmailVerificationPending({
    required this.email,
    required this.requestedRole,
  });

  @override
  List<Object?> get props => [email, requestedRole];
}

/// User opened a password-recovery deep link and should set a new password.
final class AuthPasswordRecoveryRequired extends AuthSessionState {
  final String email;

  const AuthPasswordRecoveryRequired({required this.email});

  @override
  List<Object?> get props => [email];
}

/// Active authenticated session with resolved [AppUserProfile].
///
/// [schemaMigrationPending] is `true` only when `auth.users` succeeded on the
/// live Supabase project while `public.profiles` has not yet been created via
/// `supabase/migrations/00001_initial_learnova_schema.sql`.
final class AuthAuthenticated extends AuthSessionState {
  final AppUserProfile profile;
  final bool schemaMigrationPending;

  const AuthAuthenticated({
    required this.profile,
    this.schemaMigrationPending = false,
  });

  @override
  List<Object?> get props => [profile, schemaMigrationPending];
}
