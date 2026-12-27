import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_colors.dart';
import '../theme/career_track_theme.dart';

/// Sleek Floating Obsidian Capsule Navigation Dock (`Home`, `Career`, `Learn`, `Jobs`, `Profile`).
/// Dynamically adopts the active career track's theme palette.
class StudentShellScaffold extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const StudentShellScaffold({
    super.key,
    required this.navigationShell,
  });

  static const List<({IconData icon, IconData activeIcon, String label})> _tabs =
      [
        (
          icon: Icons.grid_view_outlined,
          activeIcon: Icons.grid_view_rounded,
          label: 'Home',
        ),
        (
          icon: Icons.auto_awesome_outlined,
          activeIcon: Icons.auto_awesome_rounded,
          label: 'Career',
        ),
        (
          icon: Icons.layers_outlined,
          activeIcon: Icons.layers_rounded,
          label: 'Learn',
        ),
        (
          icon: Icons.work_outline_rounded,
          activeIcon: Icons.work_rounded,
          label: 'Jobs',
        ),
        (
          icon: Icons.person_outline_rounded,
          activeIcon: Icons.person_rounded,
          label: 'Profile',
        ),
      ];

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = navigationShell.currentIndex;
    final palette = ref.watch(activeCareerThemeProvider);
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: palette.background,
      extendBody: false,
      body: navigationShell,
      bottomNavigationBar: isKeyboardOpen
          ? null
          : Container(
        color: palette.background,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(14.w, 4.h, 14.w, 10.h),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: palette.primaryDark,
                borderRadius: BorderRadius.circular(26.r),
                boxShadow: [
                  BoxShadow(
                    color: palette.primaryDark.withValues(alpha: 0.22),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: List.generate(_tabs.length, (index) {
                  final item = _tabs[index];
                  final isSelected = currentIndex == index;

                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _onTap(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        padding: EdgeInsets.symmetric(
                          vertical: 8.h,
                          horizontal: 4.w,
                        ),
                        decoration: BoxDecoration(
                          gradient: isSelected ? palette.primaryGradient : null,
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSelected ? item.activeIcon : item.icon,
                              size: 20.sp.clamp(18.0, 23.0),
                              color: isSelected
                                  ? AppColor.textOnPrimary
                                  : AppColor.textMuted,
                            ),
                            3.verticalSpace,
                            Text(
                              item.label,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5.sp.clamp(9.5, 12.5),
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: isSelected
                                    ? AppColor.textOnPrimary
                                    : AppColor.textMuted,
                                letterSpacing: -0.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
