import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnova/app/app.dart';
import 'package:learnova/app/router/app_router.dart';
import 'package:learnova/app/router/app_routes.dart';
import 'package:learnova/core/constants/enums.dart';
import 'package:learnova/core/errors/failures.dart';
import 'package:learnova/core/errors/result.dart';
import 'package:learnova/features/authentication/application/auth_controller.dart';
import 'package:learnova/features/authentication/data/repositories/supabase_auth_repository.dart';
import 'package:learnova/features/authentication/domain/entities/app_user_profile.dart';
import 'package:learnova/features/authentication/domain/entities/auth_session_state.dart';
import 'package:learnova/features/authentication/domain/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

class _FakeAuthRepository implements AuthRepository {
  AuthSessionState currentState;
  final _controller = StreamController<AuthSessionState>.broadcast();

  _FakeAuthRepository(this.currentState);

  @override
  Stream<AuthSessionState> watchSessionChanges() => _controller.stream;

  @override
  Future<Result<AuthSessionState>> resolveCurrentSession() async =>
      Success(currentState);

  @override
  Future<Result<AuthSessionState>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return Success(currentState);
  }

  @override
  Future<Result<AuthSessionState>> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
  }) async {
    if (role == UserRole.admin) {
      return const FailureResult(UnauthorizedRoleFailure());
    }
    currentState = AuthEmailVerificationPending(
      email: email,
      requestedRole: role,
    );
    return Success(currentState);
  }

  @override
  Future<Result<void>> resendVerificationEmail({required String email}) async =>
      const Success(null);

  @override
  Future<Result<void>> sendPasswordResetEmail({required String email}) async =>
      const Success(null);

  @override
  Future<Result<AuthSessionState>> updatePassword({
    required String newPassword,
  }) async => Success(currentState);

  @override
  Future<Result<AuthSessionState>> markOnboardingCompleted() async =>
      Success(currentState);

  @override
  Future<Result<void>> signOut() async {
    currentState = const AuthUnauthenticated();
    return const Success(null);
  }
}

/// Minimal no-op dummy so we can verify admin self-registration rejection
/// before any network call is attempted in [SupabaseAuthRepository].
class _DummySupabaseClient extends Fake implements SupabaseClient {}

