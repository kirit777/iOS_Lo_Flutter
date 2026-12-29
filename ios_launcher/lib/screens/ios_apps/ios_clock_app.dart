import 'dart:async';
import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/native_launcher_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_theme.dart';
import '../../providers/launcher_provider.dart';

class _AlarmItem {
  final int hour;
  final int minute;
  final String label;
  final bool enabled;

  const _AlarmItem({
    required this.hour,
    required this.minute,
    required this.label,
    required this.enabled,
  });

  _AlarmItem copyWith({bool? enabled}) => _AlarmItem(
        hour: hour,
        minute: minute,
        label: label,
        enabled: enabled ?? this.enabled,
      );

  Map<String, dynamic> toJson() => {
        'hour': hour,
        'minute': minute,
        'label': label,
        'enabled': enabled,
      };

  factory _AlarmItem.fromJson(Map<String, dynamic> map) => _AlarmItem(
        hour: (map['hour'] as num?)?.toInt() ?? 7,
        minute: (map['minute'] as num?)?.toInt() ?? 0,
        label: (map['label'] as String?) ?? 'Alarm',
        enabled: (map['enabled'] as bool?) ?? true,
      );
}

class IosClockApp extends StatefulWidget {
  const IosClockApp({super.key});

  @override
  State<IosClockApp> createState() => _IosClockAppState();
}

class _IosClockAppState extends State<IosClockApp> {
  static const _alarmsKey = 'ios_clock_alarms_v1';
  int _tabIndex = 1; // Alarms tab matching reference
  DateTime _now = DateTime.now();
  Timer? _clockTick;

  // Alarms
  List<_AlarmItem> _alarms = [];

  // Stopwatch
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _swTicker;
  final List<Duration> _laps = [];

  // Timer
  Duration _timerSelected = const Duration(minutes: 5);
  Duration _timerRemaining = const Duration(minutes: 5);
  bool _timerRunning = false;
  Timer? _countdownTicker;

  @override
  void initState() {
    super.initState();
    _loadAlarms();
    _clockTick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTick?.cancel();
    _swTicker?.cancel();
    _countdownTicker?.cancel();
    super.dispose();
  }

