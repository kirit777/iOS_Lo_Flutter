import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/services/native_launcher_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_animations.dart';
import '../../core/theme/ios_theme.dart';
import '../../models/installed_app.dart';
import '../../models/ios_media_state.dart';
import '../../providers/apps_provider.dart';
import '../../providers/launcher_provider.dart';
import '../../screens/ios_apps/ios_apps_router.dart';
import 'ios_lock_screen.dart';

class IosSystemShade extends StatefulWidget {
  final int initialPage; // 0 = Notification Center, 1 = Control Center

  const IosSystemShade({super.key, this.initialPage = 1});

  static bool _isOpen = false;
  static bool get isOpen => _isOpen;

  static Future<void> show(
    BuildContext context, {
    int initialPage = 1,
  }) async {
    if (_isOpen) return;
    _isOpen = true;
    try {
      await showGeneralDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'iOS System Shade',
        barrierColor: Colors.black.withValues(alpha: 0.36),
        transitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (ctx, a1, a2) => IosSystemShade(initialPage: initialPage),
        transitionBuilder: (ctx, a1, a2, child) {
          final curve = CurvedAnimation(
            parent: a1,
            curve: IosSpring.snappy,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: a1,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -0.05),
                end: Offset.zero,
              ).animate(curve),
              child: child,
            ),
          );
        },
      );
    } finally {
      _isOpen = false;
    }
  }

  @override
  State<IosSystemShade> createState() => _IosSystemShadeState();
}

