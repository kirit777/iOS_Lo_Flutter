import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/installed_app.dart';

class IosIconPack {
  static Widget? buildOverride(InstalledApp app, double size) {
    final name = app.name.trim().toLowerCase();
    final pkg = app.packageName.trim().toLowerCase();

    if (_matchesExact(
      name,
      pkg,
      exactNames: const ['calendar', 'google calendar', 'samsung calendar'],
      exactPackages: const [
        'com.google.android.calendar',
        'com.android.calendar',
        'com.samsung.android.calendar',
        'com.oneplus.calendar',
        'com.miui.calendar',
      ],
    )) {
      return _LiveIosCalendarIcon(size: size);
    }

    if (_matchesExact(
      name,
      pkg,
      exactNames: const ['clock', 'alarms', 'alarm'],
      exactPackages: const [
        'com.google.android.deskclock',
        'com.android.deskclock',
        'com.sec.android.app.clockpackage',
        'com.oneplus.deskclock',
        'com.android.BBKClock',
      ],
    )) {
      return _LiveIosClockIcon(size: size);
    }

    if (_matchesExact(
      name,
      pkg,
      exactNames: const ['phone', 'dialer', 'calls'],
      exactPackages: const [
        'com.google.android.dialer',
        'com.android.dialer',
        'com.samsung.android.dialer',
        'com.android.contacts.activities.DialtactsActivity',
        'com.oneplus.dialer',
      ],
    )) {
      return _gradientIcon(
        size: size,
        colors: const [Color(0xFF63F27C), Color(0xFF28CD41)],
        icon: CupertinoIcons.phone_fill,
      );
    }

    if (_matchesExact(
      name,
      pkg,
      exactNames: const ['messages', 'messaging', 'sms'],
      exactPackages: const [
        'com.google.android.apps.messaging',
        'com.android.mms',
        'com.samsung.android.messaging',
        'com.oneplus.mms',
      ],
    )) {
      return _gradientIcon(
        size: size,
        colors: const [Color(0xFF65F27F), Color(0xFF22C53D)],
        icon: CupertinoIcons.chat_bubble_fill,
      );
    }

    if (_matchesExact(
      name,
      pkg,
      exactNames: const ['camera'],
      exactPackages: const [
        'com.android.camera',
        'com.android.camera2',
        'com.google.android.GoogleCamera',
        'com.sec.android.app.camera',
        'com.oneplus.camera',
        'com.oppo.camera',
        'net.sourceforge.opencamera',
      ],
    )) {
      return _IosCameraIcon(size: size);
    }

    if (_matchesExact(
      name,
      pkg,
      exactNames: const ['photos', 'gallery', 'album'],
      exactPackages: const [
        'com.google.android.apps.photos',
        'com.sec.android.gallery3d',
        'com.miui.gallery',
        'com.oneplus.gallery',
        'com.coloros.gallery3d',
      ],
    )) {
      return _IosPhotosIcon(size: size);
    }

    if (_matchesExact(
      name,
      pkg,
      exactNames: const ['settings'],
      exactPackages: const [
        'com.android.settings',
      ],
    )) {
      return _gradientIcon(
        size: size,
        colors: const [Color(0xFFD5D7DC), Color(0xFF8E929B)],
        icon: CupertinoIcons.gear_solid,
        iconColor: const Color(0xFF2C2C2E),
      );
    }

    if (_matchesExact(
      name,
      pkg,
      exactNames: const ['safari', 'chrome', 'browser', 'internet', 'samsung internet'],
      exactPackages: const [
        'com.android.chrome',
        'com.sec.android.app.sbrowser',
        'org.mozilla.firefox',
        'com.brave.browser',
        'com.opera.browser',
      ],
    )) {
      return _gradientIcon(
        size: size,
        colors: const [Color(0xFF4AD2FF), Color(0xFF007AFF)],
        icon: CupertinoIcons.compass_fill,
        iconSizeRatio: 0.62,
      );
    }

    if (_matchesExact(
      name,
      pkg,
      exactNames: const ['gmail', 'mail', 'email', 'outlook'],
      exactPackages: const [
        'com.google.android.gm',
        'com.samsung.android.email.provider',
        'com.microsoft.office.outlook',
      ],
    )) {
      return _gradientIcon(
        size: size,
        colors: const [Color(0xFF28A8FF), Color(0xFF0066F5)],
        icon: CupertinoIcons.mail_solid,
      );
    }

    if (_matchesExact(
      name,
      pkg,
      exactNames: const ['calculator'],
      exactPackages: const [
        'com.google.android.calculator',
        'com.android.calculator2',
        'com.sec.android.app.popupcalculator',
        'com.miui.calculator',
        'com.oneplus.calculator',
      ],
    )) {
      return _gradientIcon(
        size: size,
        colors: const [Color(0xFF3A3A3C), Color(0xFF1C1C1E)],
        icon: Icons.calculate_rounded,
        iconColor: const Color(0xFFFF9F0A),
        iconSizeRatio: 0.58,
      );
    }

    if (_matchesExact(
      name,
      pkg,
      exactNames: const ['notes', 'keep notes', 'samsung notes', 'notepad'],
      exactPackages: const [
        'com.google.android.keep',
        'com.samsung.android.app.notes',
        'com.miui.notes',
      ],
    )) {
      return _IosNotesIcon(size: size);
    }

    if (_matchesExact(
      name,
      pkg,
      exactNames: const ['music', 'yt music', 'youtube music', 'apple music'],
      exactPackages: const [
        'com.google.android.apps.youtube.music',
        'com.sec.android.app.music',
        'com.apple.android.music',
        'com.miui.player',
      ],
    )) {
      return _gradientIcon(
        size: size,
        colors: const [Color(0xFFFF4F6F), Color(0xFFFA233B)],
        icon: CupertinoIcons.music_note_2,
      );
    }

    if (_matchesExact(
      name,
      pkg,
      exactNames: const ['maps', 'google maps'],
      exactPackages: const [
        'com.google.android.apps.maps',
      ],
    )) {
      return _gradientIcon(
        size: size,
        colors: const [Color(0xFF3CD070), Color(0xFF1B8EF2)],
        icon: CupertinoIcons.map_fill,
      );
    }

    if (_matchesExact(
      name,
      pkg,
      exactNames: const ['files', 'my files', 'file manager'],
      exactPackages: const [
        'com.google.android.documentsui',
        'com.android.documentsui',
        'com.google.android.apps.nbu.files',
        'com.sec.android.app.myfiles',
      ],
    )) {
      return _gradientIcon(
        size: size,
        colors: const [Color(0xFF5AC8FA), Color(0xFF007AFF)],
        icon: CupertinoIcons.folder_fill,
      );
    }

    if (_matchesExact(
      name,
      pkg,
      exactNames: const ['contacts'],
      exactPackages: const [
        'com.google.android.contacts',
        'com.android.contacts',
        'com.samsung.android.app.contacts',
      ],
    )) {
      return _gradientIcon(
        size: size,
        colors: const [Color(0xFFB4B4BC), Color(0xFF7E7E87)],
        icon: CupertinoIcons.person_crop_circle_fill,
      );
    }

    if (_matchesExact(
      name,
      pkg,
      exactNames: const ['weather'],
      exactPackages: const [
        'com.sec.android.daemonapp',
        'com.miui.weather2',
        'net.oneplus.weather',
      ],
    )) {
      return _gradientIcon(
        size: size,
        colors: const [Color(0xFF1D74F5), Color(0xFF58B8FF)],
        icon: CupertinoIcons.sun_max_fill,
        iconColor: const Color(0xFFFFD60A),
      );
    }

    if (_matchesExact(
      name,
      pkg,
      exactNames: const ['play store', 'google play store', 'app store'],
      exactPackages: const [
        'com.android.vending',
      ],
    )) {
      return _gradientIcon(
        size: size,
        colors: const [Color(0xFF1FC2FF), Color(0xFF007AFF)],
        icon: CupertinoIcons.bag_fill,
      );
    }

    return null;
  }

