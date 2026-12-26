import 'dart:math' as math;
import 'dart:ui';
import 'package:material_ui/material_ui.dart';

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

/// Frosted Liquid Glass Surface matching iPhone Liquid Glass cards
class LiquidGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final Color? borderColor;
  final double blurSigma;
  final VoidCallback? onTap;

  const LiquidGlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
    this.borderColor,
    this.blurSigma = 22,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = borderRadius ?? BorderRadius.circular(24);
    final fillColor = isDark
        ? const Color(0xFF0D1424).withValues(alpha: 0.78)
        : Colors.white.withValues(alpha: 0.80);
    final defaultBorder = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : Colors.white.withValues(alpha: 0.90);

    Widget content = ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: radius,
            border: Border.all(
              color: borderColor ?? defaultBorder,
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.42)
                    : Colors.black.withValues(alpha: 0.045),
                blurRadius: isDark ? 24 : 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: child,
          ),
        ),
      ),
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

  const LiquidGlassPill({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = borderRadius ?? BorderRadius.circular(18);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding ?? const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF141D30).withValues(alpha: 0.72)
                : Colors.white.withValues(alpha: 0.70),
            borderRadius: radius,
            border: Border.all(
              color: borderColor ??
                  (isDark
                      ? Colors.white.withValues(alpha: 0.10)
                      : Colors.white.withValues(alpha: 0.85)),
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Comfortable spring press feedback wrapper (ColorOS-like fluid micro-interaction)
class BouncyTapWrapper extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double scaleDown;

  const BouncyTapWrapper({
    super.key,
    required this.child,
    required this.onTap,
    this.scaleDown = 0.96,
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

/// Ambient floating mesh gradient orbs matching the web Liquid Glass backdrop
class AmbientMeshBackground extends StatelessWidget {
  final Widget child;
  const AmbientMeshBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: isDark ? PennyColors.darkBg : PennyColors.lightBg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -110,
            right: -90,
            child: _GlowOrb(
              size: 320,
              color: PennyColors.emerald.withValues(alpha: isDark ? 0.14 : 0.18),
            ),
          ),
          Positioned(
            bottom: -110,
            left: -90,
            child: _GlowOrb(
              size: 350,
              color: (isDark ? PennyColors.indigo : PennyColors.teal)
                  .withValues(alpha: isDark ? 0.14 : 0.15),
            ),
          ),
          Positioned(
            top: MediaQuery.sizeOf(context).height * 0.35,
            left: MediaQuery.sizeOf(context).width * 0.25,
            child: _GlowOrb(
              size: 240,
              color: (isDark ? PennyColors.emeraldDark : PennyColors.cyan)
                  .withValues(alpha: isDark ? 0.08 : 0.11),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  final double size;
  final Color color;
  const _GlowOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
          ),
        ),
      ),
    );
  }
}

/// Circular Center Portal Reveal Clipper — strictly ONE crisp circle expanding from screen center!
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

/// Circular Wave Luminous Theme Switch Ring Overlay
class ThemeRippleRingOverlay extends StatefulWidget {
  final Offset? origin;
  final bool targetDark;
  final int triggerCount;

  const ThemeRippleRingOverlay({
    super.key,
    this.origin,
    required this.targetDark,
    required this.triggerCount,
  });

  @override
  State<ThemeRippleRingOverlay> createState() => _ThemeRippleRingOverlayState();
}

class _ThemeRippleRingOverlayState extends State<ThemeRippleRingOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 580),
    );
    _anim = CurvedAnimation(
      parent: _ctrl,
      curve: const Cubic(0.22, 1.0, 0.36, 1.0),
    );
  }

  @override
  void didUpdateWidget(covariant ThemeRippleRingOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.triggerCount != oldWidget.triggerCount && widget.origin != null) {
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
    if (widget.origin == null) return const SizedBox.shrink();
    final size = MediaQuery.sizeOf(context);
    final maxR = math.sqrt(size.width * size.width + size.height * size.height);

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, _) {
          if (_anim.value <= 0.0 || _anim.value >= 1.0) {
            return const SizedBox.shrink();
          }
          final radius = _anim.value * maxR * 1.15;
          final opacity = (1.0 - _anim.value).clamp(0.0, 1.0) * 0.75;
          return CustomPaint(
            size: size,
            painter: _RippleRingPainter(
              center: widget.origin!,
              radius: radius,
              color: (widget.targetDark ? PennyColors.emerald : PennyColors.teal)
                  .withValues(alpha: opacity),
            ),
          );
        },
      ),
    );
  }
}

class _RippleRingPainter extends CustomPainter {
  final Offset center;
  final double radius;
  final Color color;

  _RippleRingPainter({
    required this.center,
    required this.radius,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(_RippleRingPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.color != color;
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
        width: 1.8,
      ),
    ),
  );
}