class _IosSystemShadeState extends State<IosSystemShade> {
  late final PageController _pageController;
  late int _currentPage;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(0, 1);
    _pageController = PageController(initialPage: _currentPage);
    Future.microtask(() {
      if (mounted) context.read<AppsProvider>().refreshSystemStatus();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _feedback(LauncherProvider settings) {
    IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
  }

  void _animateToPage(int index, LauncherProvider settings) {
    if (_currentPage == index) return;
    _feedback(settings);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: IosSpring.snappy,
    );
  }

  String _relativeTime(DateTime ts) {
    final diff = DateTime.now().difference(ts);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('MMM d').format(ts);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<LauncherProvider>();
    final apps = context.watch<AppsProvider>();

    return Material(
      color: Colors.transparent,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          color: Colors.black.withValues(alpha: 0.44),
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onVerticalDragEnd: (details) {
              if ((details.primaryVelocity ?? 0) < -360) {
                Navigator.pop(context);
              }
            },
            child: SafeArea(
              child: Column(
                children: [
                  _buildTopBar(settings, apps),
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      physics: const BouncingScrollPhysics(),
                      onPageChanged: (idx) {
                        setState(() => _currentPage = idx);
                      },
                      children: [
                        _buildNotificationCenterPage(settings, apps),
                        _buildControlCenterPage(settings, apps),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(LauncherProvider settings, AppsProvider apps) {
    final timeStr = DateFormat('h:mm').format(DateTime.now());
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
      child: Row(
        children: [
          IosSpringButton(
            pressedScale: 0.85,
            showGlassFlash: false,
            onTap: () => Navigator.pop(context),
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(CupertinoIcons.xmark, color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            timeStr,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          IosGlassContainer(
            borderRadius: 18,
            color: const Color(0xFF1C1C1E).withValues(alpha: 0.72),
            padding: const EdgeInsets.all(3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ShadeTabPill(
                  label: 'Alerts',
                  active: _currentPage == 0,
                  onTap: () => _animateToPage(0, settings),
                ),
                _ShadeTabPill(
                  label: 'Controls',
                  active: _currentPage == 1,
                  onTap: () => _animateToPage(1, settings),
                ),
              ],
            ),
          ),
          const Spacer(),
          Icon(
            apps.airplaneEnabled
                ? CupertinoIcons.airplane
                : (apps.wifiEnabled
                    ? CupertinoIcons.wifi
                    : CupertinoIcons.wifi_slash),
            color: Colors.white,
            size: 14.5,
          ),
          const SizedBox(width: 6),
          Text(
            '${apps.batteryLevel}%',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCenterPage(
    LauncherProvider settings,
    AppsProvider apps,
  ) {
    final notifs = apps.notifications;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Notification Center',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'iOS 18 Live Stack',
                      style: TextStyle(color: Colors.white60, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              IosSpringButton(
                highlightRadius: 16,
                onTap: () {
                  _feedback(settings);
                  apps.dismissAllNotifications();
                },
                child: IosGlassContainer(
                  borderRadius: 16,
                  color: const Color(0xFF1C1C1E).withValues(alpha: 0.72),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  child: const Text(
                    'Clear All',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: !apps.notifListenerEnabled
                ? Center(
                    child: IosGlassContainer(
                      borderRadius: 24,
                      color: const Color(0xFF1C1C1E).withValues(alpha: 0.76),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            CupertinoIcons.bell_fill,
                            color: Colors.white,
                            size: 28,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Notification Access Needed',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Enable Notification Access to stream real alerts and live music controls.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.72),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 14),
                          CupertinoButton(
                            color: IosColors.systemBlue,
                            borderRadius: BorderRadius.circular(14),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 8,
                            ),
                            onPressed: () {
                              NativeLauncherService
                                  .openNotificationListenerSettings();
                            },
                            child: const Text(
                              'Allow Access',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : notifs.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'No Notifications',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Swipe left for Control Center',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.52),
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        itemCount: notifs.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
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
                                ? DismissDirection.endToStart
                                : DismissDirection.none,
                            onDismissed: (_) =>
                                apps.dismissNotification(item.key),
                            child: IosSpringButton(
                              highlightRadius: 22,
                              onTap: () async {
                                _feedback(settings);
                                Navigator.pop(context);
                                await apps.openNotification(item.key);
                              },
                              child: IosGlassContainer(
                                borderRadius: 22,
                                color: const Color(0xFF1C1C1E)
                                    .withValues(alpha: 0.74),
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: matched?.iconBytes != null
                                          ? Image.memory(
                                              matched!.iconBytes!,
                                              width: 38,
                                              height: 38,
                                              fit: BoxFit.cover,
                                            )
                                          : Container(
                                              width: 38,
                                              height: 38,
                                              color: IosColors.systemGreen,
                                              alignment: Alignment.center,
                                              child: Text(
                                                item.appName.isNotEmpty
                                                    ? item.appName[0]
                                                        .toUpperCase()
                                                    : 'N',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  item.title.isNotEmpty
                                                      ? '${item.appName} • ${item.title}'
                                                      : item.appName,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                _relativeTime(item.timestamp),
                                                style: TextStyle(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.56),
                                                  fontSize: 11.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (item.text.isNotEmpty) ...[
                                            const SizedBox(height: 3),
                                            Text(
                                              item.text,
                                              maxLines: 3,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: Colors.white
                                                    .withValues(alpha: 0.85),
                                                fontSize: 13,
                                                height: 1.3,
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
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _CornerCircleBtn(
                icon: Icons.flashlight_on_rounded,
                active: apps.torchOn,
                onTap: () {
                  _feedback(settings);
                  apps.toggleTorch();
                },
              ),
              IosSpringButton(
                highlightRadius: 22,
                onTap: () => Navigator.pop(context),
                child: IosGlassContainer(
                  borderRadius: 22,
                  color: const Color(0xFF1C1C1E).withValues(alpha: 0.72),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  child: const Text(
                    'Back to Home',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              _CornerCircleBtn(
                icon: CupertinoIcons.camera_fill,
                active: false,
                onTap: () async {
                  _feedback(settings);
                  Navigator.pop(context);
                  await IosAppsRouter.openCamera(context);
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: 134,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlCenterPage(
    LauncherProvider settings,
    AppsProvider apps,
  ) {
    final media = apps.mediaState;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
      child: Column(
        children: [
          // Row 1: Connectivity 2x2 + Live Synced Media Player
          IosStaggeredEntrance(
            index: 0,
            child: Row(
              children: [
                Expanded(child: _buildConnectivityCard(settings, apps)),
                const SizedBox(width: 14),
                Expanded(child: _buildLiveMediaCard(settings, apps, media)),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Row 2: Rotation/Cast/Focus (Left) + Brightness & Volume Sliders (Right)
          IosStaggeredEntrance(
            index: 1,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _Ios18CircleControl(
                            icon: apps.autoRotateEnabled
                                ? Icons.screen_rotation_rounded
                                : Icons.screen_lock_rotation_rounded,
                            active: !apps.autoRotateEnabled,
                            activeBg: Colors.white,
                            activeFg: IosColors.systemRed,
                            onTap: () async {
                              _feedback(settings);
                              if (!apps.canWriteSettings) {
                                await NativeLauncherService.openWriteSettings();
                                return;
                              }
                              await apps.toggleAutoRotate();
                            },
                          ),
                          _Ios18CircleControl(
                            icon: Icons.cast_rounded,
                            active: false,
                            activeBg: Colors.white,
                            activeFg: IosColors.systemBlue,
                            onTap: () {
                              _feedback(settings);
                              NativeLauncherService.openSystemSettings(
                                'display',
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      IosSpringButton(
                        highlightRadius: 34,
                        onTap: () {
                          _feedback(settings);
                          apps.toggleSilentMode();
                        },
                        child: IosGlassContainer(
                          borderRadius: 34,
                          useSquircle: false,
                          color: apps.silentEnabled
                              ? Colors.white.withValues(alpha: 0.94)
                              : const Color(0xFF1C1C1E).withValues(alpha: 0.72),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: SizedBox(
                            height: 68,
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: apps.silentEnabled
                                        ? IosColors.systemPurple
                                        : Colors.white.withValues(alpha: 0.14),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    apps.silentEnabled
                                        ? CupertinoIcons.moon_fill
                                        : CupertinoIcons.moon,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Focus',
                                        style: TextStyle(
                                          color: apps.silentEnabled
                                              ? Colors.black
                                              : Colors.white,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        apps.silentEnabled ? 'Silent' : 'Off',
                                        style: TextStyle(
                                          color: apps.silentEnabled
                                              ? Colors.black54
                                              : Colors.white60,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: _LiquidVerticalSlider(
                          icon: CupertinoIcons.sun_max_fill,
                          value: apps.brightness,
                          onChanged: (v) {
                            if (!apps.canWriteSettings) {
                              NativeLauncherService.openWriteSettings();
                              return;
                            }
                            apps.updateBrightness(v);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _LiquidVerticalSlider(
                          icon: apps.volume <= 0.02
                              ? CupertinoIcons.volume_off
                              : CupertinoIcons.volume_up,
                          value: apps.volume,
                          onChanged: (v) => apps.updateVolume(v),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Row 3: Authentic iOS 18 Circular Controls (Torch, Timer, Calculator, Camera)
          IosStaggeredEntrance(
            index: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _Ios18CircleControl(
                  icon: Icons.flashlight_on_rounded,
                  active: apps.torchOn,
                  activeBg: Colors.white,
                  activeFg: Colors.black,
                  onTap: () {
                    _feedback(settings);
                    apps.toggleTorch();
                  },
                ),
                _Ios18CircleControl(
                  icon: CupertinoIcons.timer,
                  active: false,
                  activeBg: Colors.white,
                  activeFg: Colors.black,
                  onTap: () {
                    _feedback(settings);
                    Navigator.pop(context);
                    IosAppsRouter.openClock(context);
                  },
                ),
                _Ios18CircleControl(
                  icon: Icons.calculate_rounded,
                  active: false,
                  activeBg: Colors.white,
                  activeFg: Colors.black,
                  onTap: () {
                    _feedback(settings);
                    Navigator.pop(context);
                    IosAppsRouter.openCalculator(context);
                  },
                ),
                _Ios18CircleControl(
                  icon: CupertinoIcons.camera_fill,
                  active: false,
                  activeBg: Colors.white,
                  activeFg: Colors.black,
                  onTap: () {
                    _feedback(settings);
                    Navigator.pop(context);
                    IosAppsRouter.openCamera(context);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Row 4: Lock Screen, Dark Mode, Notes, Settings
          IosStaggeredEntrance(
            index: 3,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _Ios18CircleControl(
                  icon: CupertinoIcons.lock_fill,
                  active: false,
                  activeBg: Colors.white,
                  activeFg: Colors.black,
                  onTap: () {
                    IosFeedbackService.lock(
                      haptics: settings.hapticsEnabled,
                      sounds: settings.soundsEnabled,
                    );
                    Navigator.pop(context);
                    IosLockScreen.show(context);
                  },
                ),
                _Ios18CircleControl(
                  icon: settings.isDarkMode
                      ? CupertinoIcons.moon_stars_fill
                      : CupertinoIcons.sun_max_fill,
                  active: settings.isDarkMode,
                  activeBg: Colors.white,
                  activeFg: Colors.black,
                  onTap: () {
                    _feedback(settings);
                    settings.setDarkMode(!settings.isDarkMode);
                  },
                ),
                _Ios18CircleControl(
                  icon: CupertinoIcons.doc_text_fill,
                  active: false,
                  activeBg: IosColors.systemYellow,
                  activeFg: Colors.black,
                  onTap: () {
                    _feedback(settings);
                    Navigator.pop(context);
                    IosAppsRouter.openNotes(context, openComposer: true);
                  },
                ),
                _Ios18CircleControl(
                  icon: CupertinoIcons.settings,
                  active: false,
                  activeBg: Colors.white,
                  activeFg: Colors.black,
                  onTap: () {
                    _feedback(settings);
                    Navigator.pop(context);
                    IosAppsRouter.openSettings(context);
                  },
                ),
              ],
            ),
          ),
          const Spacer(),
          Text(
            'iPhone 16 Pro • Control Center',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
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
    );
  }

  Widget _buildConnectivityCard(LauncherProvider settings, AppsProvider apps) {
    return IosGlassContainer(
      borderRadius: 30,
      color: const Color(0xFF1C1C1E).withValues(alpha: 0.72),
      padding: const EdgeInsets.all(14),
      child: SizedBox(
        height: 124,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _CircleRadio(
                  icon: CupertinoIcons.airplane,
                  active: apps.airplaneEnabled,
                  activeColor: IosColors.systemOrange,
                  onTap: () {
                    _feedback(settings);
                    NativeLauncherService.openSystemSettings('airplane');
                  },
                ),
                _CircleRadio(
                  icon: Icons.cell_tower_rounded,
                  active: !apps.airplaneEnabled,
                  activeColor: IosColors.systemGreen,
                  onTap: () {
                    _feedback(settings);
                    NativeLauncherService.openInternetPanel();
                  },
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _CircleRadio(
                  icon: CupertinoIcons.wifi,
                  active: apps.wifiEnabled,
                  activeColor: IosColors.systemBlue,
                  onTap: () {
                    _feedback(settings);
                    NativeLauncherService.openInternetPanel();
                  },
                ),
                _CircleRadio(
                  icon: CupertinoIcons.bluetooth,
                  active: apps.bluetoothEnabled,
                  activeColor: IosColors.systemBlue,
                  onTap: () {
                    _feedback(settings);
                    NativeLauncherService.openSystemSettings('bluetooth');
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveMediaCard(
    LauncherProvider settings,
    AppsProvider apps,
    IosMediaState media,
  ) {
    final title = media.hasActive && media.title.isNotEmpty
        ? media.title
        : 'Not Playing';
    final artist = media.hasActive && media.artist.isNotEmpty
        ? media.artist
        : (apps.notifListenerEnabled
            ? 'Play YouTube / Music'
            : 'Enable Notif Access');

    return IosGlassContainer(
      borderRadius: 30,
      color: const Color(0xFF1C1C1E).withValues(alpha: 0.72),
      padding: const EdgeInsets.all(14),
      child: SizedBox(
        height: 124,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () async {
                _feedback(settings);
                if (media.hasActive) {
                  Navigator.pop(context);
                  await apps.openActiveMediaApp();
                } else if (!apps.notifListenerEnabled) {
                  await NativeLauncherService
                      .openNotificationListenerSettings();
                }
              },
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: media.artworkBytes != null
                        ? Image.memory(
                            media.artworkBytes!,
                            width: 38,
                            height: 38,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                          )
                        : Container(
                            width: 38,
                            height: 38,
                            color: media.hasActive
                                ? IosColors.systemGreen.withValues(alpha: 0.28)
                                : Colors.white.withValues(alpha: 0.14),
                            child: const Icon(
                              CupertinoIcons.music_note_2,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.62),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                IosSpringButton(
                  pressedScale: 0.82,
                  showGlassFlash: false,
                  onTap: () {
                    _feedback(settings);
                    apps.mediaControl('previous');
                  },
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(
                      CupertinoIcons.backward_end_fill,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                IosSpringButton(
                  pressedScale: 0.82,
                  showGlassFlash: false,
                  onTap: () {
                    _feedback(settings);
                    apps.mediaControl('play_pause');
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      media.isPlaying
                          ? CupertinoIcons.pause_fill
                          : CupertinoIcons.play_fill,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                ),
                IosSpringButton(
                  pressedScale: 0.82,
                  showGlassFlash: false,
                  onTap: () {
                    _feedback(settings);
                    apps.mediaControl('next');
                  },
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(
                      CupertinoIcons.forward_end_fill,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
          ],
        ),
      ),
    );
  }
}

class _ShadeTabPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ShadeTabPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: IosSpring.snappy,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.black : Colors.white70,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _CircleRadio extends StatelessWidget {
  final IconData icon;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _CircleRadio({
    required this.icon,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IosSpringButton(
      pressedScale: 0.88,
      showGlassFlash: false,
      onTap: onTap,
      child: IosLiquidCircleGlass(
        size: 54,
        active: active,
        tintColor: active ? activeColor : Colors.white.withValues(alpha: 0.14),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}

class _Ios18CircleControl extends StatelessWidget {
  final IconData icon;
  final bool active;
  final Color activeBg;
  final Color activeFg;
  final VoidCallback onTap;

  const _Ios18CircleControl({
    required this.icon,
    required this.active,
    required this.activeBg,
    required this.activeFg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IosSpringButton(
      pressedScale: 0.88,
      showGlassFlash: false,
      onTap: onTap,
      child: IosLiquidCircleGlass(
        size: 68,
        active: active,
        tintColor: active
            ? activeBg
            : const Color(0xFF1C1C1E).withValues(alpha: 0.72),
        child: Icon(
          icon,
          color: active ? activeFg : Colors.white,
          size: 25,
        ),
      ),
    );
  }
}

class _LiquidVerticalSlider extends StatefulWidget {
  final IconData icon;
  final double value;
  final ValueChanged<double> onChanged;

  const _LiquidVerticalSlider({
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  @override
  State<_LiquidVerticalSlider> createState() => _LiquidVerticalSliderState();
}

class _LiquidVerticalSliderState extends State<_LiquidVerticalSlider> {
  double _stretchY = 1.0;

  void _update(Offset pos, double h) {
    final raw = 1.0 - (pos.dy / h);
    widget.onChanged(raw.clamp(0.0, 1.0));
    if (raw > 1.0 || raw < 0.0) {
      final over = (raw > 1.0 ? raw - 1.0 : -raw).clamp(0.0, 0.35);
      setState(() => _stretchY = 1.0 + over * 0.14);
    } else if (_stretchY != 1.0) {
      setState(() => _stretchY = 1.0);
    }
  }

  void _release() {
    if (_stretchY != 1.0) setState(() => _stretchY = 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: _stretchY),
      duration: const Duration(milliseconds: 200),
      curve: IosSpring.bouncy,
      builder: (ctx, sy, child) {
        final sx = 1.0 - (sy - 1.0) * 0.45;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.diagonal3Values(sx, sy, 1.0),
          child: child,
        );
      },
      child: SizedBox(
        height: 150,
        child: LayoutBuilder(
          builder: (ctx, c) {
            final h = c.maxHeight;
            return GestureDetector(
              onTapDown: (d) => _update(d.localPosition, h),
              onTapUp: (_) => _release(),
              onVerticalDragUpdate: (d) => _update(d.localPosition, h),
              onVerticalDragEnd: (_) => _release(),
              onVerticalDragCancel: _release,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: Container(
                  width: double.infinity,
                  color: const Color(0xFF1C1C1E).withValues(alpha: 0.72),
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 60),
                        width: double.infinity,
                        height: h * widget.value.clamp(0.0, 1.0),
                        color: Colors.white.withValues(alpha: 0.96),
                      ),
                      Positioned(
                        bottom: 15,
                        child: Icon(
                          widget.icon,
                          size: 22,
                          color: widget.value > 0.24
                              ? Colors.black87
                              : Colors.white,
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
    );
  }
}

class _CornerCircleBtn extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _CornerCircleBtn({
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
        size: 48,
        active: active,
        tintColor: active
            ? Colors.white
            : const Color(0xFF1C1C1E).withValues(alpha: 0.72),
        child: Icon(
          icon,
          color: active ? Colors.black : Colors.white,
          size: 20,
        ),
      ),
    );
  }
}