  static bool _matchesExact(
    String name,
    String pkg, {
    required List<String> exactNames,
    required List<String> exactPackages,
  }) {
    if (exactNames.contains(name)) return true;
    for (final p in exactPackages) {
      if (pkg == p.toLowerCase()) return true;
    }
    return false;
  }

  static Widget _gradientIcon({
    required double size,
    required List<Color> colors,
    required IconData icon,
    Color iconColor = Colors.white,
    double iconSizeRatio = 0.54,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: iconColor, size: size * iconSizeRatio),
    );
  }
}

class _LiveIosCalendarIcon extends StatelessWidget {
  final double size;

  const _LiveIosCalendarIcon({required this.size});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final weekday = DateFormat('EEE').format(now).toUpperCase();
    final day = DateFormat('d').format(now);

    return Container(
      width: size,
      height: size,
      color: Colors.white,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            weekday,
            style: TextStyle(
              color: const Color(0xFFFF3B30),
              fontSize: size * 0.19,
              fontWeight: FontWeight.w700,
              height: 1.0,
            ),
          ),
          Text(
            day,
            style: TextStyle(
              color: const Color(0xFF1C1C1E),
              fontSize: size * 0.48,
              fontWeight: FontWeight.w300,
              height: 1.05,
              letterSpacing: -1.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveIosClockIcon extends StatefulWidget {
  final double size;

  const _LiveIosClockIcon({required this.size});

  @override
  State<_LiveIosClockIcon> createState() => _LiveIosClockIconState();
}

class _LiveIosClockIconState extends State<_LiveIosClockIcon> {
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
    return Container(
      width: widget.size,
      height: widget.size,
      color: const Color(0xFF1C1C1E),
      padding: EdgeInsets.all(widget.size * 0.08),
      child: CustomPaint(
        painter: _ClockDialPainter(_now),
      ),
    );
  }
}

class _ClockDialPainter extends CustomPainter {
  final DateTime time;

  _ClockDialPainter(this.time);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    canvas.drawCircle(center, radius, Paint()..color = Colors.white);

    final tickPaint = Paint()
      ..color = Colors.black87
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 12; i++) {
      final angle = (i * 30 - 90) * math.pi / 180;
      final outer = Offset(
        center.dx + (radius - 2) * math.cos(angle),
        center.dy + (radius - 2) * math.sin(angle),
      );
      final inner = Offset(
        center.dx + (radius - 5) * math.cos(angle),
        center.dy + (radius - 5) * math.sin(angle),
      );
      canvas.drawLine(inner, outer, tickPaint);
    }

    final hourAngle =
        (((time.hour % 12) + time.minute / 60.0) * 30 - 90) * math.pi / 180;
    final minAngle =
        ((time.minute + time.second / 60.0) * 6 - 90) * math.pi / 180;
    final secAngle = (time.second * 6 - 90) * math.pi / 180;

    canvas.drawLine(
      center,
      Offset(
        center.dx + radius * 0.48 * math.cos(hourAngle),
        center.dy + radius * 0.48 * math.sin(hourAngle),
      ),
      Paint()
        ..color = Colors.black
        ..strokeWidth = 2.4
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
        ..strokeWidth = 1.7
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawLine(
      center,
      Offset(
        center.dx + radius * 0.80 * math.cos(secAngle),
        center.dy + radius * 0.80 * math.sin(secAngle),
      ),
      Paint()
        ..color = const Color(0xFFFF9500)
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(center, 2.2, Paint()..color = const Color(0xFFFF9500));
  }

  @override
  bool shouldRepaint(covariant _ClockDialPainter oldDelegate) =>
      oldDelegate.time.second != time.second;
}

class _IosCameraIcon extends StatelessWidget {
  final double size;

  const _IosCameraIcon({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE5E6EA), Color(0xFFB1B3BA)],
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        CupertinoIcons.camera_fill,
        color: const Color(0xFF222225),
        size: size * 0.56,
      ),
    );
  }
}

