import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/native_launcher_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_animations.dart';
import '../../core/theme/ios_theme.dart';
import '../../models/installed_app.dart';
import '../../providers/apps_provider.dart';
import '../../providers/launcher_provider.dart';
import '../../screens/ios_apps/ios_apps_router.dart';
import 'ios_icon_pack.dart';

class IosAppIcon extends StatefulWidget {
  final InstalledApp app;
  final bool showLabel;
  final double? customSize;
  final bool isEditing;
  final VoidCallback? onEnterEditMode;
  final VoidCallback? onAddToFolder;

  const IosAppIcon({
    super.key,
    required this.app,
    this.showLabel = true,
    this.customSize,
    this.isEditing = false,
    this.onEnterEditMode,
    this.onAddToFolder,
  });

  @override
  State<IosAppIcon> createState() => _IosAppIconState();
}

class _IosAppIconState extends State<IosAppIcon>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _jiggleCtrl;

  @override
  void initState() {
    super.initState();
    _jiggleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    if (widget.isEditing) {
      _jiggleCtrl.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant IosAppIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isEditing && !_jiggleCtrl.isAnimating) {
      _jiggleCtrl.repeat(reverse: true);
    } else if (!widget.isEditing && _jiggleCtrl.isAnimating) {
      _jiggleCtrl.stop();
      _jiggleCtrl.value = 0.5;
    }
  }

  @override
  void dispose() {
    _jiggleCtrl.dispose();
    super.dispose();
  }

  Future<void> _onTap() async {
    if (widget.isEditing) return;
    final settings = context.read<LauncherProvider>();
    await IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    if (!mounted) return;
    await IosAppsRouter.openApp(context, widget.app);
  }

  Future<void> _showContextMenu() async {
    final settings = context.read<LauncherProvider>();
    final appsProvider = context.read<AppsProvider>();
    await IosFeedbackService.heavy(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    if (!mounted) return;

    final resolvedDock = appsProvider
        .resolveDockApps(settings.dockPackages)
        .map((e) => e.packageName)
        .toList();
    final isDocked = resolvedDock.contains(widget.app.packageName);

    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(
          widget.app.name,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        message: Text(widget.app.category),
        actions: [
          if (widget.onEnterEditMode != null)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(ctx);
                widget.onEnterEditMode?.call();
              },
              child: const Text('Edit Home Screen'),
            ),
          if (widget.onAddToFolder != null)
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.pop(ctx);
                widget.onAddToFolder?.call();
              },
              child: const Text('Add to Folder'),
            ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(ctx);
              settings.toggleDockPin(
                packageName: widget.app.packageName,
                currentlyDisplayedDock: resolvedDock,
              );
            },
            child: Text(isDocked ? 'Remove from Dock' : 'Pin to Dock'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(ctx);
              settings.toggleHiddenPackage(widget.app.packageName);
            },
            child: const Text('Remove from Home Screen'),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(ctx);
              NativeLauncherService.openAppInfo(widget.app.packageName);
            },
            child: const Text('App Info'),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.pop(ctx);
              NativeLauncherService.uninstallApp(widget.app.packageName);
            },
            child: const Text('Delete App'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  void _confirmRemoveInEditMode() {
    final settings = context.read<LauncherProvider>();
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text('Remove "${widget.app.name}"?'),
        content: const Text(
          'Hide from Home Screen or uninstall from your device.',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () {
              Navigator.pop(ctx);
              settings.toggleHiddenPackage(widget.app.packageName);
            },
            child: const Text('Remove from Home'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.pop(ctx);
              NativeLauncherService.uninstallApp(widget.app.packageName);
            },
            child: const Text('Uninstall App'),
          ),
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Widget _buildBaseIcon(LauncherProvider settings, double size) {
    final overrideWidget = settings.iosIconPackEnabled
        ? IosIconPack.buildOverride(widget.app, size)
        : null;
    if (overrideWidget != null) return overrideWidget;

    if (widget.app.iconBytes != null) {
      return Image.memory(
        widget.app.iconBytes!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
    }

    return Container(
      color: IosColors.systemBlue.withValues(alpha: 0.85),
      alignment: Alignment.center,
      child: Text(
        widget.app.name.isNotEmpty ? widget.app.name[0].toUpperCase() : 'A',
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.42,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _applyAppearance(Widget child, String appearance) {
    if (appearance == 'tinted') {
      return ColorFiltered(
        colorFilter: const ColorFilter.mode(
          Color(0x88329DFF),
          BlendMode.color,
        ),
        child: child,
      );
    }
    if (appearance == 'dark') {
      return ColorFiltered(
        colorFilter: const ColorFilter.mode(
          Color(0x40000000),
          BlendMode.darken,
        ),
        child: child,
      );
    }
    return child;
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<LauncherProvider>();
    final badgeCount = context
        .select<AppsProvider, int>((p) => p.badgeCountFor(widget.app.packageName));
    final size = widget.customSize ?? settings.iconSize;
    final squircleRadius = settings.iconRadius * 2.25;
    final squircleShape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(squircleRadius),
    );

    final iconVisual = Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        shape: squircleShape,
        shadows: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: squircleShape),
        child: _applyAppearance(
          _buildBaseIcon(settings, size),
          settings.iconAppearance,
        ),
      ),
    );

    final badgedIcon = Stack(
      clipBehavior: Clip.none,
      children: [
        iconVisual,
        if (settings.showBadges && badgeCount > 0 && !widget.isEditing)
          Positioned(
            top: -5,
            right: -5,
            child: Container(
              constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                color: IosColors.systemRed,
                borderRadius: BorderRadius.circular(11),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.30),
                    blurRadius: 4,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                badgeCount > 99 ? '99+' : '$badgeCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        if (widget.isEditing)
          Positioned(
            top: -6,
            left: -6,
            child: GestureDetector(
              onTap: _confirmRemoveInEditMode,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.90),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  CupertinoIcons.minus,
                  size: 14,
                  color: Colors.black87,
                ),
              ),
            ),
          ),
      ],
    );

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        badgedIcon,
        if (widget.showLabel && settings.showLabels) ...[
          const SizedBox(height: 5),
          Text(
            widget.app.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.1,
              shadows: [
                Shadow(
                  color: Colors.black87,
                  blurRadius: 5,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ],
      ],
    );

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: _onTap,
      onLongPress: widget.isEditing ? null : _showContextMenu,
      child: AnimatedBuilder(
        animation: _jiggleCtrl,
        builder: (context, child) {
          final angle = widget.isEditing
              ? (_jiggleCtrl.value - 0.5) * 0.055 * math.pi
              : 0.0;
          return Transform.rotate(
            angle: angle,
            child: AnimatedScale(
              scale: _pressed ? 0.88 : 1.0,
              duration: _pressed
                  ? const Duration(milliseconds: 90)
                  : const Duration(milliseconds: 260),
              curve: _pressed ? Curves.easeOut : IosSpring.bouncy,
              child: child,
            ),
          );
        },
        child: content,
      ),
    );
  }
}
