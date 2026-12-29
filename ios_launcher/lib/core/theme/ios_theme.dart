import 'dart:ui';
import 'package:flutter/material.dart';

class IosColors {
  static const Color systemBlue = Color(0xFF007AFF);
  static const Color systemGreen = Color(0xFF34C759);
  static const Color systemRed = Color(0xFFFF3B30);
  static const Color systemOrange = Color(0xFFFF9500);
  static const Color systemYellow = Color(0xFFFFD60A);
  static const Color systemPurple = Color(0xFFAF52DE);
  static const Color systemIndigo = Color(0xFF5856D6);
  static const Color systemTeal = Color(0xFF5AC8FA);
  static const Color darkBg = Color(0xFF000000);
  static const Color darkCard = Color(0xFF1C1C1E);
  static const Color darkGrouped = Color(0xFF2C2C2E);
  static const Color lightBg = Color(0xFFF2F2F7);
  static const Color lightCard = Color(0xFFFFFFFF);
}

class IosTheme {
  static ThemeData dark() {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: IosColors.darkBg,
      primaryColor: IosColors.systemBlue,
      colorScheme: const ColorScheme.dark(
        primary: IosColors.systemBlue,
        secondary: IosColors.systemGreen,
        surface: IosColors.darkCard,
      ),
      useMaterial3: true,
    );
  }

  static ThemeData light() {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: IosColors.lightBg,
      primaryColor: IosColors.systemBlue,
      colorScheme: const ColorScheme.light(
        primary: IosColors.systemBlue,
        secondary: IosColors.systemGreen,
        surface: IosColors.lightCard,
      ),
      useMaterial3: true,
    );
  }
}

/// Authentic iOS frosted material.
/// Set [enableBlur] to true ONLY on standalone floating elements (like the Dock
/// or Search pill). Cards inside grids or already-blurred sheets should keep
/// [enableBlur] false for silky 60/120fps performance and clean Apple look.
class IosGlassContainer extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final double blur;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final bool enableBlur;
  final bool useSquircle;
  final double borderOpacity;

  const IosGlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 24.0,
    this.blur = 22.0,
    this.padding,
    this.color,
    this.enableBlur = false,
    this.useSquircle = true,
    this.borderOpacity = 0.14,
  });

  @override
  Widget build(BuildContext context) {
    final fillColor = color ?? const Color(0xFF1C1C1E).withValues(alpha: 0.56);
    final shape = useSquircle
        ? ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius * 2.15),
            side: BorderSide(
              color: Colors.white.withValues(alpha: borderOpacity),
              width: 0.65,
            ),
          )
        : RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
            side: BorderSide(
              color: Colors.white.withValues(alpha: borderOpacity),
              width: 0.65,
            ),
          );

    final inner = Container(
      padding: padding ?? EdgeInsets.zero,
      decoration: ShapeDecoration(
        color: fillColor,
        shape: shape,
      ),
      child: child,
    );

    if (!enableBlur) {
      return inner;
    }

    final clipShape = useSquircle
        ? ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius * 2.15),
          )
        : RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          );

    return ClipPath(
      clipper: ShapeBorderClipper(shape: clipShape),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: blur.clamp(12.0, 26.0),
          sigmaY: blur.clamp(12.0, 26.0),
        ),
        child: inner,
      ),
    );
  }
}

/// Crisp iOS circular liquid glass button (used for Control Center & Lock Screen circles).
class IosLiquidCircleGlass extends StatelessWidget {
  final Widget child;
  final double size;
  final Color? tintColor;
  final bool active;

  const IosLiquidCircleGlass({
    super.key,
    required this.child,
    this.size = 54,
    this.tintColor,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: (active && tintColor != null ? tintColor! : Colors.black)
                .withValues(alpha: active ? 0.30 : 0.22),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: CustomPaint(
        foregroundPainter: _LiquidCircleRimPainter(active: active),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active
                ? (tintColor ?? Colors.white)
                : (tintColor ?? const Color(0xFF1C1C1E).withValues(alpha: 0.56)),
            gradient: active
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.22),
                      Colors.white.withValues(alpha: 0.04),
                      Colors.white.withValues(alpha: 0.12),
                    ],
                  ),
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }
}

class _LiquidCircleRimPainter extends CustomPainter {
  final bool active;

  const _LiquidCircleRimPainter({required this.active});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(0.6);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: active ? 0.72 : 0.50),
          Colors.white.withValues(alpha: 0.10),
          Colors.white.withValues(alpha: active ? 0.45 : 0.28),
        ],
      ).createShader(rect);
    canvas.drawOval(rect, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidCircleRimPainter oldDelegate) =>
      oldDelegate.active != active;
}
