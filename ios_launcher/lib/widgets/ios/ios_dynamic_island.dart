import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_theme.dart';
import '../../models/ios_media_state.dart';
import '../../providers/apps_provider.dart';
import '../../providers/launcher_provider.dart';

class IosDynamicIsland extends StatelessWidget {
  final VoidCallback onOpenControlCenter;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenSettings;

  const IosDynamicIsland({
    super.key,
    required this.onOpenControlCenter,
    required this.onOpenNotifications,
    required this.onOpenSettings,
  });

  void _openExpandedIsland(BuildContext context) {
    final settings = context.read<LauncherProvider>();
    IosFeedbackService.heavy(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dynamic Island',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 340),
      pageBuilder: (ctx, a1, a2) => _MorphingDynamicIslandOverlay(
        animation: a1,
        onOpenControlCenter: onOpenControlCenter,
        onOpenNotifications: onOpenNotifications,
        onOpenSettings: onOpenSettings,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final apps = context.watch<AppsProvider>();
    final media = apps.mediaState;
    final hasMusic = media.hasActive;
    final notifCount = apps.notifications.length;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openExpandedIsland(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutBack,
          width: hasMusic ? 150 : (notifCount > 0 ? 126 : 114),
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.12),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.38),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: hasMusic
              ? _buildMusicPill(media)
              : _buildDefaultPill(apps, notifCount),
        ),
      ),
    );
  }

  Widget _buildMusicPill(IosMediaState media) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: media.artworkBytes != null
              ? Image.memory(
                  media.artworkBytes!,
                  width: 19,
                  height: 19,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                )
              : Container(
                  width: 19,
                  height: 19,
                  color: IosColors.systemGreen,
                  child: const Icon(
                    CupertinoIcons.music_note_2,
                    color: Colors.white,
                    size: 11,
                  ),
                ),
        ),
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: const Color(0xFF121A2B),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF28395C), width: 1),
          ),
        ),
        _LiveAudioBars(
          playing: media.isPlaying,
          color: const Color(0xFF4CD964),
          height: 13,
        ),
      ],
    );
  }

  Widget _buildDefaultPill(AppsProvider apps, int notifCount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (notifCount > 0)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                CupertinoIcons.bell_fill,
                size: 12,
                color: IosColors.systemBlue,
              ),
              const SizedBox(width: 3),
              Text(
                '$notifCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          )
        else
          Icon(
            apps.isCharging
                ? CupertinoIcons.bolt_fill
                : CupertinoIcons.sparkles,
            size: 12,
            color: apps.isCharging
                ? IosColors.systemGreen
                : IosColors.systemBlue,
          ),
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: const Color(0xFF121A2B),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF28395C), width: 1),
          ),
        ),
        Text(
          '${apps.batteryLevel}%',
          style: TextStyle(
            color: apps.isCharging ? IosColors.systemGreen : Colors.white70,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _MorphingDynamicIslandOverlay extends StatelessWidget {
  final Animation<double> animation;
  final VoidCallback onOpenControlCenter;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenSettings;

  const _MorphingDynamicIslandOverlay({
    required this.animation,
    required this.onOpenControlCenter,
    required this.onOpenNotifications,
    required this.onOpenSettings,
  });

  String _formatMs(int ms) {
    if (ms <= 0) return '0:00';
    final totalSec = ms ~/ 1000;
    final m = totalSec ~/ 60;
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final apps = context.watch<AppsProvider>();
    final settings = context.watch<LauncherProvider>();
    final media = apps.mediaState;
    final latestNotif =
        apps.notifications.isNotEmpty ? apps.notifications.first : null;

    final maxW = MediaQuery.of(context).size.width - 28;
    final targetH = media.hasActive ? 186.0 : 148.0;
    final morphCurve = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeInCubic,
    );
    final fadeCurve = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.32, 1.0, curve: Curves.easeOut),
      reverseCurve: const Interval(0.0, 0.45, curve: Curves.easeIn),
    );

    return Material(
      color: Colors.transparent,
      child: AnimatedBuilder(
        animation: animation,
        builder: (ctx, _) {
          final t = morphCurve.value.clamp(0.0, 1.08);
          final w = lerpDouble(150, maxW, t)!.clamp(150.0, maxW + 6);
          final h = lerpDouble(30, targetH, t)!.clamp(30.0, targetH + 8);
          final radius = lerpDouble(20, 40, t.clamp(0.0, 1.0))!;

          return Stack(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.pop(context),
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.34 * animation.value),
                  child: const SizedBox.expand(),
                ),
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Container(
                      width: w,
                      height: h,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: const Color(0xFC07080B),
                        borderRadius: BorderRadius.circular(radius),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                          width: 0.9,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.65),
                            blurRadius: 30,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      child: FadeTransition(
                        opacity: fadeCurve,
                        child: SingleChildScrollView(
                          physics: const NeverScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(18),
                          child: media.hasActive
                              ? _buildExpandedMusicPlayer(
                                  context,
                                  apps,
                                  settings,
                                  media,
                                )
                              : _buildExpandedStatus(
                                  context,
                                  apps,
                                  latestNotif,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildExpandedMusicPlayer(
    BuildContext context,
    AppsProvider apps,
    LauncherProvider settings,
    IosMediaState media,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () async {
            Navigator.pop(context);
            await apps.openActiveMediaApp();
          },
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: media.artworkBytes != null
                    ? Image.memory(
                        media.artworkBytes!,
                        width: 54,
                        height: 54,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                      )
                    : Container(
                        width: 54,
                        height: 54,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF34C759), Color(0xFF0A84FF)],
                          ),
                        ),
                        child: const Icon(
                          CupertinoIcons.music_note_2,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
              ),
              const SizedBox(width: 13),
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
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      media.artist.isNotEmpty
                          ? media.artist
                          : (media.appName.isNotEmpty
                              ? media.appName
                              : 'Media Session'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.66),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _LiveAudioBars(
                playing: media.isPlaying,
                color: const Color(0xFF4CD964),
                height: 20,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Text(
              _formatMs(media.positionMs),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: media.progress,
                  minHeight: 4,
                  backgroundColor: Colors.white.withValues(alpha: 0.18),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _formatMs(media.durationMs),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            GestureDetector(
              onTap: () {
                IosFeedbackService.tap(
                  haptics: settings.hapticsEnabled,
                  sounds: settings.soundsEnabled,
                );
                apps.mediaControl('previous');
              },
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(
                  CupertinoIcons.backward_end_fill,
                  color: Colors.white,
                  size: 24,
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
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  media.isPlaying
                      ? CupertinoIcons.pause_fill
                      : CupertinoIcons.play_fill,
                  color: Colors.white,
                  size: 24,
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
                padding: EdgeInsets.all(8),
                child: Icon(
                  CupertinoIcons.forward_end_fill,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
            GestureDetector(
              onTap: () async {
                Navigator.pop(context);
                await apps.openActiveMediaApp();
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  CupertinoIcons.arrow_up_right,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildExpandedStatus(
    BuildContext context,
    AppsProvider apps,
    dynamic latestNotif,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (latestNotif != null)
          GestureDetector(
            onTap: () async {
              Navigator.pop(context);
              await apps.openNotification(latestNotif.key as String);
            },
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: IosColors.systemBlue.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    (latestNotif.appName as String).isNotEmpty
                        ? (latestNotif.appName as String)[0].toUpperCase()
                        : 'N',
                    style: const TextStyle(
                      color: IosColors.systemBlue,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${latestNotif.appName} • ${latestNotif.title}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        (latestNotif.text as String).isNotEmpty
                            ? latestNotif.text as String
                            : 'Tap to open',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: (apps.isCharging
                          ? IosColors.systemGreen
                          : IosColors.systemBlue)
                      .withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  apps.isCharging
                      ? CupertinoIcons.battery_charging
                      : CupertinoIcons.device_phone_portrait,
                  color: apps.isCharging
                      ? IosColors.systemGreen
                      : IosColors.systemBlue,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      apps.isCharging
                          ? 'Charging • ${apps.batteryLevel}%'
                          : 'Dynamic Island',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Play music in YouTube or Spotify for live controls',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _IslandQuickButton(
                icon: CupertinoIcons.slider_horizontal_3,
                label: 'Controls',
                color: IosColors.systemBlue,
                onTap: () {
                  Navigator.pop(context);
                  onOpenControlCenter();
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _IslandQuickButton(
                icon: CupertinoIcons.bell_fill,
                label: 'Alerts',
                color: IosColors.systemOrange,
                onTap: () {
                  Navigator.pop(context);
                  onOpenNotifications();
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _IslandQuickButton(
                icon: CupertinoIcons.settings,
                label: 'Settings',
                color: Colors.white.withValues(alpha: 0.16),
                onTap: () {
                  Navigator.pop(context);
                  onOpenSettings();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LiveAudioBars extends StatefulWidget {
  final bool playing;
  final Color color;
  final double height;

  const _LiveAudioBars({
    required this.playing,
    required this.color,
    this.height = 14,
  });

  @override
  State<_LiveAudioBars> createState() => _LiveAudioBarsState();
}

class _LiveAudioBarsState extends State<_LiveAudioBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.playing) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant _LiveAudioBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.playing && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (ctx, _) {
        final t = _ctrl.value * 2 * math.pi;
        return SizedBox(
          height: widget.height,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(4, (i) {
              final factor = widget.playing
                  ? (0.3 + 0.7 * (0.5 + 0.5 * math.sin(t + i * 1.4)))
                  : 0.25;
              return Container(
                width: 2.4,
                height: widget.height * factor,
                margin: const EdgeInsets.symmetric(horizontal: 1),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}

class _IslandQuickButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _IslandQuickButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: Colors.white),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
