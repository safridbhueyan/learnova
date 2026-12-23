import 'dart:async';
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/errors/result.dart';
import '../../domain/entities/app_user_profile.dart';
import '../../domain/entities/auth_session_state.dart';
import '../../domain/repositories/auth_repository.dart';

class SupabaseAuthRepository implements AuthRepository {
  final SupabaseClient? _client;

  const SupabaseAuthRepository(this._client);

  @override
  Stream<AuthSessionState> watchSessionChanges() {
    final client = _client;
    if (client == null) {
      return const Stream<AuthSessionState>.empty();
    }

    return client.auth.onAuthStateChange.asyncMap((authState) async {
      final event = authState.event;
      final session = authState.session;

      if (event == AuthChangeEvent.passwordRecovery) {
        return AuthPasswordRecoveryRequired(
          email: session?.user.email ?? '',
        );
      }

      if (event == AuthChangeEvent.signedOut || session == null) {
        return const AuthUnauthenticated();
      }

      return _resolveAuthenticatedUser(session.user);
    });
  }

  @override
  Future<Result<AuthSessionState>> resolveCurrentSession() async {
    final client = _client;
    if (client == null) {
      return const Success(AuthUnauthenticated());
    }

    try {
      final session = client.auth.currentSession;
      final user = client.auth.currentUser;
      if (session == null || user == null) {
        return const Success(AuthUnauthenticated());
      }

      final resolved = await _resolveAuthenticatedUser(user);
      return Success(resolved);
    } on AuthException catch (e) {
      return FailureResult(
        AuthFailure(message: e.message, code: e.code, cause: e),
      );
    } on SocketException catch (e) {
      return FailureResult(NetworkFailure(cause: e));
    } catch (e) {
      return FailureResult(UnexpectedFailure(cause: e));
    }
  }

