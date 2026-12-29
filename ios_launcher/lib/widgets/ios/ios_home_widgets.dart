import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_animations.dart';
import '../../core/theme/ios_theme.dart';
import '../../providers/apps_provider.dart';
import '../../providers/launcher_provider.dart';
import '../../screens/ios_apps/ios_apps_router.dart';

class IosWidgetCatalogItem {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  const IosWidgetCatalogItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  static const List<IosWidgetCatalogItem> all = [
    IosWidgetCatalogItem(
      id: 'weather',
      title: 'Weather',
      subtitle: 'Live local temperature, condition & high/low',
      icon: CupertinoIcons.cloud_sun_fill,
      color: Color(0xFF1E88E5),
    ),
    IosWidgetCatalogItem(
      id: 'batteries',
      title: 'Batteries',
      subtitle: 'Live phone battery ring & charging status',
      icon: CupertinoIcons.battery_75_percent,
      color: IosColors.systemGreen,
    ),
    IosWidgetCatalogItem(
      id: 'clock',
      title: 'Clock',
      subtitle: 'Live ticking Apple analog watch face',
      icon: CupertinoIcons.clock_fill,
      color: Color(0xFF2C2C2E),
    ),
    IosWidgetCatalogItem(
      id: 'calendar',
      title: 'Calendar',
      subtitle: 'Today’s date, weekday & live alerts summary',
      icon: CupertinoIcons.calendar,
      color: IosColors.systemRed,
    ),
    IosWidgetCatalogItem(
      id: 'reminders',
      title: 'Reminders',
      subtitle: 'Interactive checkable tasks right on Home',
      icon: CupertinoIcons.list_bullet,
      color: IosColors.systemBlue,
    ),
    IosWidgetCatalogItem(
      id: 'notes',
      title: 'Notes',
      subtitle: 'Quick access to your saved notes & editor',
      icon: CupertinoIcons.doc_text_fill,
      color: Color(0xFFE5A900),
    ),
    IosWidgetCatalogItem(
      id: 'photos',
      title: 'Photos',
      subtitle: 'Featured photo from your device library',
      icon: CupertinoIcons.photo_fill,
      color: IosColors.systemOrange,
    ),
    IosWidgetCatalogItem(
      id: 'music',
      title: 'Music',
      subtitle: 'Live YouTube / Spotify artwork & controls',
      icon: CupertinoIcons.music_note_2,
      color: Color(0xFFFA233B),
    ),
  ];
}

class IosHomeWidgetCard extends StatelessWidget {
  final String widgetId;
  final bool isEditing;
  final VoidCallback onOpenControlCenter;
  final VoidCallback? onRemove;

