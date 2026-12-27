import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class PennyColors {
  static const lightBg = Color(0xFFF8FAFC);
  static const lightText = Color(0xFF090D16);
  static const darkBg = Color(0xFF060911);
  static const darkText = Color(0xFFF8FAFC);
  static const welcomeCanvas = Color(0xFF070B12);

  static const emerald = Color(0xFF10B981);
  static const emeraldDark = Color(0xFF059669);
  static const teal = Color(0xFF14B8A6);
  static const cyan = Color(0xFF06B6D4);
  static const rose = Color(0xFFEF4444);
  static const roseSoft = Color(0xFFFB7185);
  static const amber = Color(0xFFF59E0B);
  static const orange = Color(0xFFF97316);
  static const blue = Color(0xFF3B82F6);
  static const indigo = Color(0xFF6366F1);
  static const slateMuted = Color(0xFF64748B);
}

/// Comfortable medium-smooth spring curve matching cubic-bezier(0.16, 1, 0.3, 1).
const Curve kPennySpringCurve = Cubic(0.16, 1.0, 0.3, 1.0);

ThemeData buildPennyLightTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: PennyColors.lightBg,
    colorScheme: const ColorScheme.light(
      primary: PennyColors.emerald,
      secondary: PennyColors.teal,
      surface: Colors.white,
      error: PennyColors.rose,
    ),
    textTheme: ThemeData.light().textTheme.apply(
          bodyColor: PennyColors.lightText,
          displayColor: PennyColors.lightText,
        ),
  );
}

ThemeData buildPennyDarkTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: PennyColors.darkBg,
    colorScheme: const ColorScheme.dark(
      primary: PennyColors.emerald,
      secondary: PennyColors.teal,
      surface: Color(0xFF0C1220),
      error: PennyColors.rose,
    ),
    textTheme: ThemeData.dark().textTheme.apply(
          bodyColor: PennyColors.darkText,
          displayColor: PennyColors.darkText,
        ),
  );
}

/// Liquid Glass Surface optimized for 60/120fps scrolling & low battery drain.
/// Uses multi-stop frosted translucent sheen by default (`enableBlur = false`
/// for scrolling cards) and GPU-isolated BackdropFilter (`enableBlur = true`)
/// for stationary chrome / overlays.
class LiquidGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final Color? borderColor;
  final double blurSigma;
  final bool enableBlur;
  final VoidCallback? onTap;

  const LiquidGlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
    this.borderColor,
    this.blurSigma = 12,
    this.enableBlur = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = borderRadius ?? BorderRadius.circular(24);
    final defaultBorder = isDark
        ? Colors.white.withValues(alpha: 0.11)
        : Colors.white.withValues(alpha: 0.92);

    final decoration = BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [
                const Color(0xFF131D33).withValues(alpha: enableBlur ? 0.78 : 0.88),
                const Color(0xFF0B1120).withValues(alpha: enableBlur ? 0.82 : 0.92),
              ]
            : [
                Colors.white.withValues(alpha: enableBlur ? 0.82 : 0.92),
                const Color(0xFFF1F5F9).withValues(alpha: enableBlur ? 0.76 : 0.86),
              ],
      ),
      borderRadius: radius,
      border: Border.all(
        color: borderColor ?? defaultBorder,
        width: 1.1,
      ),
      boxShadow: [
        BoxShadow(
          color: isDark
              ? Colors.black.withValues(alpha: 0.36)
              : Colors.black.withValues(alpha: 0.045),
          blurRadius: isDark ? 20 : 14,
          offset: const Offset(0, 6),
        ),
      ],
    );

    final surface = Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: decoration,
      child: Material(
        type: MaterialType.transparency,
        child: child,
      ),
    );

    final Widget content = enableBlur
        ? ClipRRect(
            borderRadius: radius,
            child: RepaintBoundary(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                child: surface,
              ),
            ),
          )
        : ClipRRect(
            borderRadius: radius,
            child: surface,
          );

    if (onTap != null) {
      return BouncyTapWrapper(onTap: onTap!, child: content);
    }
    return content;
  }
}