  Future<void> _loadAlarms() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_alarmsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        if (mounted) {
          setState(() {
            _alarms = decoded
                .whereType()
                .map((m) => _AlarmItem.fromJson(Map<String, dynamic>.from(m)))
                .toList();
          });
        }
        return;
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _alarms = const [
          _AlarmItem(hour: 7, minute: 30, label: 'Morning Routine', enabled: true),
          _AlarmItem(hour: 9, minute: 0, label: 'Work Standup', enabled: false),
        ];
      });
    }
  }

  Future<void> _saveAlarms() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _alarmsKey,
      jsonEncode(_alarms.map((a) => a.toJson()).toList()),
    );
  }

  void _openAddAlarmSheet() {
    var picked = DateTime(2026, 1, 1, 7, 0);
    final labelCtrl = TextEditingController(text: 'Alarm');

    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => Container(
        height: 360,
        color: const Color(0xFF1C1C1E),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(color: IosColors.systemOrange),
                      ),
                    ),
                    const Text(
                      'Add Alarm',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () async {
                        final item = _AlarmItem(
                          hour: picked.hour,
                          minute: picked.minute,
                          label: labelCtrl.text.trim().isEmpty
                              ? 'Alarm'
                              : labelCtrl.text.trim(),
                          enabled: true,
                        );
                        setState(() => _alarms = [..._alarms, item]);
                        await _saveAlarms();
                        await NativeLauncherService.setSystemAlarm(
                          hour: item.hour,
                          minute: item.minute,
                          label: item.label,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text(
                        'Save',
                        style: TextStyle(
                          color: IosColors.systemOrange,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: CupertinoTextField(
                  controller: labelCtrl,
                  style: const TextStyle(color: Colors.white),
                  placeholder: 'Alarm Label',
                  placeholderStyle: const TextStyle(color: Colors.white54),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2C2C2E),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Expanded(
                child: CupertinoTheme(
                  data: const CupertinoThemeData(brightness: Brightness.dark),
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.time,
                    initialDateTime: picked,
                    onDateTimeChanged: (dt) => picked = dt,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatAlarmTime(int hour, int minute) {
    final dt = DateTime(2026, 1, 1, hour, minute);
    return DateFormat('h:mm a').format(dt);
  }

  String _formatStopwatch(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    final cs = (d.inMilliseconds.remainder(1000) ~/ 10).toString().padLeft(2, '0');
    return '$m:$s.$cs';
  }

  void _toggleStopwatch() {
    final settings = context.read<LauncherProvider>();
    IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    if (_stopwatch.isRunning) {
      _stopwatch.stop();
      _swTicker?.cancel();
    } else {
      _stopwatch.start();
      _swTicker = Timer.periodic(const Duration(milliseconds: 30), (_) {
        if (mounted) setState(() {});
      });
    }
    setState(() {});
  }

  void _toggleTimer() {
    final settings = context.read<LauncherProvider>();
    IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    if (_timerRunning) {
      _countdownTicker?.cancel();
      setState(() => _timerRunning = false);
      return;
    }
    if (_timerRemaining.inSeconds <= 0) {
      _timerRemaining = _timerSelected;
    }
    setState(() => _timerRunning = true);
    _countdownTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_timerRemaining.inSeconds <= 1) {
        _countdownTicker?.cancel();
        IosFeedbackService.lock(
          haptics: settings.hapticsEnabled,
          sounds: settings.soundsEnabled,
        );
        setState(() {
          _timerRemaining = Duration.zero;
          _timerRunning = false;
        });
      } else {
        setState(() {
          _timerRemaining -= const Duration(seconds: 1);
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        bottom: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: switch (_tabIndex) {
            0 => _buildWorldClockTab(),
            1 => _buildAlarmsTab(),
            2 => _buildStopwatchTab(),
            _ => _buildTimerTab(),
          },
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF0E0E10),
          border: Border(top: BorderSide(color: Color(0xFF262629), width: 0.7)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                _ClockNavBtn(
                  icon: CupertinoIcons.globe,
                  label: 'World Clock',
                  active: _tabIndex == 0,
                  onTap: () => setState(() => _tabIndex = 0),
                ),
                _ClockNavBtn(
                  icon: CupertinoIcons.alarm_fill,
                  label: 'Alarms',
                  active: _tabIndex == 1,
                  onTap: () => setState(() => _tabIndex = 1),
                ),
                _ClockNavBtn(
                  icon: CupertinoIcons.stopwatch_fill,
                  label: 'Stopwatch',
                  active: _tabIndex == 2,
                  onTap: () => setState(() => _tabIndex = 2),
                ),
                _ClockNavBtn(
                  icon: CupertinoIcons.timer,
                  label: 'Timers',
                  active: _tabIndex == 3,
                  onTap: () => setState(() => _tabIndex = 3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWorldClockTab() {
    final utc = _now.toUtc();
    final cities = [
      ('Local Time', _now),
      ('Cupertino', utc.subtract(const Duration(hours: 8))),
      ('New York', utc.subtract(const Duration(hours: 5))),
      ('London', utc),
      ('Dubai', utc.add(const Duration(hours: 4))),
      ('Tokyo', utc.add(const Duration(hours: 9))),
    ];

    return Padding(
      key: const ValueKey('world_clock'),
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(
                  CupertinoIcons.chevron_back,
                  color: IosColors.systemOrange,
                  size: 22,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'World Clock',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.separated(
              physics: const BouncingScrollPhysics(),
              itemCount: cities.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: Color(0xFF262629)),
              itemBuilder: (ctx, idx) {
                final (name, dt) = cities[idx];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateFormat('EEEE, MMM d').format(dt),
                              style: const TextStyle(
                                color: Color(0xFF8E8E93),
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        DateFormat('h:mm a').format(dt),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w300,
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
    );
  }

  Widget _buildAlarmsTab() {
    return Padding(
      key: const ValueKey('alarms_tab'),
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(
                  CupertinoIcons.chevron_back,
                  color: IosColors.systemOrange,
                  size: 22,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Alarms',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _openAddAlarmSheet,
                child: const Icon(
                  CupertinoIcons.add,
                  color: IosColors.systemOrange,
                  size: 26,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Row(
            children: [
              Icon(CupertinoIcons.bed_double_fill, color: Colors.white70, size: 16),
              SizedBox(width: 6),
              Text(
                'Sleep | Wake Up',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1C1C1E),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '7:00 AM',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                    Text(
                      'Tomorrow Morning',
                      style: TextStyle(color: Color(0xFF8E8E93), fontSize: 13),
                    ),
                  ],
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _openAddAlarmSheet,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2C2C2E),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text(
                      'Change',
                      style: TextStyle(
                        color: IosColors.systemOrange,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Other',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.separated(
              physics: const BouncingScrollPhysics(),
              itemCount: _alarms.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: Color(0xFF262629)),
              itemBuilder: (ctx, idx) {
                final alarm = _alarms[idx];
                return Dismissible(
                  key: ValueKey('${alarm.hour}_${alarm.minute}_$idx'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    color: IosColors.systemRed,
                    child: const Text(
                      'Delete',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  onDismissed: (_) {
                    setState(() => _alarms.removeAt(idx));
                    _saveAlarms();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _formatAlarmTime(alarm.hour, alarm.minute),
                              style: TextStyle(
                                color: alarm.enabled
                                    ? Colors.white
                                    : const Color(0xFF8E8E93),
                                fontSize: 34,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                            Text(
                              alarm.label,
                              style: const TextStyle(
                                color: Color(0xFF8E8E93),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        CupertinoSwitch(
                          value: alarm.enabled,
                          activeTrackColor: IosColors.systemGreen,
                          onChanged: (v) async {
                            setState(() {
                              _alarms[idx] = alarm.copyWith(enabled: v);
                            });
                            await _saveAlarms();
                            if (v) {
                              await NativeLauncherService.setSystemAlarm(
                                hour: alarm.hour,
                                minute: alarm.minute,
                                label: alarm.label,
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStopwatchTab() {
    final running = _stopwatch.isRunning;
    return Padding(
      key: const ValueKey('stopwatch_tab'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(
                  CupertinoIcons.chevron_back,
                  color: IosColors.systemOrange,
                  size: 22,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Stopwatch',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 46),
          Text(
            _formatStopwatch(_stopwatch.elapsed),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 66,
              fontWeight: FontWeight.w200,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 36),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _CircleActionBtn(
                label: running ? 'Lap' : 'Reset',
                bg: const Color(0xFF2C2C2E),
                fg: Colors.white,
                onTap: () {
                  if (running) {
                    setState(() => _laps.insert(0, _stopwatch.elapsed));
                  } else {
                    _stopwatch.reset();
                    setState(() => _laps.clear());
                  }
                },
              ),
              _CircleActionBtn(
                label: running ? 'Stop' : 'Start',
                bg: running
                    ? IosColors.systemRed.withValues(alpha: 0.28)
                    : IosColors.systemGreen.withValues(alpha: 0.28),
                fg: running ? IosColors.systemRed : IosColors.systemGreen,
                onTap: _toggleStopwatch,
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Divider(height: 1, color: Color(0xFF262629)),
          Expanded(
            child: ListView.separated(
              physics: const BouncingScrollPhysics(),
              itemCount: _laps.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: Color(0xFF262629)),
              itemBuilder: (ctx, idx) {
                final lapNum = _laps.length - idx;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Lap $lapNum',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        _formatStopwatch(_laps[idx]),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontFeatures: [FontFeature.tabularFigures()],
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
    );
  }

  Widget _buildTimerTab() {
    final h = _timerRemaining.inHours.toString().padLeft(2, '0');
    final m =
        _timerRemaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s =
        _timerRemaining.inSeconds.remainder(60).toString().padLeft(2, '0');

    return Padding(
      key: const ValueKey('timer_tab'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(
                  CupertinoIcons.chevron_back,
                  color: IosColors.systemOrange,
                  size: 22,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Timers',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (_timerRunning)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 56),
              child: Text(
                '$h:$m:$s',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 64,
                  fontWeight: FontWeight.w200,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            )
          else
            SizedBox(
              height: 200,
              child: CupertinoTheme(
                data: const CupertinoThemeData(brightness: Brightness.dark),
                child: CupertinoTimerPicker(
                  mode: CupertinoTimerPickerMode.hms,
                  initialTimerDuration: _timerSelected,
                  onTimerDurationChanged: (d) {
                    setState(() {
                      _timerSelected = d;
                      _timerRemaining = d;
                    });
                  },
                ),
              ),
            ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _CircleActionBtn(
                label: 'Cancel',
                bg: const Color(0xFF2C2C2E),
                fg: Colors.white,
                onTap: () {
                  _countdownTicker?.cancel();
                  setState(() {
                    _timerRunning = false;
                    _timerRemaining = _timerSelected;
                  });
                },
              ),
              _CircleActionBtn(
                label: _timerRunning ? 'Pause' : 'Start',
                bg: _timerRunning
                    ? IosColors.systemOrange.withValues(alpha: 0.28)
                    : IosColors.systemGreen.withValues(alpha: 0.28),
                fg: _timerRunning
                    ? IosColors.systemOrange
                    : IosColors.systemGreen,
                onTap: _toggleTimer,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CircleActionBtn extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  const _CircleActionBtn({
    required this.label,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: fg,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _ClockNavBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ClockNavBtn({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? IosColors.systemOrange : const Color(0xFF8E8E93);
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