  const IosHomeWidgetCard({
    super.key,
    required this.widgetId,
    required this.isEditing,
    required this.onOpenControlCenter,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final Widget body = switch (widgetId) {
      'weather' => const _AppleWeatherWidget(),
      'batteries' => _AppleBatteriesWidget(onTap: onOpenControlCenter),
      'clock' => const _AppleAnalogClockWidget(),
      'calendar' => const _AppleCalendarWidget(),
      'reminders' => const _AppleRemindersWidget(),
      'notes' => const _AppleNotesWidget(),
      'photos' => const _ApplePhotosWidget(),
      'music' => const _AppleMusicWidget(),
      _ => const _AppleWeatherWidget(),
    };

    final label = IosWidgetCatalogItem.all
        .firstWhere(
          (e) => e.id == widgetId,
          orElse: () => IosWidgetCatalogItem.all.first,
        )
        .title;

    final showLabels = context.select<LauncherProvider, bool>((p) => p.showLabels);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            SizedBox(height: 154, width: double.infinity, child: body),
            if (isEditing && onRemove != null)
              Positioned(
                top: -7,
                left: -7,
                child: GestureDetector(
                  onTap: onRemove,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.90),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.28),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: const Icon(
                      CupertinoIcons.minus,
                      size: 15,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (showLabels) ...[
          const SizedBox(height: 5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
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
  }
}

// -----------------------------------------------------------------------------
// 1. APPLE WEATHER WIDGET
// -----------------------------------------------------------------------------
class _AppleWeatherWidget extends StatelessWidget {
  const _AppleWeatherWidget();

  IconData _icon(int code) {
    if (code == 0) return CupertinoIcons.sun_max_fill;
    if (code == 1 || code == 2) return CupertinoIcons.cloud_sun_fill;
    if (code == 3) return CupertinoIcons.cloud_fill;
    if (code >= 51 && code <= 82) return CupertinoIcons.cloud_rain_fill;
    if (code >= 95) return CupertinoIcons.cloud_bolt_rain_fill;
    return CupertinoIcons.cloud_sun_fill;
  }

  @override
  Widget build(BuildContext context) {
    final weather = context.watch<AppsProvider>().weather;
    final hour = DateTime.now().hour;
    final isNight = hour < 6 || hour >= 19;

    return IosSpringButton(
      highlightRadius: 24,
      onTap: () => IosAppsRouter.openWeather(context),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: ShapeDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isNight
                ? const [Color(0xFF0F203D), Color(0xFF223C66)]
                : const [Color(0xFF1F75DB), Color(0xFF5CA8F7)],
          ),
          shape: ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(52),
          ),
          shadows: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    weather?.city ?? 'Weather',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                const Icon(
                  CupertinoIcons.location_fill,
                  color: Colors.white70,
                  size: 11,
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              weather != null ? '${weather.currentTemp}°' : '--°',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 44,
                fontWeight: FontWeight.w300,
                height: 1.04,
                letterSpacing: -1.6,
              ),
            ),
            const Spacer(),
            Icon(
              _icon(weather?.weatherCode ?? 1),
              color: const Color(0xFFFFD60A),
              size: 19,
            ),
            const SizedBox(height: 2),
            Text(
              weather?.condition ?? 'Tap to refresh',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              weather != null
                  ? 'H:${weather.highTemp}°  L:${weather.lowTemp}°'
                  : 'Live Forecast',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 2. APPLE BATTERIES WIDGET
// -----------------------------------------------------------------------------
class _AppleBatteriesWidget extends StatelessWidget {
  final VoidCallback onTap;

  const _AppleBatteriesWidget({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final apps = context.watch<AppsProvider>();
    final level = apps.batteryLevel;
    final ringColor = apps.isCharging
        ? IosColors.systemGreen
        : (level <= 20 ? IosColors.systemRed : IosColors.systemGreen);

    return IosSpringButton(
      highlightRadius: 24,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: ShapeDecoration(
          color: const Color(0xFF1C1C1E).withValues(alpha: 0.92),
          shape: ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(52),
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.08),
              width: 0.6,
            ),
          ),
          shadows: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 60,
              height: 60,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 58,
                    height: 58,
                    child: CircularProgressIndicator(
                      value: (level / 100.0).clamp(0.02, 1.0),
                      strokeWidth: 5.5,
                      strokeCap: StrokeCap.round,
                      backgroundColor: Colors.white.withValues(alpha: 0.14),
                      valueColor: AlwaysStoppedAnimation<Color>(ringColor),
                    ),
                  ),
                  Icon(
                    apps.isCharging
                        ? CupertinoIcons.bolt_fill
                        : CupertinoIcons.device_phone_portrait,
                    color: apps.isCharging ? IosColors.systemGreen : Colors.white,
                    size: 22,
                  ),
                ],
              ),
            ),
            const Spacer(),
            Text(
              '$level%',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w500,
                letterSpacing: -0.8,
                height: 1.02,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              apps.deviceName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.62),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 3. APPLE LIVE ANALOG CLOCK WIDGET
// -----------------------------------------------------------------------------
class _AppleAnalogClockWidget extends StatefulWidget {
  const _AppleAnalogClockWidget();

  @override
  State<_AppleAnalogClockWidget> createState() =>
      _AppleAnalogClockWidgetState();
}

class _AppleAnalogClockWidgetState extends State<_AppleAnalogClockWidget> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IosSpringButton(
      highlightRadius: 24,
      onTap: () => IosAppsRouter.openClock(context),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: ShapeDecoration(
          color: const Color(0xFF1C1C1E),
          shape: ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(52),
          ),
          shadows: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: AspectRatio(
            aspectRatio: 1,
            child: CustomPaint(
              painter: _AppleClockWidgetPainter(_now),
            ),
          ),
        ),
      ),
    );
  }
}

