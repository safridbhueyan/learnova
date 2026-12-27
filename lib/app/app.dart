import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'router/app_router.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'theme/career_track_theme.dart';
import 'theme/theme_mode_provider.dart';

class LearnovaApp extends ConsumerWidget {
  const LearnovaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    final palette = ref.watch(activeCareerThemeProvider);
    final themeMode = ref.watch(themeModeProvider);
    AppColor.isDark = themeMode == ThemeMode.dark;

    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, _) {
        return MaterialApp.router(
          title: 'Learnova - AI Career Recommendation & Job Matching',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.fromPalette(palette),
          darkTheme: AppTheme.darkFromPalette(palette),
          themeMode: themeMode,
          themeAnimationDuration: const Duration(milliseconds: 350),
          themeAnimationCurve: Curves.easeOutCubic,
          routerConfig: router,
        );
      },
    );
  }
}
