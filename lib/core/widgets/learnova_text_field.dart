import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../app/theme/app_colors.dart';

/// Riverpod family notifier controlling password field visibility without setState.
final _obscureFieldProvider = NotifierProvider.autoDispose
    .family<_ObscureFieldNotifier, bool, String>(_ObscureFieldNotifier.new);

class _ObscureFieldNotifier extends AutoDisposeFamilyNotifier<bool, String> {
  @override
  bool build(String arg) => true;

  void toggle() => state = !state;
}

class LearnovaTextField extends ConsumerWidget {
  final String fieldId;
  final String label;
  final String hintText;
  final TextEditingController controller;
  final IconData? prefixIcon;
  final bool isPassword;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final int maxLines;
  final bool enabled;

  const LearnovaTextField({
    super.key,
    required this.fieldId,
    required this.label,
    required this.hintText,
    required this.controller,
    this.prefixIcon,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.maxLines = 1,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isObscured = isPassword
        ? ref.watch(_obscureFieldProvider(fieldId))
        : false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5.sp.clamp(12.0, 14.5),
            fontWeight: FontWeight.w600,
            color: AppColor.textPrimary,
          ),
        ),
        6.verticalSpace,
        TextFormField(
          controller: controller,
          obscureText: isObscured,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          validator: validator,
          onChanged: onChanged,
          onFieldSubmitted: onFieldSubmitted,
          maxLines: isPassword ? 1 : maxLines,
          enabled: enabled,
          style: TextStyle(
            fontSize: 14.sp.clamp(13.0, 16.0),
            color: AppColor.textPrimary,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(
              fontSize: 13.sp.clamp(12.0, 15.0),
              color: AppColor.textMuted,
            ),
            prefixIcon: prefixIcon == null
                ? null
                : Icon(
                    prefixIcon,
                    size: 19.sp.clamp(17.0, 21.0),
                    color: AppColor.textSecondary,
                  ),
            suffixIcon: isPassword
                ? IconButton(
                    tooltip: isObscured ? 'Show password' : 'Hide password',
                    onPressed: () {
                      ref.read(_obscureFieldProvider(fieldId).notifier).toggle();
                    },
                    icon: Icon(
                      isObscured
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 19.sp.clamp(17.0, 21.0),
                      color: AppColor.textMuted,
                    ),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}
