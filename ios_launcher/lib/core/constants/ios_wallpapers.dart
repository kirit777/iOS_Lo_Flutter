import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';

class IosWallpaperPreset {
  final String name;
  final List<Color> baseColors;
  final Color orbTop;
  final Color orbMid;
  final Color orbBottom;

  const IosWallpaperPreset({
    required this.name,
    required this.baseColors,
    required this.orbTop,
    required this.orbMid,
    required this.orbBottom,
  });
}

class IosWallpapers {
  static const List<IosWallpaperPreset> presets = [
    IosWallpaperPreset(
      name: 'Desert Titanium',
      baseColors: [Color(0xFF130D0A), Color(0xFF311F15), Color(0xFF0A0807)],
      orbTop: Color(0xFFD99A73),
      orbMid: Color(0xFF8C5332),
      orbBottom: Color(0xFF3D2315),
    ),
    IosWallpaperPreset(
      name: 'Titanium Teal',
      baseColors: [Color(0xFF0B1619), Color(0xFF1B3036), Color(0xFF081012)],
      orbTop: Color(0xFF4F7D85),
      orbMid: Color(0xFF2B4D54),
      orbBottom: Color(0xFF162E35),
    ),
    IosWallpaperPreset(
      name: 'Ultramarine',
      baseColors: [Color(0xFF04091E), Color(0xFF0F2460), Color(0xFF050A1B)],
      orbTop: Color(0xFF4CC9F0),
      orbMid: Color(0xFF3B66F5),
      orbBottom: Color(0xFF5A189A),
    ),
    IosWallpaperPreset(
      name: 'iOS 18 Bloom',
      baseColors: [Color(0xFF090616), Color(0xFF1E1242), Color(0xFF070917)],
      orbTop: Color(0xFFFF4D8D),
      orbMid: Color(0xFF7B2CBF),
      orbBottom: Color(0xFF3A86FF),
    ),
    IosWallpaperPreset(
      name: 'Natural Black',
      baseColors: [Color(0xFF000000), Color(0xFF14151B), Color(0xFF040406)],
      orbTop: Color(0xFF4A4D5E),
      orbMid: Color(0xFF262A36),
      orbBottom: Color(0xFF161922),
    ),
  ];

  static IosWallpaperPreset byIndex(int index) {
    if (index < 0 || index >= presets.length) return presets.first;
    return presets[index];
  }
}

class IosWallpaperBackground extends StatelessWidget {
  final int wallpaperIndex;
  final String? customImagePath;
  final bool blurBackground;
  final Widget child;

  const IosWallpaperBackground({
    super.key,
    required this.wallpaperIndex,
    this.customImagePath,
    this.blurBackground = false,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final preset = IosWallpapers.byIndex(wallpaperIndex);
    final hasCustom =
        customImagePath != null && File(customImagePath!).existsSync();

    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasCustom)
            Image.file(
              File(customImagePath!),
              fit: BoxFit.cover,
              gaplessPlayback: true,
            )
          else
            CustomPaint(
              painter: _SmoothMeshWallpaperPainter(preset),
              child: const SizedBox.expand(),
            ),
          if (blurBackground)
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: ColoredBox(color: Colors.black.withValues(alpha: 0.14)),
            ),
          child,
        ],
      ),
    );
  }
}

class _SmoothMeshWallpaperPainter extends CustomPainter {
  final IosWallpaperPreset preset;

  const _SmoothMeshWallpaperPainter(this.preset);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: preset.baseColors,
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    void drawOrb(Offset center, double radius, Color color, double alpha) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.45),
            color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    drawOrb(
      Offset(size.width * 0.85, size.height * 0.14),
      size.width * 0.85,
      preset.orbTop,
      0.62,
    );
    drawOrb(
      Offset(size.width * 0.12, size.height * 0.46),
      size.width * 0.90,
      preset.orbMid,
      0.52,
    );
    drawOrb(
      Offset(size.width * 0.78, size.height * 0.84),
      size.width * 0.85,
      preset.orbBottom,
      0.58,
    );
  }

  @override
  bool shouldRepaint(covariant _SmoothMeshWallpaperPainter oldDelegate) =>
      oldDelegate.preset != preset;
}
