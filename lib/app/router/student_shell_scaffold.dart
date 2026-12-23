import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_colors.dart';

/// Main 5-tab Student navigation shell (Section 13: Home, Career, Learn, Jobs, Profile)
/// backed by GoRouter's [StatefulNavigationShell] to preserve scroll and tab state.
class StudentShellScaffold extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const StudentShellScaffold({
    super.key,
    required this.navigationShell,
  });

  static const List<({IconData icon, IconData activeIcon, String label})> _tabs =
      [
        (
          icon: Icons.home_outlined,
          activeIcon: Icons.home_rounded,
          label: 'Home',
        ),
        (
          icon: Icons.explore_outlined,
          activeIcon: Icons.explore_rounded,
          label: 'Career',
        ),
        (
          icon: Icons.menu_book_outlined,
          activeIcon: Icons.menu_book_rounded,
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
  Widget build(BuildContext context) {
    final currentIndex = navigationShell.currentIndex;

    return Scaffold(
      backgroundColor: AppColor.background,
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColor.surface,
          border: Border(top: BorderSide(color: AppColor.cardBorder)),
          boxShadow: [
            BoxShadow(
              color: AppColor.shadow,
              blurRadius: 18,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(_tabs.length, (index) {
                final item = _tabs[index];
                final isSelected = currentIndex == index;

                return Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14.r),
                    onTap: () => _onTap(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: EdgeInsets.symmetric(
                        vertical: 7.h,
                        horizontal: 4.w,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColor.primarySubtle
                            : AppColor.transparent,
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isSelected ? item.activeIcon : item.icon,
                            size: 22.sp.clamp(20.0, 25.0),
                            color: isSelected
                                ? AppColor.primary
                                : AppColor.textMuted,
                          ),
                          3.verticalSpace,
                          Text(
                            item.label,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.sp.clamp(10.0, 13.0),
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AppColor.primary
                                  : AppColor.textMuted,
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
    );
  }
}
