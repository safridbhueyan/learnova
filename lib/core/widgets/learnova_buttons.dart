import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../app/theme/app_colors.dart';
import '../../src/core/animations/app_animations.dart';

/// Primary CTA button with accessible touch target (>= 48dp), loading spinner,
/// and Riverpod-backed press feedback.
class LearnovaPrimaryButton extends StatelessWidget {
  final String id;
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final Color? backgroundColor;

  const LearnovaPrimaryButton({
    super.key,
    required this.id,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.leadingIcon,
    this.trailingIcon,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveOnTap = isLoading ? null : onPressed;
    final bg = backgroundColor ?? AppColor.primary;

    return BouncyScaleButton(
      id: id,
      onTap: effectiveOnTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: double.infinity,
        constraints: BoxConstraints(minHeight: 50.h.clamp(48.0, 60.0)),
        padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: effectiveOnTap == null ? bg.withValues(alpha: 0.55) : bg,
          borderRadius: BorderRadius.circular(14.r),
          boxShadow: effectiveOnTap == null
              ? const []
              : const [
                  BoxShadow(
                    color: AppColor.shadow,
                    blurRadius: 14,
                    offset: Offset(0, 6),
                  ),
                ],
        ),
        child: Center(
          child: isLoading
              ? SizedBox(
                  width: 22.r.clamp(18.0, 24.0),
                  height: 22.r.clamp(18.0, 24.0),
                  child: const CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: AppColor.textOnPrimary,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (leadingIcon != null) ...[
                      Icon(
                        leadingIcon,
                        size: 18.sp.clamp(16.0, 22.0),
                        color: AppColor.textOnPrimary,
                      ),
                      8.horizontalSpace,
                    ],
                    Flexible(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.sp.clamp(13.0, 17.0),
                          fontWeight: FontWeight.w700,
                          color: AppColor.textOnPrimary,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    if (trailingIcon != null) ...[
                      8.horizontalSpace,
                      Icon(
                        trailingIcon,
                        size: 18.sp.clamp(16.0, 22.0),
                        color: AppColor.textOnPrimary,
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

/// Outlined secondary action button following Learnova surface & border tokens.
class LearnovaOutlinedButton extends StatelessWidget {
  final String id;
  final String label;
  final VoidCallback? onPressed;
  final IconData? leadingIcon;
  final bool isLoading;

  const LearnovaOutlinedButton({
    super.key,
    required this.id,
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveOnTap = isLoading ? null : onPressed;
    return BouncyScaleButton(
      id: id,
      onTap: effectiveOnTap,
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(minHeight: 48.h.clamp(46.0, 58.0)),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 11.h),
        decoration: BoxDecoration(
          color: AppColor.surface,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: AppColor.cardBorder, width: 1.2),
        ),
        child: Center(
          child: isLoading
              ? SizedBox(
                  width: 20.r.clamp(16.0, 22.0),
                  height: 20.r.clamp(16.0, 22.0),
                  child: const CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: AppColor.primary,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (leadingIcon != null) ...[
                      Icon(
                        leadingIcon,
                        size: 18.sp.clamp(16.0, 20.0),
                        color: AppColor.primary,
                      ),
                      8.horizontalSpace,
                    ],
                    Flexible(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5.sp.clamp(12.5, 16.0),
                          fontWeight: FontWeight.w600,
                          color: AppColor.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Compact semantic badge pill for roles, verification statuses, and scores.
class LearnovaBadgePill extends StatelessWidget {
  final String label;
  final Color foregroundColor;
  final Color backgroundColor;
  final IconData? icon;

  const LearnovaBadgePill({
    super.key,
    required this.label,
    required this.foregroundColor,
    required this.backgroundColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13.sp.clamp(12.0, 15.0), color: foregroundColor),
            5.horizontalSpace,
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.sp.clamp(10.5, 13.0),
                fontWeight: FontWeight.w700,
                color: foregroundColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