class LiquidGlassPill extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final Color? borderColor;
  final bool enableBlur;

  const LiquidGlassPill({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
    this.borderColor,
    this.enableBlur = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = borderRadius ?? BorderRadius.circular(18);
    final pill = Container(
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  const Color(0xFF1A2540).withValues(alpha: 0.80),
                  const Color(0xFF11192C).withValues(alpha: 0.86),
                ]
              : [
                  Colors.white.withValues(alpha: 0.86),
                  const Color(0xFFF1F5F9).withValues(alpha: 0.82),
                ],
        ),
        borderRadius: radius,
        border: Border.all(
          color: borderColor ??
              (isDark
                  ? Colors.white.withValues(alpha: 0.11)
                  : Colors.white.withValues(alpha: 0.88)),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: child,
      ),
    );

    if (enableBlur) {
      return ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: pill,
        ),
      );
    }
    return ClipRRect(borderRadius: radius, child: pill);
  }
}

/// Interactive spring press wrapper with subtle haptic feedback
class BouncyTapWrapper extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double scaleDown;
  final bool enableHaptic;

  const BouncyTapWrapper({
    super.key,
    required this.child,
    required this.onTap,
    this.scaleDown = 0.96,
    this.enableHaptic = true,
  });

  @override
  State<BouncyTapWrapper> createState() => _BouncyTapWrapperState();
}

class _BouncyTapWrapperState extends State<BouncyTapWrapper> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        if (widget.enableHaptic) {
          HapticFeedback.selectionClick();
        }
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? widget.scaleDown : 1.0,
        duration: const Duration(milliseconds: 220),
        curve: const Cubic(0.34, 1.56, 0.64, 1),
        child: widget.child,
      ),
    );
  }
}

/// Ambient radial glow background — zero expensive multi-pass blur for max battery life.
class AmbientMeshBackground extends StatelessWidget {
  final Widget child;
  const AmbientMeshBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.sizeOf(context);

    return ColoredBox(
      color: isDark ? PennyColors.darkBg : PennyColors.lightBg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: IgnorePointer(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: -120,
                    right: -100,
                    child: _SoftRadialGlow(
                      size: 380,
                      color: PennyColors.emerald.withValues(alpha: isDark ? 0.14 : 0.16),
                    ),
                  ),
                  Positioned(
                    bottom: -120,
                    left: -100,
                    child: _SoftRadialGlow(
                      size: 400,
                      color: (isDark ? PennyColors.indigo : PennyColors.teal)
                          .withValues(alpha: isDark ? 0.14 : 0.14),
                    ),
                  ),
                  Positioned(
                    top: size.height * 0.32,
                    left: size.width * 0.15,
                    child: _SoftRadialGlow(
                      size: 280,
                      color: (isDark ? PennyColors.emeraldDark : PennyColors.cyan)
                          .withValues(alpha: isDark ? 0.08 : 0.10),
                    ),
                  ),
                ],
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _SoftRadialGlow extends StatelessWidget {
  final double size;
  final Color color;
  const _SoftRadialGlow({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color,
            color.withValues(alpha: color.a * 0.35),
            color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.45, 1.0],
        ),
      ),
    );
  }
}

/// Circular Portal Clipper — strictly ONE crisp circle expanding outward from `center`.
class CirclePortalClipper extends CustomClipper<Path> {
  final Offset center;
  final double radius;

  CirclePortalClipper({required this.center, required this.radius});

  @override
  Path getClip(Size size) {
    return Path()
      ..addOval(Rect.fromCircle(center: center, radius: math.max(0.0, radius)));
  }

  @override
  bool shouldReclip(CirclePortalClipper oldClipper) {
    return oldClipper.radius != radius || oldClipper.center != center;
  }
}

/// Inverted Circular Window Clipper — punches ONE growing circular window from `center`
/// out of the outgoing snapshot so the new theme reveals cleanly in one continuous circle.
class InverseCircleHoleClipper extends CustomClipper<Path> {
  final Offset center;
  final double radius;

  InverseCircleHoleClipper({required this.center, required this.radius});

  @override
  Path getClip(Size size) {
    final safeR = math.max(0.0, radius);
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(Rect.fromCircle(center: center, radius: safeR));
  }

  @override
  bool shouldReclip(InverseCircleHoleClipper oldClipper) {
    return oldClipper.radius != radius || oldClipper.center != center;
  }
}

