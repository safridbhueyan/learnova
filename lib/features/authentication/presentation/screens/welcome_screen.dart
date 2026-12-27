import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/theme_mode_provider.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../../src/core/animations/app_animations.dart';

class _WelcomeSlide {
  final IconData icon;
  final String badge;
  final String title;
  final String description;

  const _WelcomeSlide({
    required this.icon,
    required this.badge,
    required this.title,
    required this.description,
  });
}

const List<_WelcomeSlide> _welcomeSlides = [
  _WelcomeSlide(
    icon: Icons.auto_graph_rounded,
    badge: 'ADAPTIVE ML ENGINE',
    title: 'Discover Your Best-Fit Tech Career Path',
    description:
        'Learnova analyses your semester-wise grades, technical interests, and hands-on skills to recommend three high-fit career tracks that evolve every semester.',
  ),
  _WelcomeSlide(
    icon: Icons.school_rounded,
    badge: 'STRUCTURED ROADMAPS',
    title: 'Master Skills From Beginner to Professional',
    description:
        'Follow curated modules, YouTube playlists, and server-graded assessments tailored to close your personal skill gaps with verified proficiency.',
  ),
  _WelcomeSlide(
    icon: Icons.work_outline_rounded,
    badge: 'INTELLIGENT JOB MATCHING',
    title: 'Connect With Verified Industry Recruiters',
    description:
        'See transparent compatibility breakdowns showing matched and missing skills for every internship and engineering role.',
  ),
];

final _welcomeSlideIndexProvider =
    NotifierProvider.autoDispose<_WelcomeSlideNotifier, int>(
      _WelcomeSlideNotifier.new,
    );

class _WelcomeSlideNotifier extends AutoDisposeNotifier<int> {
  @override
  int build() => 0;

  void setSlide(int index) => state = index.clamp(0, _welcomeSlides.length - 1);
}

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeIndex = ref.watch(_welcomeSlideIndexProvider);
    ref.watch(themeModeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: AppColor.background,
      body: Stack(
        children: [
          Positioned(
            top: -80.h,
            right: -60.w,
            child: Container(
              width: 240.w,
              height: 240.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColor.primary.withValues(alpha: 0.06),
              ),
            ),
          ),
          Positioned(
            bottom: -70.h,
            left: -50.w,
            child: Container(
              width: 220.w,
              height: 220.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColor.accent.withValues(alpha: 0.09),
              ),
            ),
          ),
          SafeArea(
            child: ResponsiveCenter(
              maxContentWidth: 560,
              padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 18.h),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: EdgeInsets.all(8.r),
                              decoration: BoxDecoration(
                                gradient: AppColor.primaryGradient,
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Icon(
                                Icons.psychology_alt_rounded,
                                color: AppColor.textOnPrimary,
                                size: 20.sp.clamp(18.0, 24.0),
                              ),
                            ),
                            10.horizontalSpace,
                            Flexible(
                              child: RichText(
                                overflow: TextOverflow.ellipsis,
                                text: TextSpan(
                                  style: TextStyle(
                                    fontSize: 20.sp.clamp(18.0, 24.0),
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
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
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
                          TextButton(
                            onPressed: () =>
                                context.go('${AppRoutes.auth}?mode=login'),
                            child: Text(
                              'Sign In',
                              style: TextStyle(
                                fontSize: 13.5.sp.clamp(13.0, 16.0),
                                fontWeight: FontWeight.w700,
                                color: AppColor.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  16.verticalSpace,
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: _welcomeSlides.length,
                      onPageChanged: (index) {
                        ref
                            .read(_welcomeSlideIndexProvider.notifier)
                            .setSlide(index);
                      },
                      itemBuilder: (context, index) {
                        final slide = _welcomeSlides[index];
                        return ScaleFadeEntrance(
                          child: Center(
                            child: SingleChildScrollView(
                              child: Container(
                                padding: EdgeInsets.all(24.r),
                                decoration: BoxDecoration(
                                  color: AppColor.surface,
                                  borderRadius: BorderRadius.circular(24.r),
                                  border: Border.all(color: AppColor.cardBorder),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: AppColor.shadow,
                                      blurRadius: 24,
                                      offset: Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 84.r.clamp(72.0, 96.0),
                                      height: 84.r.clamp(72.0, 96.0),
                                      decoration: const BoxDecoration(
                                        gradient: AppColor.heroGradient,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        slide.icon,
                                        size: 38.sp.clamp(32.0, 44.0),
                                        color: AppColor.textOnPrimary,
                                      ),
                                    ),
                                    18.verticalSpace,
                                    LearnovaBadgePill(
                                      label: slide.badge,
                                      foregroundColor: AppColor.accentSecondary,
                                      backgroundColor: AppColor.accentLight,
                                      icon: Icons.bolt_rounded,
                                    ),
                                    16.verticalSpace,
                                    Text(
                                      slide.title,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 21.sp.clamp(18.0, 26.0),
                                        fontWeight: FontWeight.w800,
                                        color: AppColor.textPrimary,
                                        height: 1.25,
                                      ),
                                    ),
                                    12.verticalSpace,
                                    Text(
                                      slide.description,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13.5.sp.clamp(12.5, 16.0),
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
                      },
                    ),
                  ),
                  16.verticalSpace,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_welcomeSlides.length, (index) {
                      final isSelected = index == activeIndex;
                      return GestureDetector(
                        onTap: () {
                          _pageController.animateToPage(
                            index,
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOutCubic,
                          );
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: EdgeInsets.symmetric(horizontal: 4.w),
                          width: isSelected ? 26.w : 8.w,
                          height: 8.h.clamp(6.0, 10.0),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColor.primary
                                : AppColor.cardBorder,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      );
                    }),
                  ),
                  22.verticalSpace,
                  LearnovaPrimaryButton(
                    id: 'welcome_start_journey_btn',
                    label: 'Start Your Journey',
                    trailingIcon: Icons.arrow_forward_rounded,
                    onPressed: () =>
                        context.go('${AppRoutes.auth}?mode=register'),
                  ),
                  12.verticalSpace,
                  LearnovaOutlinedButton(
                    id: 'welcome_sign_in_btn',
                    label: 'I Already Have an Account',
                    leadingIcon: Icons.login_rounded,
                    onPressed: () => context.go('${AppRoutes.auth}?mode=login'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
