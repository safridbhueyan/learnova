import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provider to manage press state for BouncyScaleButton without setState
final _buttonPressProvider =
    NotifierProvider.family<_ButtonPressNotifier, bool, String>(
      _ButtonPressNotifier.new,
    );

class _ButtonPressNotifier extends FamilyNotifier<bool, String> {
  @override
  bool build(String arg) => false;

  void setPressed(bool pressed) => state = pressed;
}

/// A wrapper widget that animates scale and opacity on entrance.
class ScaleFadeEntrance extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final Duration delay;
  final double startScale;
  final Curve curve;

  const ScaleFadeEntrance({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 520),
    this.delay = Duration.zero,
    this.startScale = 0.88,
    this.curve = Curves.easeOutBack,
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return child;
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: duration + delay,
      curve: curve,
      builder: (context, value, childWidget) {
        final opacity = value.clamp(0.0, 1.0);
        final scale = startScale + (1.0 - startScale) * value;

        return Opacity(
          opacity: opacity,
          child: Transform.scale(
            scale: scale,
            child: childWidget,
          ),
        );
      },
      child: child,
    );
  }
}

/// Staggered slide + fade + gentle scale entrance for heavy, polished choreography.
class SlideFadeEntrance extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final Duration delay;
  final Offset offset;
  final Curve curve;

  const SlideFadeEntrance({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 560),
    this.delay = Duration.zero,
    this.offset = const Offset(0, 34),
    this.curve = Curves.easeOutCubic,
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return child;
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: duration + delay,
      curve: curve,
      builder: (context, value, childWidget) {
        final t = value.clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(offset.dx * (1.0 - t), offset.dy * (1.0 - t)),
            child: Transform.scale(
              scale: 0.94 + (0.06 * t),
              child: childWidget,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

/// Continuous breathing glow halo for active unlocked nodes and hero CTAs.
class PulseGlowWrapper extends StatefulWidget {
  final Widget child;
  final Color glowColor;
  final double borderRadius;
  final bool enabled;

  const PulseGlowWrapper({
    super.key,
    required this.child,
    required this.glowColor,
    this.borderRadius = 20,
    this.enabled = true,
  });

  @override
  State<PulseGlowWrapper> createState() => _PulseGlowWrapperState();
}

class _PulseGlowWrapperState extends State<PulseGlowWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1650),
    );
    if (widget.enabled) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant PulseGlowWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.enabled && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!widget.enabled || disableMotion) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, childWidget) {
        final wave = Curves.easeInOut.transform(_controller.value);
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            boxShadow: [
              BoxShadow(
                color: widget.glowColor.withValues(alpha: 0.14 + wave * 0.24),
                blurRadius: 10 + wave * 18,
                spreadRadius: wave * 3.5,
              ),
            ],
          ),
          child: Transform.scale(
            scale: 1.0 + wave * 0.018,
            child: childWidget,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Horizontal shake animation triggered by incrementing [shakeKey].
class ShakeOnTrigger extends StatelessWidget {
  final int shakeKey;
  final Widget child;

  const ShakeOnTrigger({
    super.key,
    required this.shakeKey,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (shakeKey == 0 || (MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      return child;
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey('shake_$shakeKey'),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 420),
      builder: (context, value, childWidget) {
        final decay = 1.0 - value;
        final dx = math.sin(value * math.pi * 6) * 9.0 * decay;
        return Transform.translate(
          offset: Offset(dx, 0),
          child: childWidget,
        );
      },
      child: child,
    );
  }
}

/// Celebratory radial particle burst rendered whenever a student completes a tutorial.
class CelebrationBurstOverlay extends StatelessWidget {
  final int triggerId;
  final List<Color> colors;

  const CelebrationBurstOverlay({
    super.key,
    required this.triggerId,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    if (triggerId == 0 || (MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        key: ValueKey('burst_$triggerId'),
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 1100),
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) {
          if (progress >= 0.99) return const SizedBox.shrink();
          return CustomPaint(
            size: Size.infinite,
            painter: _BurstPainter(progress: progress, colors: colors),
          );
        },
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  final double progress;
  final List<Color> colors;

  const _BurstPainter({required this.progress, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.32);
    final maxRadius = math.min(size.width, size.height) * 0.55;
    final opacity = (1.0 - progress).clamp(0.0, 1.0);

    for (var i = 0; i < 28; i++) {
      final angle = (i / 28) * math.pi * 2;
      final speedScale = 0.65 + (i % 4) * 0.14;
      final dist = maxRadius * progress * speedScale;
      final gravityY = progress * progress * 65.0;
      final pos = Offset(
        center.dx + math.cos(angle) * dist,
        center.dy + math.sin(angle) * dist + gravityY,
      );
      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: opacity);
      final radius = (5.5 - (i % 3) * 1.2) * (1.0 - progress * 0.45);
      canvas.drawCircle(pos, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// A interactive pressable button that scales down on press and springs back on release.
class BouncyScaleButton extends ConsumerWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String id;
  final double pressedScale;

  const BouncyScaleButton({
    super.key,
    required this.child,
    required this.onTap,
    required this.id,
    this.pressedScale = 0.94,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPressed = ref.watch(_buttonPressProvider(id));
    final disableMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return GestureDetector(
      onTapDown: (_) {
        if (onTap != null) {
          ref.read(_buttonPressProvider(id).notifier).setPressed(true);
        }
      },
      onTapUp: (_) {
        if (onTap != null) {
          ref.read(_buttonPressProvider(id).notifier).setPressed(false);
          onTap!();
        }
      },
      onTapCancel: () {
        ref.read(_buttonPressProvider(id).notifier).setPressed(false);
      },
      child: AnimatedScale(
        scale: (!disableMotion && isPressed) ? pressedScale : 1.0,
        duration: disableMotion
            ? Duration.zero
            : const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: child,
      ),
    );
  }
}

/// Animated counting text that ticks up smoothly from 0 to target value
class AnimatedCountText extends StatelessWidget {
  final int targetValue;
  final String prefix;
  final String suffix;
  final TextStyle style;
  final Duration duration;

  const AnimatedCountText({
    super.key,
    required this.targetValue,
    this.prefix = '',
    this.suffix = '',
    required this.style,
    this.duration = const Duration(milliseconds: 1000),
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return Text('$prefix$targetValue$suffix', style: style);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: targetValue.toDouble()),
      duration: duration,
      curve: Curves.easeOutExpo,
      builder: (context, value, child) {
        return Text('$prefix${value.round()}$suffix', style: style);
      },
    );
  }
}

/// Smooth page switcher transition with scale & fade
class CustomAnimatedSwitcher extends StatelessWidget {
  final Widget child;

  const CustomAnimatedSwitcher({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final disableMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedSwitcher(
      duration: disableMotion
          ? Duration.zero
          : const Duration(milliseconds: 340),
      reverseDuration: disableMotion
          ? Duration.zero
          : const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (Widget child, Animation<double> animation) {
        final scaleAnimation = Tween<double>(
          begin: 0.94,
          end: 1.0,
        ).animate(animation);
        final fadeAnimation = Tween<double>(
          begin: 0.0,
          end: 1.0,
        ).animate(animation);

        return FadeTransition(
          opacity: fadeAnimation,
          child: ScaleTransition(
            scale: scaleAnimation,
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