/// Unified Single-Circle Radial Theme Transition Overlay:
/// 1) Preferred: punches ONE expanding circular portal out of the old-theme GPU snapshot
///    at medium smooth speed (`680ms`, `Cubic(0.16, 1, 0.3, 1)`), anchored cleanly to the
///    tapped toggle button with zero double-circles, zero stages, and minimal battery cost.
/// 2) Fallback (if snapshot unavailable): single tinted PennyWise radial veil wave.
class ThemeRadialPortalOverlay extends StatefulWidget {
  final Offset? origin;
  final bool targetDark;
  final int triggerCount;
  final ui.Image? outgoingSnapshot;
  final VoidCallback onTransitionComplete;

  const ThemeRadialPortalOverlay({
    super.key,
    required this.origin,
    required this.targetDark,
    required this.triggerCount,
    required this.outgoingSnapshot,
    required this.onTransitionComplete,
  });

  @override
  State<ThemeRadialPortalOverlay> createState() => _ThemeRadialPortalOverlayState();
}

class _ThemeRadialPortalOverlayState extends State<ThemeRadialPortalOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _curve;
  int _activeTrigger = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          widget.onTransitionComplete();
        }
      });
    _curve = CurvedAnimation(parent: _ctrl, curve: kPennySpringCurve);
  }

  @override
  void didUpdateWidget(covariant ThemeRadialPortalOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.triggerCount != oldWidget.triggerCount &&
        widget.triggerCount > 0 &&
        widget.origin != null) {
      _activeTrigger = widget.triggerCount;
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_activeTrigger == 0 || widget.origin == null || !_ctrl.isAnimating) {
      return const SizedBox.shrink();
    }

    final size = MediaQuery.sizeOf(context);
    final origin = widget.origin!;
    final dx = math.max(origin.dx, size.width - origin.dx);
    final dy = math.max(origin.dy, size.height - origin.dy);
    final maxR = math.sqrt(dx * dx + dy * dy) * 1.05;

    final snapshot = widget.outgoingSnapshot;

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _curve,
        builder: (context, _) {
          final radius = _curve.value * maxR;
          if (snapshot != null) {
            return ClipPath(
              clipper: InverseCircleHoleClipper(center: origin, radius: radius),
              child: SizedBox.expand(
                child: RawImage(
                  image: snapshot,
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.low,
                ),
              ),
            );
          }

          // Smooth single-circle fallback veil using PennyWise's Liquid Glass theme
          final fade = (1.0 - ((_ctrl.value - 0.55) / 0.45).clamp(0.0, 1.0));
          return Opacity(
            opacity: fade,
            child: ClipPath(
              clipper: CirclePortalClipper(center: origin, radius: radius),
              child: Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(
                      (origin.dx / size.width) * 2 - 1,
                      (origin.dy / size.height) * 2 - 1,
                    ),
                    radius: 1.3,
                    colors: widget.targetDark
                        ? const [Color(0xFF0C1824), PennyColors.darkBg]
                        : const [Color(0xFFECFDF5), PennyColors.lightBg],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Opens a bottom modal with a smooth spring slide + subtle scale from the bottom action
Future<T?> showPennySmoothSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 440),
    pageBuilder: (ctx, anim, secAnim) {
      return Align(
        alignment: Alignment.bottomCenter,
        child: Material(
          type: MaterialType.transparency,
          child: builder(ctx),
        ),
      );
    },
    transitionBuilder: (ctx, anim, secAnim, child) {
      final curved = CurvedAnimation(parent: anim, curve: kPennySpringCurve);
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.22),
          end: Offset.zero,
        ).animate(curved),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          alignment: Alignment.bottomCenter,
          child: FadeTransition(
            opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
              CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        ),
      );
    },
  );
}

InputDecoration liquidInputDecoration(
  BuildContext context, {
  required String hint,
  Widget? prefixIcon,
  Widget? suffixIcon,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(
      color: isDark
          ? const Color(0xFF94A3B8).withValues(alpha: 0.55)
          : const Color(0xFF64748B).withValues(alpha: 0.60),
      fontSize: 14,
      fontWeight: FontWeight.w500,
    ),
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: isDark
        ? const Color(0xFF0F172A).withValues(alpha: 0.68)
        : const Color(0xFFF1F5F9).withValues(alpha: 0.85),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(
        color: isDark
            ? Colors.white.withValues(alpha: 0.12)
            : const Color(0xFFCBD5E1).withValues(alpha: 0.85),
      ),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(
        color: isDark
            ? Colors.white.withValues(alpha: 0.10)
            : const Color(0xFFCBD5E1).withValues(alpha: 0.80),
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(
        color: PennyColors.emerald,
        width: 1.6,
      ),
    ),
  );
}
