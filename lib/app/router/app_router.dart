import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/enums.dart';
import '../../features/admin/presentation/screens/admin_portal_shell_screen.dart';
import '../../features/authentication/application/auth_controller.dart';
import '../../features/authentication/domain/entities/auth_session_state.dart';
import '../../features/authentication/presentation/screens/supabase_auth_screen.dart';
import '../../features/authentication/presentation/screens/welcome_screen.dart';
import '../../features/learning/presentation/screens/learn_hub_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/recruiter/presentation/screens/recruiter_portal_shell_screen.dart';
import '../../src/features/screens/ai_chatbot/ai_chatbot_screen.dart';
import '../../src/features/screens/ai_feedback/ai_feedback_screen.dart';
import '../../src/features/screens/career_recommendations/career_recommendations_screen.dart';
import '../../src/features/screens/dashboard/dashboard_screen.dart';
import '../../src/features/screens/job_matching/job_matching_screen.dart';
import '../../src/features/screens/marksheet/marksheet_screen.dart';
import '../../src/features/screens/onboarding_qna/onboarding_qna_screen.dart';
import '../../src/features/screens/result_analyzer/result_analyzer_screen.dart';
import '../../src/features/screens/splash/splash_screen.dart';
import '../../src/features/screens/student_profile/student_profile_screen.dart';
import 'app_routes.dart';
import 'student_shell_scaffold.dart';

/// Listenable bridge notifying [GoRouter] whenever authentication state updates.
class _RouterRefreshListenable extends ChangeNotifier {
  _RouterRefreshListenable(Ref ref) {
    ref.listen<AsyncValue<AuthSessionState>>(
      authControllerProvider,
      (_, _) => notifyListeners(),
    );
  }
}

/// Pure route-guard evaluation function (testable without widget tree).
String? evaluateLearnovaRedirect({
  required AsyncValue<AuthSessionState> authAsync,
  required String matchedLocation,
}) {
  final isPublicAuthRoute =
      matchedLocation == AppRoutes.welcome || matchedLocation == AppRoutes.auth;

  // Keep user on splash while initial session bootstrap is still resolving.
  if (authAsync.isLoading || authAsync.valueOrNull is AuthBootstrapping) {
    return matchedLocation == AppRoutes.splash ? null : AppRoutes.splash;
  }

  final session = authAsync.valueOrNull ?? const AuthUnauthenticated();

  switch (session) {
    case AuthBootstrapping():
      return matchedLocation == AppRoutes.splash ? null : AppRoutes.splash;

    case AuthUnauthenticated():
      if (isPublicAuthRoute) return null;
      return AppRoutes.welcome;

    case AuthEmailVerificationPending():
      if (matchedLocation == AppRoutes.auth) return null;
      return '${AppRoutes.auth}?mode=verify-email';

    case AuthPasswordRecoveryRequired():
      if (matchedLocation == AppRoutes.auth) return null;
      return '${AppRoutes.auth}?mode=reset-password';

    case AuthAuthenticated(:final profile):
      switch (profile.role) {
        case UserRole.admin:
          if (matchedLocation.startsWith(AppRoutes.adminHome) ||
              matchedLocation == AppRoutes.notifications) {
            return null;
          }
          return AppRoutes.adminHome;

        case UserRole.recruiter:
          if (matchedLocation.startsWith(AppRoutes.recruiterHome) ||
              matchedLocation == AppRoutes.notifications) {
            return null;
          }
          return AppRoutes.recruiterHome;

        case UserRole.student:
          if (!profile.onboardingCompleted) {
            return matchedLocation == AppRoutes.onboarding
                ? null
                : AppRoutes.onboarding;
          }
          // Student has completed onboarding: redirect away from auth/onboarding/recruiter/admin
          if (matchedLocation == AppRoutes.splash ||
              isPublicAuthRoute ||
              matchedLocation == AppRoutes.onboarding ||
              matchedLocation.startsWith(AppRoutes.recruiterHome) ||
              matchedLocation.startsWith(AppRoutes.adminHome)) {
            return AppRoutes.home;
          }
          return null;
      }
  }
}

final goRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = _RouterRefreshListenable(ref);
  ref.onDispose(refreshListenable.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final authAsync = ref.read(authControllerProvider);
      return evaluateLearnovaRedirect(
        authAsync: authAsync,
        matchedLocation: state.matchedLocation,
      );
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.auth,
        builder: (context, state) => SupabaseAuthScreen(
          initialModeParam: state.uri.queryParameters['mode'],
        ),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingQnaScreen(),
      ),

      // Student 5-Tab Main Shell (Home, Career, Learn, Jobs, Profile)
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return StudentShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.career,
                builder: (context, state) =>
                    const CareerRecommendationsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.learn,
                builder: (context, state) => const LearnHubScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.jobs,
                builder: (context, state) => const JobMatchingScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const StudentProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // Student Feature Sub-Routes
      GoRoute(
        path: AppRoutes.marksheets,
        builder: (context, state) => const MarksheetScreen(),
      ),
      GoRoute(
        path: AppRoutes.ocrScanner,
        builder: (context, state) => const ResultAnalyzerScreen(),
      ),
      GoRoute(
        path: AppRoutes.careerReadiness,
        builder: (context, state) => const AIFeedbackScreen(),
      ),
      GoRoute(
        path: AppRoutes.aiAdvisor,
        builder: (context, state) => const AIChatbotScreen(),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationsScreen(),
      ),

      // Recruiter & Admin Role Shells
      GoRoute(
        path: AppRoutes.recruiterHome,
        builder: (context, state) => const RecruiterPortalShellScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminHome,
        builder: (context, state) => const AdminPortalShellScreen(),
      ),
    ],
  );
});