class _AppleClockWidgetPainter extends CustomPainter {
  final DateTime now;

  const _AppleClockWidgetPainter(this.now);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    canvas.drawCircle(center, radius, Paint()..color = Colors.white);

    // Numerals 12, 3, 6, 9 + tick marks
    for (var i = 0; i < 60; i++) {
      final angle = (i * 6 - 90) * math.pi / 180;
      final isHour = i % 5 == 0;
      final outer = radius - 4;
      final inner = isHour ? radius - 11 : radius - 7;
      canvas.drawLine(
        Offset(center.dx + inner * math.cos(angle),
            center.dy + inner * math.sin(angle)),
        Offset(center.dx + outer * math.cos(angle),
            center.dy + outer * math.sin(angle)),
        Paint()
          ..color = isHour ? Colors.black : Colors.black38
          ..strokeWidth = isHour ? 1.8 : 0.9
          ..strokeCap = StrokeCap.round,
      );
    }

    for (final numLabel in [12, 3, 6, 9]) {
      final angle = (numLabel * 30 - 90) * math.pi / 180;
      final tp = TextPainter(
        text: TextSpan(
          text: '$numLabel',
          style: const TextStyle(
            color: Colors.black,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final r = radius - 22;
      tp.paint(
        canvas,
        Offset(
          center.dx + r * math.cos(angle) - tp.width / 2,
          center.dy + r * math.sin(angle) - tp.height / 2,
        ),
      );
    }

    final hourAngle =
        (((now.hour % 12) + now.minute / 60.0) * 30 - 90) * math.pi / 180;
    final minAngle =
        ((now.minute + now.second / 60.0) * 6 - 90) * math.pi / 180;
    final secAngle = (now.second * 6 - 90) * math.pi / 180;

    canvas.drawLine(
      center,
      Offset(
        center.dx + radius * 0.48 * math.cos(hourAngle),
        center.dy + radius * 0.48 * math.sin(hourAngle),
      ),
      Paint()
        ..color = Colors.black
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawLine(
      center,
      Offset(
        center.dx + radius * 0.72 * math.cos(minAngle),
        center.dy + radius * 0.72 * math.sin(minAngle),
      ),
      Paint()
        ..color = Colors.black
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawLine(
      Offset(
        center.dx - radius * 0.14 * math.cos(secAngle),
        center.dy - radius * 0.14 * math.sin(secAngle),
      ),
      Offset(
        center.dx + radius * 0.80 * math.cos(secAngle),
        center.dy + radius * 0.80 * math.sin(secAngle),
      ),
      Paint()
        ..color = IosColors.systemOrange
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(center, 3.2, Paint()..color = IosColors.systemOrange);
  }

  @override
  bool shouldRepaint(covariant _AppleClockWidgetPainter oldDelegate) =>
      oldDelegate.now.second != now.second;
}

// -----------------------------------------------------------------------------
// 4. APPLE CALENDAR WIDGET
// -----------------------------------------------------------------------------
class _AppleCalendarWidget extends StatelessWidget {
  const _AppleCalendarWidget();

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final reminders = context
        .watch<LauncherProvider>()
        .reminders
        .where((r) => !r.done)
        .toList();
    final notifs = context.watch<AppsProvider>().notifications;

    return IosSpringButton(
      highlightRadius: 24,
      onTap: () => IosAppsRouter.openReminders(context),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: ShapeDecoration(
          color: const Color(0xFF1C1C1E),
          shape: ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(52),
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.08),
              width: 0.6,
            ),
          ),
          shadows: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat('EEEE').format(now).toUpperCase(),
              style: const TextStyle(
                color: IosColors.systemRed,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
            Text(
              DateFormat('d').format(now),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 36,
                fontWeight: FontWeight.w300,
                height: 1.04,
                letterSpacing: -1.0,
              ),
            ),
            const Spacer(),
            if (reminders.isNotEmpty)
              Container(
                padding: const EdgeInsets.only(left: 7),
                decoration: const BoxDecoration(
                  border: Border(
                    left: BorderSide(color: IosColors.systemBlue, width: 2.5),
                  ),
                ),
                child: Text(
                  reminders.first.text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              )
            else
              Text(
                notifs.isEmpty
                    ? 'No more events today'
                    : '${notifs.length} live notifications',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.56),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 5. APPLE INTERACTIVE REMINDERS WIDGET
// -----------------------------------------------------------------------------
class _AppleRemindersWidget extends StatelessWidget {
  const _AppleRemindersWidget();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LauncherProvider>();
    final pending = provider.reminders.where((r) => !r.done).take(3).toList();
    final remainingCount = provider.reminders.where((r) => !r.done).length;

    return GestureDetector(
      onTap: () => IosAppsRouter.openReminders(context),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: ShapeDecoration(
          color: const Color(0xFF1C1C1E),
          shape: ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(52),
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.08),
              width: 0.6,
            ),
          ),
          shadows: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '$remainingCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                  ),
                ),
                const Spacer(),
                Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: IosColors.systemBlue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.list_bullet,
                    color: Colors.white,
                    size: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            const Text(
              'Reminders',
              style: TextStyle(
                color: IosColors.systemBlue,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            if (pending.isEmpty)
              Expanded(
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Text(
                    'All caught up • Tap to add',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.50),
                      fontSize: 11.5,
                    ),
                  ),
                ),
              )
            else
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: pending.map((item) {
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        IosFeedbackService.tap(
                          haptics: provider.hapticsEnabled,
                          sounds: provider.soundsEnabled,
                        );
                        provider.toggleReminder(item.id);
                      },
                      child: Row(
                        children: [
                          Container(
                            width: 15,
                            height: 15,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.45),
                                width: 1.4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              item.text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 6. APPLE NOTES WIDGET
// -----------------------------------------------------------------------------
class _AppleNotesWidget extends StatelessWidget {
  const _AppleNotesWidget();

  @override
  Widget build(BuildContext context) {
    final notes = context.watch<LauncherProvider>().notes;

    return IosSpringButton(
      highlightRadius: 24,
      onTap: () => IosAppsRouter.openNotes(
        context,
        openComposer: notes.isEmpty,
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(
          shape: ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(52),
          ),
        ),
        child: Container(
          decoration: const BoxDecoration(color: Color(0xFF1C1C1E)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFFFD60A), Color(0xFFF0B400)],
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      CupertinoIcons.folder_fill,
                      color: Colors.black87,
                      size: 14,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Notes',
                      style: TextStyle(
                        color: Colors.black87,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Spacer(),
                    Icon(
                      CupertinoIcons.square_pencil,
                      color: Colors.black87,
                      size: 14,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(13, 8, 13, 10),
                  child: notes.isEmpty
                      ? Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Tap to create a quick note',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.52),
                              fontSize: 12,
                            ),
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: notes.take(3).map((n) {
                            return Text(
                              n.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            );
                          }).toList(),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 7. APPLE PHOTOS FEATURED MEMORY WIDGET (REAL DEVICE PHOTOS)
// -----------------------------------------------------------------------------
class _ApplePhotosWidget extends StatelessWidget {
  const _ApplePhotosWidget();

  @override
  Widget build(BuildContext context) {
    final paths = context.watch<AppsProvider>().recentPhotoPaths;
    final photoPath = paths.isNotEmpty && File(paths.first).existsSync()
        ? paths.first
        : null;

    return IosSpringButton(
      highlightRadius: 24,
      onTap: () => IosAppsRouter.openPhotos(context),
      child: ClipPath(
        clipper: ShapeBorderClipper(
          shape: ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(52),
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (photoPath != null)
              Image.file(
                File(photoPath),
                fit: BoxFit.cover,
                cacheWidth: 360,
                gaplessPlayback: true,
              )
            else
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF2B2D42), Color(0xFF1A1B25)],
                  ),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  CupertinoIcons.photo_on_rectangle,
                  color: Colors.white54,
                  size: 34,
                ),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.68),
                  ],
                  stops: const [0.45, 1.0],
                ),
              ),
            ),
            Positioned(
              left: 13,
              right: 13,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    photoPath != null ? 'Featured' : 'Photos',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    photoPath != null
                        ? DateFormat('MMMM d').format(DateTime.now())
                        : 'Tap to allow access',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 8. APPLE MUSIC / NOW PLAYING WIDGET (LIVE MEDIA SESSION)
// -----------------------------------------------------------------------------
class _AppleMusicWidget extends StatelessWidget {
  const _AppleMusicWidget();

  @override
  Widget build(BuildContext context) {
    final apps = context.watch<AppsProvider>();
    final settings = context.read<LauncherProvider>();
    final media = apps.mediaState;

    return GestureDetector(
      onTap: () {
        if (media.hasActive) {
          apps.openActiveMediaApp();
        }
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: ShapeDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFA233B), Color(0xFFB3123A)],
          ),
          shape: ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(52),
          ),
          shadows: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: media.artworkBytes != null
                      ? Image.memory(
                          media.artworkBytes!,
                          width: 46,
                          height: 46,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                        )
                      : Container(
                          width: 46,
                          height: 46,
                          color: Colors.white.withValues(alpha: 0.2),
                          child: const Icon(
                            CupertinoIcons.music_note_2,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                ),
                const Spacer(),
                const Icon(
                  CupertinoIcons.music_note_2,
                  color: Colors.white70,
                  size: 16,
                ),
              ],
            ),
            const Spacer(),
            Text(
              media.hasActive && media.title.isNotEmpty
                  ? media.title
                  : 'Not Playing',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              media.hasActive && media.artist.isNotEmpty
                  ? media.artist
                  : 'Play YouTube / Spotify',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.78),
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: () {
                    IosFeedbackService.tap(
                      haptics: settings.hapticsEnabled,
                      sounds: settings.soundsEnabled,
                    );
                    apps.mediaControl('previous');
                  },
                  child: const Icon(
                    CupertinoIcons.backward_end_fill,
                    color: Colors.white,
                    size: 16,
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
                  child: Icon(
                    media.isPlaying
                        ? CupertinoIcons.pause_fill
                        : CupertinoIcons.play_fill,
                    color: Colors.white,
                    size: 20,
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
                  child: const Icon(
                    CupertinoIcons.forward_end_fill,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// APPLE WIDGET GALLERY SHEET ("+" BUTTON IN EDIT HOME SCREEN MODE)
// -----------------------------------------------------------------------------
class IosWidgetGallerySheet extends StatelessWidget {
  const IosWidgetGallerySheet({super.key});

  static Future<void> show(BuildContext context) {
    return showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => const IosWidgetGallerySheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<LauncherProvider>();
    final activeIds = settings.homeWidgets;

    return Material(
      color: Colors.transparent,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.78,
        decoration: const BoxDecoration(
          color: Color(0xFF141416),
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4.5,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                child: Row(
                  children: [
                    const Text(
                      'Widgets',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const Spacer(),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'Done',
                        style: TextStyle(
                          color: IosColors.systemBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  itemCount: IosWidgetCatalogItem.all.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (ctx, idx) {
                    final item = IosWidgetCatalogItem.all[idx];
                    final isAdded = activeIds.contains(item.id);

                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF222226),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: ShapeDecoration(
                              color: item.color,
                              shape: ContinuousRectangleBorder(
                                borderRadius: BorderRadius.circular(22),
                              ),
                            ),
                            child: Icon(
                              item.icon,
                              color: Colors.white,
                              size: 21,
                            ),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.subtitle,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.58),
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              IosFeedbackService.tap(
                                haptics: settings.hapticsEnabled,
                                sounds: settings.soundsEnabled,
                              );
                              if (isAdded) {
                                settings.removeHomeWidget(item.id);
                              } else {
                                settings.addHomeWidget(item.id);
                              }
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: isAdded
                                    ? IosColors.systemRed
                                        .withValues(alpha: 0.22)
                                    : IosColors.systemBlue,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                isAdded ? 'Remove' : 'Add',
                                style: TextStyle(
                                  color: isAdded
                                      ? IosColors.systemRed
                                      : Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
