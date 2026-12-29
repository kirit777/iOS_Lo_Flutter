import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/ios_wallpapers.dart';
import '../../core/services/native_launcher_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_animations.dart';
import '../../core/theme/ios_theme.dart';
import '../../models/installed_app.dart';
import '../../models/ios_media_state.dart';
import '../../providers/apps_provider.dart';
import '../../providers/launcher_provider.dart';
import '../../screens/ios_apps/ios_apps_router.dart';

class IosLockScreen extends StatefulWidget {
  const IosLockScreen({super.key});

  static bool _isOpen = false;
  static bool get isOpen => _isOpen;

  static Future<void> show(BuildContext context) async {
    if (_isOpen) return;
    _isOpen = true;
    await NativeLauncherService.setLockScreenOpen(true);
    if (!context.mounted) {
      _isOpen = false;
      await NativeLauncherService.setLockScreenOpen(false);
      return;
    }
    try {
      await Navigator.of(context, rootNavigator: true).push(
        PageRouteBuilder<void>(
          opaque: true,
          barrierDismissible: false,
          transitionDuration: const Duration(milliseconds: 300),
          reverseTransitionDuration: const Duration(milliseconds: 280),
          pageBuilder: (ctx, a1, a2) => const IosLockScreen(),
          transitionsBuilder: (ctx, a1, a2, child) {
            final curved = CurvedAnimation(
              parent: a1,
              curve: Curves.easeOutCubic,
            );
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -1.0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            );
          },
        ),
      );
    } finally {
      _isOpen = false;
      await NativeLauncherService.setLockScreenOpen(false);
    }
  }

  @override
  State<IosLockScreen> createState() => _IosLockScreenState();
}