void main() {
  group('GoRouter role & authentication route guards', () {
    test('redirects unauthenticated users away from protected routes to /welcome', () {
      const auth = AsyncData<AuthSessionState>(AuthUnauthenticated());

      expect(
        evaluateLearnovaRedirect(
          authAsync: auth,
          matchedLocation: AppRoutes.home,
        ),
        AppRoutes.welcome,
      );
      expect(
        evaluateLearnovaRedirect(
          authAsync: auth,
          matchedLocation: AppRoutes.recruiterHome,
        ),
        AppRoutes.welcome,
      );
      expect(
        evaluateLearnovaRedirect(
          authAsync: auth,
          matchedLocation: AppRoutes.auth,
        ),
        isNull,
      );
    });

    test('enforces onboarding gate for new students and unlocks 5-tab routes once completed', () {
      const newStudent = AsyncData<AuthSessionState>(
        AuthAuthenticated(
          profile: AppUserProfile(
            id: 'stu-1',
            email: 'nusrat@uits.edu.bd',
            fullName: 'Nusrat Jahan',
            role: UserRole.student,
            onboardingCompleted: false,
          ),
        ),
      );

      expect(
        evaluateLearnovaRedirect(
          authAsync: newStudent,
          matchedLocation: AppRoutes.home,
        ),
        AppRoutes.onboarding,
      );

      const onboardedStudent = AsyncData<AuthSessionState>(
        AuthAuthenticated(
          profile: AppUserProfile(
            id: 'stu-1',
            email: 'nusrat@uits.edu.bd',
            fullName: 'Nusrat Jahan',
            role: UserRole.student,
            onboardingCompleted: true,
          ),
        ),
      );

      expect(
        evaluateLearnovaRedirect(
          authAsync: onboardedStudent,
          matchedLocation: AppRoutes.welcome,
        ),
        AppRoutes.home,
      );
      // Student cannot enter Recruiter or Admin consoles
      expect(
        evaluateLearnovaRedirect(
          authAsync: onboardedStudent,
          matchedLocation: AppRoutes.recruiterHome,
        ),
        AppRoutes.home,
      );
      expect(
        evaluateLearnovaRedirect(
          authAsync: onboardedStudent,
          matchedLocation: AppRoutes.adminHome,
        ),
        AppRoutes.home,
      );
      expect(
        evaluateLearnovaRedirect(
          authAsync: onboardedStudent,
          matchedLocation: AppRoutes.jobs,
        ),
        isNull,
      );
    });

    test('isolates Recruiter and Admin sessions to their respective portals', () {
      const recruiter = AsyncData<AuthSessionState>(
        AuthAuthenticated(
          profile: AppUserProfile(
            id: 'rec-1',
            email: 'hr@technova.io',
            fullName: 'Tanvir Ahmed',
            role: UserRole.recruiter,
            onboardingCompleted: true,
            recruiterVerificationStatus: RecruiterVerificationStatus.pending,
          ),
        ),
      );

      expect(
        evaluateLearnovaRedirect(
          authAsync: recruiter,
          matchedLocation: AppRoutes.home,
        ),
        AppRoutes.recruiterHome,
      );
      expect(
        evaluateLearnovaRedirect(
          authAsync: recruiter,
          matchedLocation: AppRoutes.adminHome,
        ),
        AppRoutes.recruiterHome,
      );

      const admin = AsyncData<AuthSessionState>(
        AuthAuthenticated(
          profile: AppUserProfile(
            id: 'adm-1',
            email: 'admin@learnova.app',
            fullName: 'Platform Admin',
            role: UserRole.admin,
            onboardingCompleted: true,
          ),
        ),
      );

      expect(
        evaluateLearnovaRedirect(
          authAsync: admin,
          matchedLocation: AppRoutes.home,
        ),
        AppRoutes.adminHome,
      );
    });
  });

  group('SupabaseAuthRepository security boundaries', () {
    test('blocks self-registration as UserRole.admin', () async {
      final repo = SupabaseAuthRepository(_DummySupabaseClient());
      final result = await repo.signUpWithEmail(
        email: 'attacker@example.com',
        password: 'password123',
        fullName: 'Escalation Attempt',
        role: UserRole.admin,
      );

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull, isA<UnauthorizedRoleFailure>());
    });
  });

  group('End-to-end navigation & 5-tab Student shell widget tests', () {
    testWidgets('navigates from Welcome CTA to Role-Aware Register screen', (
      tester,
    ) async {
      final fakeRepo = _FakeAuthRepository(const AuthUnauthenticated());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
          child: const LearnovaApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start Your Journey'));
      await tester.pumpAndSettle();

      expect(find.text('Select Your Account Role'), findsOneWidget);
      expect(find.text('Student'), findsOneWidget);
      expect(find.text('Recruiter'), findsOneWidget);
      expect(find.text('Create Student Account'), findsOneWidget);

      await tester.tap(find.text('Recruiter'));
      await tester.pumpAndSettle();

      expect(find.text('Create Recruiter Account'), findsOneWidget);
    });

    testWidgets('renders 5-tab Student Shell (Home, Career, Learn, Jobs, Profile) for authenticated student', (
      tester,
    ) async {
      final fakeRepo = _FakeAuthRepository(
        const AuthAuthenticated(
          profile: AppUserProfile(
            id: 'stu-42',
            email: 'nusrat@uits.edu.bd',
            fullName: 'Nusrat Jahan',
            role: UserRole.student,
            onboardingCompleted: true,
          ),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
          child: const LearnovaApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Verify all 5 required bottom navigation tabs (Section 13)
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Career'), findsOneWidget);
      expect(find.text('Learn'), findsOneWidget);
      expect(find.text('Jobs'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // Verify live authenticated student greeting on Bento Home & full name on Profile tab
      expect(find.text('Hello, Nusrat'), findsOneWidget);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Nusrat Jahan'), findsOneWidget);
    });
  });
}