class _IosPhotosIcon extends StatelessWidget {
  final double size;

  const _IosPhotosIcon({required this.size});

  @override
  Widget build(BuildContext context) {
    const petalColors = [
      Color(0xFFFF3B30),
      Color(0xFFFF9500),
      Color(0xFFFFCC00),
      Color(0xFF34C759),
      Color(0xFF5AC8FA),
      Color(0xFF007AFF),
      Color(0xFFAF52DE),
      Color(0xFFFF2D55),
    ];

    return Container(
      width: size,
      height: size,
      color: Colors.white,
      child: Center(
        child: SizedBox(
          width: size * 0.72,
          height: size * 0.72,
          child: Stack(
            alignment: Alignment.center,
            children: List.generate(8, (i) {
              final angle = i * (math.pi / 4);
              return Transform.rotate(
                angle: angle,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    width: size * 0.18,
                    height: size * 0.34,
                    decoration: BoxDecoration(
                      color: petalColors[i].withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(size * 0.1),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _IosNotesIcon extends StatelessWidget {
  final double size;

  const _IosNotesIcon({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      color: Colors.white,
      child: Column(
        children: [
          Container(
            height: size * 0.28,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFFFD60A), Color(0xFFFFB800)],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: size * 0.14),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(
                  3,
                  (_) => Container(
                    height: 1.4,
                    color: Colors.black.withValues(alpha: 0.14),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