class _IosLockScreenState extends State<IosLockScreen>
    with SingleTickerProviderStateMixin {
  bool _unlocked = false;
  DateTime _now = DateTime.now();
  Timer? _timer;

  double _dragOffsetY = 0.0;
  double _manualStretch = 1.42; // New iPhone Liquid Glass tall stretched clock
  bool _stretchingClock = false;

  late final AnimationController _snapCtrl;
  Animation<double>? _snapAnim;

  @override
  void initState() {
    super.initState();
    _snapCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    )..addListener(() {
        if (mounted && _snapAnim != null) {
          setState(() => _dragOffsetY = _snapAnim!.value);
        }
      });

    Future.microtask(() {
      if (mounted) context.read<AppsProvider>().refreshSystemStatus();
    });
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _snapCtrl.dispose();
    super.dispose();
  }

  FontWeight _clockWeight(String style) {
    switch (style) {
      case 'thin':
        return FontWeight.w200;
      case 'heavy':
        return FontWeight.w800;
      default:
        return FontWeight.w600;
    }
  }

  Future<void> _animateUnlock(double screenHeight) async {
    if (_unlocked) return;
    final settings = context.read<LauncherProvider>();
    setState(() => _unlocked = true);
    await IosFeedbackService.heavy(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );

    _snapAnim = Tween<double>(
      begin: _dragOffsetY,
      end: -screenHeight,
    ).animate(CurvedAnimation(parent: _snapCtrl, curve: Curves.easeOutCubic));
    await _snapCtrl.forward(from: 0);

    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _animateSpringBack() {
    _snapAnim = Tween<double>(
      begin: _dragOffsetY,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _snapCtrl, curve: Curves.easeOutBack));
    _snapCtrl.forward(from: 0);
  }

  String _relativeTime(DateTime ts) {
    final diff = _now.difference(ts);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('MMM d').format(ts);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<LauncherProvider>();
    final apps = context.watch<AppsProvider>();
    final weather = apps.weather;
    final notifs = apps.notifications;
    final media = apps.mediaState;
    final screenHeight = MediaQuery.of(context).size.height;

    // Auto-adapt clock stretch when notifications/media occupy space, unless user drags clock directly
    final hasStack = media.hasActive || notifs.length >= 2;
    final targetStretch = _stretchingClock
        ? _manualStretch
        : (hasStack ? 1.05 : _manualStretch).clamp(1.0, 1.65);

    final progress = (-_dragOffsetY / (screenHeight * 0.45)).clamp(0.0, 1.0);

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragUpdate: (details) {
            if (_unlocked) return;
            setState(() {
              _dragOffsetY =
                  (_dragOffsetY + details.delta.dy).clamp(-screenHeight, 24.0);
            });
          },
          onVerticalDragEnd: (details) {
            if (_unlocked) return;
            final vy = details.primaryVelocity ?? 0;
            if (_dragOffsetY < -screenHeight * 0.22 || vy < -550) {
              _animateUnlock(screenHeight);
            } else {
              _animateSpringBack();
            }
          },
          child: Transform.translate(
            offset: Offset(0, _dragOffsetY),
            child: Opacity(
              opacity: (1.0 - progress * 0.35).clamp(0.55, 1.0),
              child: IosWallpaperBackground(
                wallpaperIndex: settings.wallpaperIndex,
                customImagePath: settings.customWallpaperPath,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Carrier',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Spacer(),
                            if (settings.dynamicIslandEnabled)
                              Container(
                                width: 98,
                                height: 26,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  color: Colors.black,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Icon(
                                      apps.isCharging
                                          ? CupertinoIcons.bolt_fill
                                          : CupertinoIcons.lock_fill,
                                      color: apps.isCharging
                                          ? IosColors.systemGreen
                                          : Colors.white70,
                                      size: 11,
                                    ),
                                    Text(
                                      '${apps.batteryLevel}%',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            const Spacer(),
                            Row(
                              children: [
                                Icon(
                                  apps.wifiEnabled
                                      ? CupertinoIcons.wifi
                                      : CupertinoIcons.wifi_slash,
                                  color: Colors.white,
                                  size: 14,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${apps.batteryLevel}%',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _unlocked
                                  ? CupertinoIcons.lock_open_fill
                                  : CupertinoIcons.lock_fill,
                              color: _unlocked
                                  ? IosColors.systemGreen
                                  : Colors.white,
                              size: 15,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              DateFormat('EEEE, MMMM d').format(_now),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),

                        // New iPhone Dynamically Stretching Liquid-Glass Clock (Drag vertically on clock to stretch!)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onVerticalDragStart: (_) {
                            setState(() => _stretchingClock = true);
                          },
                          onVerticalDragUpdate: (d) {
                            setState(() {
                              _manualStretch =
                                  (_manualStretch + d.delta.dy * 0.005)
                                      .clamp(1.0, 1.68);
                            });
                          },
                          onVerticalDragEnd: (_) {
                            IosFeedbackService.tap(
                              haptics: settings.hapticsEnabled,
                              sounds: settings.soundsEnabled,
                            );
                            setState(() => _stretchingClock = false);
                          },
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(end: targetStretch),
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOutCubic,
                            builder: (ctx, stretch, child) {
                              return Container(
                                height: 86 * stretch,
                                alignment: Alignment.topCenter,
                                decoration: _stretchingClock
                                    ? BoxDecoration(
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.45),
                                          width: 1.2,
                                        ),
                                      )
                                    : null,
                                child: Transform(
                                  alignment: Alignment.topCenter,
                                  transform: Matrix4.diagonal3Values(
                                    1.0,
                                    stretch,
                                    1.0,
                                  ),
                                  child: child,
                                ),
                              );
                            },
                            child: Text(
                              DateFormat('HH:mm').format(_now),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.94),
                                fontSize: 82,
                                fontWeight:
                                    _clockWeight(settings.clockTypography),
                                letterSpacing: -2.4,
                                height: 1.0,
                                shadows: [
                                  Shadow(
                                    color: Colors.black.withValues(alpha: 0.25),
                                    blurRadius: 18,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: _LockMiniWidget(
                                icon: CupertinoIcons.sun_max_fill,
                                iconColor: const Color(0xFFFFD60A),
                                value: weather != null
                                    ? '${weather.currentTemp}°'
                                    : '--°',
                                label: weather?.city ?? 'Weather',
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _LockMiniWidget(
                                icon: CupertinoIcons.calendar,
                                iconColor: IosColors.systemRed,
                                value: DateFormat('d MMM').format(_now),
                                label: DateFormat('EEEE').format(_now),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _LockMiniWidget(
                                icon: apps.isCharging
                                    ? CupertinoIcons.bolt_fill
                                    : CupertinoIcons.battery_75_percent,
                                iconColor: IosColors.systemGreen,
                                value: '${apps.batteryLevel}%',
                                label: apps.deviceName
                                    .split(' ')
                                    .take(2)
                                    .join(' '),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (media.hasActive) ...[
                          _LockMediaPlayerCard(media: media),
                          const SizedBox(height: 12),
                        ],
                        Expanded(
                          child: !apps.notifListenerEnabled
                              ? Center(
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.40),
                                      borderRadius: BorderRadius.circular(22),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Text(
                                          'Enable Notification Access',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        CupertinoButton(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 7,
                                          ),
                                          color: IosColors.systemBlue,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          onPressed: () {
                                            NativeLauncherService
                                                .openNotificationListenerSettings();
                                          },
                                          child: const Text(
                                            'Grant Access',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : ListView.separated(
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: notifs.take(4).length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (ctx, idx) {
                                    final item = notifs[idx];
                                    InstalledApp? matched;
                                    for (final a in apps.apps) {
                                      if (a.packageName == item.packageName) {
                                        matched = a;
                                        break;
                                      }
                                    }
                                    return Dismissible(
                                      key: ValueKey(item.key),
                                      direction: item.isClearable
                                          ? DismissDirection.horizontal
                                          : DismissDirection.none,
                                      onDismissed: (_) =>
                                          apps.dismissNotification(item.key),
                                      child: GestureDetector(
                                        onTap: () async {
                                          Navigator.of(context).pop();
                                          await apps.openNotification(item.key);
                                        },
                                        child: IosGlassContainer(
                                          borderRadius: 22,
                                          blur: 24,
                                          color: Colors.black
                                              .withValues(alpha: 0.26),
                                          padding: const EdgeInsets.all(13),
                                          child: Row(
                                            children: [
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(9),
                                                child: matched?.iconBytes !=
                                                        null
                                                    ? Image.memory(
                                                        matched!.iconBytes!,
                                                        width: 36,
                                                        height: 36,
                                                        fit: BoxFit.cover,
                                                      )
                                                    : Container(
                                                        width: 36,
                                                        height: 36,
                                                        color: IosColors
                                                            .systemGreen,
                                                        alignment:
                                                            Alignment.center,
                                                        child: Text(
                                                          item.appName
                                                                  .isNotEmpty
                                                              ? item.appName[0]
                                                                  .toUpperCase()
                                                              : 'N',
                                                          style:
                                                              const TextStyle(
                                                            color: Colors.white,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                          ),
                                                        ),
                                                      ),
                                              ),
                                              const SizedBox(width: 11),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      children: [
                                                        Expanded(
                                                          child: Text(
                                                            item.title
                                                                    .isNotEmpty
                                                                ? '${item.appName} • ${item.title}'
                                                                : item.appName,
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style:
                                                                const TextStyle(
                                                              color:
                                                                  Colors.white,
                                                              fontSize: 13.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                            ),
                                                          ),
                                                        ),
                                                        Text(
                                                          _relativeTime(
                                                            item.timestamp,
                                                          ),
                                                          style: TextStyle(
                                                            color: Colors.white
                                                                .withValues(
                                                                    alpha: 0.6),
                                                            fontSize: 11,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    if (item
                                                        .text.isNotEmpty) ...[
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        item.text,
                                                        maxLines: 2,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          color: Colors.white
                                                              .withValues(
                                                                  alpha: 0.84),
                                                          fontSize: 12.5,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _LockCornerButton(
                              icon: Icons.flashlight_on_rounded,
                              active: apps.torchOn,
                              onTap: () {
                                IosFeedbackService.tap(
                                  haptics: settings.hapticsEnabled,
                                  sounds: settings.soundsEnabled,
                                );
                                apps.toggleTorch();
                              },
                            ),
                            IosSpringButton(
                              highlightRadius: 22,
                              onTap: () => _animateUnlock(screenHeight),
                              child: IosGlassContainer(
                                borderRadius: 22,
                                blur: 22,
                                color: Colors.black.withValues(alpha: 0.24),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                                child: Text(
                                  _unlocked
                                      ? 'Unlocked'
                                      : 'Swipe up to unlock',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            _LockCornerButton(
                              icon: CupertinoIcons.camera_fill,
                              active: false,
                              onTap: () async {
                                Navigator.of(context).pop();
                                await IosAppsRouter.openCamera(context);
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: 134,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LockMediaPlayerCard extends StatelessWidget {
  final IosMediaState media;

  const _LockMediaPlayerCard({required this.media});

  @override
  Widget build(BuildContext context) {
    final apps = context.read<AppsProvider>();
    final settings = context.read<LauncherProvider>();

    return IosGlassContainer(
      borderRadius: 24,
      blur: 26,
      color: Colors.black.withValues(alpha: 0.26),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: media.artworkBytes != null
                ? Image.memory(
                    media.artworkBytes!,
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  )
                : Container(
                    width: 44,
                    height: 44,
                    color: IosColors.systemGreen,
                    child: const Icon(
                      CupertinoIcons.music_note_2,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  media.title.isNotEmpty ? media.title : 'Now Playing',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  media.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              IosFeedbackService.tap(
                haptics: settings.hapticsEnabled,
                sounds: settings.soundsEnabled,
              );
              apps.mediaControl('previous');
            },
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(
                CupertinoIcons.backward_end_fill,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              IosFeedbackService.tap(
                haptics: settings.hapticsEnabled,
                sounds: settings.soundsEnabled,
              );
              apps.mediaControl('play_pause');
            },
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                media.isPlaying
                    ? CupertinoIcons.pause_fill
                    : CupertinoIcons.play_fill,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              IosFeedbackService.tap(
                haptics: settings.hapticsEnabled,
                sounds: settings.soundsEnabled,
              );
              apps.mediaControl('next');
            },
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(
                CupertinoIcons.forward_end_fill,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LockMiniWidget extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  const _LockMiniWidget({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return IosGlassContainer(
      borderRadius: 20,
      blur: 22,
      color: Colors.black.withValues(alpha: 0.22),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _LockCornerButton extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _LockCornerButton({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IosSpringButton(
      pressedScale: 0.86,
      showGlassFlash: false,
      onTap: onTap,
      child: IosLiquidCircleGlass(
        size: 50,
        active: active,
        tintColor: active ? Colors.white : Colors.black.withValues(alpha: 0.26),
        child: Icon(
          icon,
          color: active ? Colors.black : Colors.white,
          size: 20,
        ),
      ),
    );
  }
}
