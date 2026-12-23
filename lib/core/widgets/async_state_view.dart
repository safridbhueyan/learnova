import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../app/theme/app_colors.dart';
import '../errors/failures.dart';
import 'learnova_buttons.dart';

/// Skeleton placeholder block respecting reduced-motion preferences.
class LearnovaSkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;

  const LearnovaSkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width ?? double.infinity,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius.r),
        gradient: const LinearGradient(
          colors: [
            AppColor.shimmerBase,
            AppColor.shimmerHighlight,
            AppColor.shimmerBase,
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
    );
  }
}

/// Standardized skeleton list for async loading states.
class LearnovaSkeletonList extends StatelessWidget {
  final int itemCount;
  final double itemHeight;

  const LearnovaSkeletonList({
    super.key,
    this.itemCount = 3,
    this.itemHeight = 96,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        itemCount,
        (index) => Padding(
          padding: EdgeInsets.only(bottom: 12.h),
          child: LearnovaSkeletonBox(height: itemHeight.h, borderRadius: 16),
        ),
      ),
    );
  }
}

/// Standardized empty state view with optional call-to-action.
class LearnovaEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;

  const LearnovaEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.r),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(18.r),
              decoration: const BoxDecoration(
                color: AppColor.primarySubtle,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 34.sp.clamp(28.0, 40.0),
                color: AppColor.primary,
              ),
            ),
            16.verticalSpace,
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16.sp.clamp(15.0, 19.0),
                fontWeight: FontWeight.w700,
                color: AppColor.textPrimary,
              ),
            ),
            8.verticalSpace,
            Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.sp.clamp(12.0, 15.0),
                color: AppColor.textSecondary,
                height: 1.45,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              18.verticalSpace,
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 240),
                child: LearnovaPrimaryButton(
                  id: 'empty_state_cta_$title',
                  label: actionLabel!,
                  onPressed: onAction,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Standardized error state view with domain-aware messaging and retry CTA.
class LearnovaErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback? onRetry;

  const LearnovaErrorState({
    super.key,
    required this.error,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final message = error is Failure
        ? (error as Failure).message
        : error.toString();

    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.r),
        child: Container(
          padding: EdgeInsets.all(20.r),
          decoration: BoxDecoration(
            color: AppColor.surface,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: AppColor.missingLight, width: 1.4),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(14.r),
                decoration: const BoxDecoration(
                  color: AppColor.missingLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.error_outline_rounded,
                  size: 28.sp.clamp(24.0, 34.0),
                  color: AppColor.missing,
                ),
              ),
              14.verticalSpace,
              Text(
                'Something went wrong',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15.5.sp.clamp(14.5, 18.0),
                  fontWeight: FontWeight.w700,
                  color: AppColor.textPrimary,
                ),
              ),
              8.verticalSpace,
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5.sp.clamp(12.0, 14.5),
                  color: AppColor.textSecondary,
                  height: 1.45,
                ),
              ),
              if (onRetry != null) ...[
                16.verticalSpace,
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 200),
                  child: LearnovaOutlinedButton(
                    id: 'retry_error_btn',
                    label: 'Try Again',
                    leadingIcon: Icons.refresh_rounded,
                    onPressed: onRetry,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Unified wrapper enforcing loading, empty, error, and data states for all
/// asynchronous Riverpod providers (Section 3).
class LearnovaAsyncBuilder<T> extends StatelessWidget {
  final AsyncValue<T> value;
  final Widget Function(T data) dataBuilder;
  final bool Function(T data)? isEmpty;
  final Widget? emptyWidget;
  final Widget? loadingWidget;
  final VoidCallback? onRetry;

  const LearnovaAsyncBuilder({
    super.key,
    required this.value,
    required this.dataBuilder,
    this.isEmpty,
    this.emptyWidget,
    this.loadingWidget,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () => loadingWidget ?? const LearnovaSkeletonList(),
      error: (err, _) => LearnovaErrorState(error: err, onRetry: onRetry),
      data: (data) {
        if (isEmpty != null && isEmpty!(data)) {
          return emptyWidget ??
              const LearnovaEmptyState(
                icon: Icons.inbox_outlined,
                title: 'Nothing here yet',
                description: 'New records will appear here once available.',
              );
        }
        return dataBuilder(data);
      },
    );
  }
}
