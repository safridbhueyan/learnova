import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/network/supabase_and_dio_providers.dart';
import '../../../../src/features/screens/main_navigation/provider/navigation_provider.dart';
import '../../../../src/features/screens/onboarding_qna/provider/onboarding_provider.dart';
import '../../../../src/features/screens/student_profile/provider/student_profile_provider.dart';
import '../data/repositories/supabase_auth_repository.dart';
import '../domain/entities/app_user_profile.dart';
import '../domain/entities/auth_session_state.dart';
import '../domain/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseAuthRepository(client);
});

class AuthController extends AsyncNotifier<AuthSessionState> {
  @override
  Future<AuthSessionState> build() async {
    final repo = ref.watch(authRepositoryProvider);

    final subscription = repo.watchSessionChanges().listen((nextSessionState) {
      state = AsyncData(nextSessionState);
      _syncLegacyProfileBridge(nextSessionState);
    });
    ref.onDispose(subscription.cancel);

    final initialResult = await repo.resolveCurrentSession();
    return initialResult.when(
      success: (sessionState) {
        _syncLegacyProfileBridge(sessionState);
        return sessionState;
      },
      failure: (_) => const AuthUnauthenticated(),
    );
  }

  Future<Result<AuthSessionState>> signIn({
    required String email,
    required String password,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    final result = await repo.signInWithEmail(email: email, password: password);
    result.when(
      success: (nextState) {
        state = AsyncData(nextState);
        _syncLegacyProfileBridge(nextState);
      },
      failure: (_) {},
    );
    return result;
  }

  Future<Result<AuthSessionState>> signUp({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    final result = await repo.signUpWithEmail(
      email: email,
      password: password,
      fullName: fullName,
      role: role,
    );
    result.when(
      success: (nextState) {
        state = AsyncData(nextState);
        _syncLegacyProfileBridge(nextState);
      },
      failure: (_) {},
    );
    return result;
  }

  Future<Result<void>> resendVerificationEmail(String email) {
    return ref.read(authRepositoryProvider).resendVerificationEmail(
          email: email,
        );
  }

  Future<Result<void>> sendPasswordResetEmail(String email) {
    return ref.read(authRepositoryProvider).sendPasswordResetEmail(
          email: email,
        );
  }

  Future<Result<AuthSessionState>> updatePassword(String newPassword) async {
    final repo = ref.read(authRepositoryProvider);
    final result = await repo.updatePassword(newPassword: newPassword);
    result.when(
      success: (nextState) {
        state = AsyncData(nextState);
        _syncLegacyProfileBridge(nextState);
      },
      failure: (_) {},
    );
    return result;
  }

  Future<Result<AuthSessionState>> markOnboardingCompleted() async {
    final repo = ref.read(authRepositoryProvider);
    final result = await repo.markOnboardingCompleted();
    result.when(
      success: (nextState) {
        state = AsyncData(nextState);
        _syncLegacyProfileBridge(nextState);
      },
      failure: (_) {},
    );
    return result;
  }

  Future<Result<AuthSessionState>> refreshSession() async {
    final repo = ref.read(authRepositoryProvider);
    final result = await repo.resolveCurrentSession();
    result.when(
      success: (nextState) {
        state = AsyncData(nextState);
        _syncLegacyProfileBridge(nextState);
      },
      failure: (_) {},
    );
    return result;
  }

  Future<void> signOut() async {
    final repo = ref.read(authRepositoryProvider);
    await repo.signOut();
    state = const AsyncData(AuthUnauthenticated());
    // Reset tab & onboarding state cleanly so a subsequent user never inherits stale state.
    ref.invalidate(navigationProvider);
    ref.invalidate(onboardingProvider);
    ref.invalidate(studentProfileProvider);
  }

  void _syncLegacyProfileBridge(AuthSessionState sessionState) {
    if (sessionState is AuthAuthenticated) {
      final profile = sessionState.profile;
      Future.microtask(() {
        ref.read(studentProfileProvider.notifier).syncAuthenticatedIdentity(
              name: profile.fullName,
              email: profile.email,
              avatarUrl: profile.avatarUrl,
            );
      });
    }
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AuthSessionState>(
      AuthController.new,
    );

/// Convenience derived provider returning the currently authenticated [AppUserProfile], if any.
final currentUserProfileProvider = Provider<AppUserProfile?>((ref) {
  final session = ref.watch(authControllerProvider).valueOrNull;
  if (session is AuthAuthenticated) {
    return session.profile;
  }
  return null;
});