  @override
  Future<Result<AuthSessionState>> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
  }) async {
    final client = _client;
    if (client == null) {
      return const FailureResult(
        BackendNotConfiguredFailure(
          serviceName: 'Supabase Auth',
          message:
              'Supabase client is not initialized. Check your SUPABASE_URL and publishable key.',
        ),
      );
    }

    if (role == UserRole.admin) {
      return const FailureResult(
        UnauthorizedRoleFailure(
          message: 'Administrator accounts cannot be self-registered.',
        ),
      );
    }

    try {
      final response = await client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': fullName.trim(),
          'role': role.dbValue,
          'onboarding_completed': false,
        },
      );

      final user = response.user;
      if (user == null) {
        return const FailureResult(
          AuthFailure(message: 'Registration did not return a user record.'),
        );
      }

      // When Supabase "Confirm email" is enabled, session is null until verified.
      // Note: GoTrue also returns empty identities when email already exists under obfuscation.
      if (user.identities != null && user.identities!.isEmpty) {
        return const FailureResult(
          AuthFailure(
            message:
                'An account with this email already exists. Please sign in instead.',
            code: 'user_already_exists',
          ),
        );
      }

      if (response.session == null) {
        return Success(
          AuthEmailVerificationPending(
            email: email.trim(),
            requestedRole: role,
          ),
        );
      }

      final state = await _resolveAuthenticatedUser(user);
      return Success(state);
    } on AuthException catch (e) {
      return FailureResult(
        AuthFailure(message: _friendlyAuthError(e), code: e.code, cause: e),
      );
    } on SocketException catch (e) {
      return FailureResult(NetworkFailure(cause: e));
    } catch (e) {
      if (_isNetworkLookupError(e)) {
        return FailureResult(
          NetworkFailure(
            message:
                'Unable to reach Learnova Cloud (DNS/network unavailable on this device or emulator). Check your internet connection or toggle Wi-Fi / Cold Boot the Android Emulator.',
            cause: e,
          ),
        );
      }
      return FailureResult(
        UnexpectedFailure(
          message: 'Unable to complete registration. Please try again.',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<AuthSessionState>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final client = _client;
    if (client == null) {
      return const FailureResult(
        BackendNotConfiguredFailure(
          serviceName: 'Supabase Auth',
          message:
              'Supabase client is not initialized. Check your SUPABASE_URL and publishable key.',
        ),
      );
    }

    try {
      final response = await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final user = response.user;
      if (user == null || response.session == null) {
        return const FailureResult(
          AuthFailure(message: 'Sign-in failed to establish an active session.'),
        );
      }

      final state = await _resolveAuthenticatedUser(user);
      return Success(state);
    } on AuthException catch (e) {
      final lower = e.message.toLowerCase();
      if (lower.contains('email not confirmed') ||
          e.code == 'email_not_confirmed') {
        return Success(
          AuthEmailVerificationPending(
            email: email.trim(),
            requestedRole: UserRole.student,
          ),
        );
      }
      return FailureResult(
        AuthFailure(message: _friendlyAuthError(e), code: e.code, cause: e),
      );
    } on SocketException catch (e) {
      return FailureResult(NetworkFailure(cause: e));
    } catch (e) {
      if (_isNetworkLookupError(e)) {
        return FailureResult(
          NetworkFailure(
            message:
                'Unable to reach Learnova Cloud (DNS/network unavailable on this device or emulator). Check your internet connection or toggle Wi-Fi / Cold Boot the Android Emulator.',
            cause: e,
          ),
        );
      }
      return FailureResult(
        UnexpectedFailure(
          message: 'Unable to sign in right now. Please check your connection.',
          cause: e,
        ),
      );
    }
  }

  @override
  Future<Result<void>> resendVerificationEmail({required String email}) async {
    final client = _client;
    if (client == null) {
      return const FailureResult(
        BackendNotConfiguredFailure(
          serviceName: 'Supabase Auth',
          message: 'Supabase client is not initialized.',
        ),
      );
    }

    try {
      await client.auth.resend(
        type: OtpType.signup,
        email: email.trim(),
      );
      return const Success(null);
    } on AuthException catch (e) {
      return FailureResult(
        AuthFailure(message: _friendlyAuthError(e), code: e.code, cause: e),
      );
    } on SocketException catch (e) {
      return FailureResult(NetworkFailure(cause: e));
    } catch (e) {
      return FailureResult(UnexpectedFailure(cause: e));
    }
  }

  @override
  Future<Result<void>> sendPasswordResetEmail({required String email}) async {
    final client = _client;
    if (client == null) {
      return const FailureResult(
        BackendNotConfiguredFailure(
          serviceName: 'Supabase Auth',
          message: 'Supabase client is not initialized.',
        ),
      );
    }

    try {
      await client.auth.resetPasswordForEmail(email.trim());
      return const Success(null);
    } on AuthException catch (e) {
      return FailureResult(
        AuthFailure(message: _friendlyAuthError(e), code: e.code, cause: e),
      );
    } on SocketException catch (e) {
      return FailureResult(NetworkFailure(cause: e));
    } catch (e) {
      return FailureResult(UnexpectedFailure(cause: e));
    }
  }

  @override
  Future<Result<AuthSessionState>> updatePassword({
    required String newPassword,
  }) async {
    final client = _client;
    if (client == null) {
      return const FailureResult(
        BackendNotConfiguredFailure(
          serviceName: 'Supabase Auth',
          message: 'Supabase client is not initialized.',
        ),
      );
    }

    try {
      final response = await client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      final user = response.user ?? client.auth.currentUser;
      if (user == null) {
        return const Success(AuthUnauthenticated());
      }
      final state = await _resolveAuthenticatedUser(user);
      return Success(state);
    } on AuthException catch (e) {
      return FailureResult(
        AuthFailure(message: _friendlyAuthError(e), code: e.code, cause: e),
      );
    } on SocketException catch (e) {
      return FailureResult(NetworkFailure(cause: e));
    } catch (e) {
      return FailureResult(UnexpectedFailure(cause: e));
    }
  }

  @override
  Future<Result<AuthSessionState>> markOnboardingCompleted() async {
    final client = _client;
    if (client == null) {
      return const FailureResult(
        BackendNotConfiguredFailure(
          serviceName: 'Supabase Auth',
          message: 'Supabase client is not initialized.',
        ),
      );
    }

    final currentUser = client.auth.currentUser;
    if (currentUser == null) {
      return const FailureResult(
        AuthFailure(message: 'No authenticated user session.'),
      );
    }

    try {
      try {
        await client
            .from('profiles')
            .update({'onboarding_completed': true})
            .eq('id', currentUser.id);
      } on PostgrestException catch (pgErr) {
        // Allow metadata fallback only when schema migration has not yet been applied
        if (pgErr.code != 'PGRST205' && pgErr.code != '42P01') {
          return FailureResult(
            DatabaseFailure(
              message: pgErr.message,
              code: pgErr.code,
              cause: pgErr,
            ),
          );
        }
      }

      final updated = await client.auth.updateUser(
        UserAttributes(
          data: {
            ...?currentUser.userMetadata,
            'onboarding_completed': true,
          },
        ),
      );

      final resolved = await _resolveAuthenticatedUser(
        updated.user ?? currentUser,
      );
      return Success(resolved);
    } on AuthException catch (e) {
      return FailureResult(
        AuthFailure(message: _friendlyAuthError(e), code: e.code, cause: e),
      );
    } on SocketException catch (e) {
      return FailureResult(NetworkFailure(cause: e));
    } catch (e) {
      return FailureResult(UnexpectedFailure(cause: e));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    final client = _client;
    if (client == null) {
      return const Success(null);
    }

    try {
      await client.auth.signOut();
      return const Success(null);
    } on AuthException catch (e) {
      return FailureResult(
        AuthFailure(message: _friendlyAuthError(e), code: e.code, cause: e),
      );
    } on SocketException catch (e) {
      return FailureResult(NetworkFailure(cause: e));
    } catch (e) {
      return FailureResult(UnexpectedFailure(cause: e));
    }
  }

  Future<AuthAuthenticated> _resolveAuthenticatedUser(User user) async {
    final client = _client!;
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final email = user.email ?? '';
    final fallbackName = (metadata['full_name'] as String?)?.trim();
    final safeFallbackName = (fallbackName != null && fallbackName.isNotEmpty)
        ? fallbackName
        : (email.contains('@') ? email.split('@').first : 'Learnova User');

    // Never grant admin role from client-writable user_metadata.
    final rawMetaRole = metadata['role'] as String?;
    final safeMetaRole = rawMetaRole == 'recruiter'
        ? UserRole.recruiter
        : UserRole.student;
    final metaOnboarding = metadata['onboarding_completed'] == true;

    try {
      final profileRow = await client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (profileRow == null) {
        return AuthAuthenticated(
          profile: AppUserProfile(
            id: user.id,
            email: email,
            fullName: safeFallbackName,
            role: safeMetaRole,
            onboardingCompleted:
                safeMetaRole != UserRole.student || metaOnboarding,
            emailConfirmed: user.emailConfirmedAt != null,
            recruiterVerificationStatus: safeMetaRole == UserRole.recruiter
                ? RecruiterVerificationStatus.pending
                : null,
          ),
        );
      }

      final dbRole = UserRole.fromDb(profileRow['role'] as String?);
      RecruiterVerificationStatus? recruiterStatus;
      String? companyId;

      if (dbRole == UserRole.recruiter) {
        final recruiterRow = await client
            .from('recruiter_profiles')
            .select('verification_status, company_id')
            .eq('user_id', user.id)
            .maybeSingle();
        recruiterStatus = RecruiterVerificationStatus.fromDb(
          recruiterRow?['verification_status'] as String?,
        );
        companyId = recruiterRow?['company_id'] as String?;
      }

      final dbFullName = (profileRow['full_name'] as String?)?.trim();
      final dbOnboarding = profileRow['onboarding_completed'] == true;

      return AuthAuthenticated(
        profile: AppUserProfile(
          id: user.id,
          email: (profileRow['email'] as String?) ?? email,
          fullName: (dbFullName != null && dbFullName.isNotEmpty)
              ? dbFullName
              : safeFallbackName,
          avatarUrl: profileRow['avatar_url'] as String?,
          role: dbRole,
          country: (profileRow['country'] as String?) ?? 'Bangladesh',
          preferredLanguage:
              (profileRow['preferred_language'] as String?) ?? 'en',
          onboardingCompleted:
              dbRole != UserRole.student || dbOnboarding || metaOnboarding,
          isActive: profileRow['is_active'] != false,
          emailConfirmed: user.emailConfirmedAt != null,
          recruiterVerificationStatus: recruiterStatus,
          companyId: companyId,
        ),
      );
    } on PostgrestException catch (pgErr) {
      final isMissingTable =
          pgErr.code == 'PGRST205' || pgErr.code == '42P01';
      return AuthAuthenticated(
        schemaMigrationPending: isMissingTable,
        profile: AppUserProfile(
          id: user.id,
          email: email,
          fullName: safeFallbackName,
          role: safeMetaRole,
          onboardingCompleted:
              safeMetaRole != UserRole.student || metaOnboarding,
          emailConfirmed: user.emailConfirmedAt != null,
          recruiterVerificationStatus: safeMetaRole == UserRole.recruiter
              ? RecruiterVerificationStatus.pending
              : null,
        ),
      );
    }
  }

  bool _isNetworkLookupError(Object e) {
    final text = e.toString().toLowerCase();
    return e is SocketException ||
        text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('clientexception') ||
        text.contains('connection refused') ||
        text.contains('network is unreachable');
  }

  String _friendlyAuthError(AuthException e) {
    if (_isNetworkLookupError(e)) {
      return 'Unable to reach Learnova Cloud (DNS/network unavailable on this device or emulator). Check your internet connection or toggle Wi-Fi / Cold Boot the Android Emulator.';
    }
    final lower = e.message.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Incorrect email or password. Please verify your credentials and try again.';
    }
    if (lower.contains('user already registered')) {
      return 'An account with this email already exists. Please sign in instead.';
    }
    if (lower.contains('rate limit') || e.statusCode == '429') {
      return 'Too many authentication attempts. Please wait a moment before trying again.';
    }
    return e.message;
  }
}
