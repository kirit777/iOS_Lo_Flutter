import 'package:flutter/material.dart';

class IosSpring {
  static const Curve snappy = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve bouncy = Cubic(0.18, 1.16, 0.32, 1.0);
  static const Curve smooth = Cubic(0.25, 0.9, 0.25, 1.0);
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration medium = Duration(milliseconds: 300);
  static const Duration launch = Duration(milliseconds: 340);
}

class IosSpringButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final double highlightRadius;
  final bool showGlassFlash;

  const IosSpringButton({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.93,
    this.highlightRadius = 24.0,
    this.showGlassFlash = true,
  });

  @override
  State<IosSpringButton> createState() => _IosSpringButtonState();
}

class _IosSpringButtonState extends State<IosSpringButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: _pressed
            ? const Duration(milliseconds: 95)
            : const Duration(milliseconds: 280),
        curve: _pressed ? Curves.easeOut : IosSpring.bouncy,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child,
            if (widget.showGlassFlash)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: _pressed ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 120),
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        shape: ContinuousRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            widget.highlightRadius * 2.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class IosStaggeredEntrance extends StatefulWidget {
  final Widget child;
  final int index;
  final Offset beginOffset;

  const IosStaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.beginOffset = const Offset(0, 0.08),
  });

  @override
  State<IosStaggeredEntrance> createState() => _IosStaggeredEntranceState();
}

class _IosStaggeredEntranceState extends State<IosStaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    final clampedIndex = widget.index.clamp(0, 8);
    final start = (clampedIndex * 0.06).clamp(0.0, 0.45);
    final end = (start + 0.55).clamp(0.55, 1.0);

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    final curve = CurvedAnimation(
      parent: _ctrl,
      curve: Interval(start, end, curve: IosSpring.snappy),
    );

    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(curve);
    _scale = Tween<double>(begin: 0.92, end: 1.0).animate(curve);
    _slide = Tween<Offset>(begin: widget.beginOffset, end: Offset.zero)
        .animate(curve);

    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: ScaleTransition(
          scale: _scale,
          child: widget.child,
        ),
      ),
    );
  }
}

class IosAppLaunchRoute<T> extends PageRouteBuilder<T> {
  IosAppLaunchRoute({required WidgetBuilder builder})
      : super(
          transitionDuration: IosSpring.launch,
          reverseTransitionDuration: const Duration(milliseconds: 280),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final enterCurve = CurvedAnimation(
              parent: animation,
              curve: IosSpring.snappy,
              reverseCurve: Curves.easeInCubic,
            );
            final scale = Tween<double>(begin: 0.86, end: 1.0).animate(
              enterCurve,
            );
            final fade = CurvedAnimation(
              parent: animation,
              curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
              reverseCurve: const Interval(0.25, 1.0, curve: Curves.easeIn),
            );
            final radius = Tween<double>(begin: 44.0, end: 0.0).animate(
              enterCurve,
            );

            return AnimatedBuilder(
              animation: animation,
              builder: (ctx, _) {
                final r = radius.value;
                return FadeTransition(
                  opacity: fade,
                  child: Transform.scale(
                    scale: scale.value,
                    child: r > 1.0
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(r),
                            child: child,
                          )
                        : child,
                  ),
                );
              },
            );
          },
        );
}
