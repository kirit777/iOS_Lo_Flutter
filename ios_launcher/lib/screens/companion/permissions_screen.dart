import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../core/services/native_launcher_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_theme.dart';
import '../../providers/apps_provider.dart';
import '../../providers/launcher_provider.dart';
import '../home/ios_home_screen.dart';

class PermissionsScreen extends StatefulWidget {
  final bool isOnboarding;

  const PermissionsScreen({super.key, this.isOnboarding = false});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen>
    with WidgetsBindingObserver {
  bool _defaultHome = false;
  bool _micAccess = false;
  bool _notifAccess = false;
  bool _systemControls = false;
  bool _accessibility = false;
  bool _photosMedia = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshAll();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAll();
    }
  }

  int get _grantedCount {
    var count = 0;
    if (_defaultHome) count++;
    if (_micAccess) count++;
    if (_notifAccess) count++;
    if (_systemControls) count++;
    if (_accessibility) count++;
    if (_photosMedia) count++;
    return count;
  }

  Future<void> _refreshAll() async {
    final isHome = await NativeLauncherService.isDefaultLauncher();
    final hasMic = await Permission.microphone.isGranted;
    final hasNotif =
        await NativeLauncherService.isNotificationListenerEnabled();
    final canWrite = await NativeLauncherService.canWriteSettings();
    final hasAcc = await NativeLauncherService.isAccessibilityEnabled();
    final photos = await Permission.photos.isGranted ||
        await Permission.storage.isGranted;

    if (!mounted) return;
    setState(() {
      _defaultHome = isHome;
      _micAccess = hasMic;
      _notifAccess = hasNotif;
      _systemControls = canWrite;
      _accessibility = hasAcc;
      _photosMedia = photos;
    });

    await context.read<AppsProvider>().refreshSystemStatus();
  }

  Future<void> _requestDefaultHome() async {
    await IosFeedbackService.tap();
    await NativeLauncherService.requestDefaultLauncher();
  }

  Future<void> _requestMicrophone() async {
    await IosFeedbackService.tap();
    await Permission.microphone.request();
    await _refreshAll();
  }

  Future<void> _requestNotifAccess() async {
    await IosFeedbackService.tap();
    await Permission.notification.request();
    await NativeLauncherService.openNotificationListenerSettings();
  }

  Future<void> _requestSystemControls() async {
    await IosFeedbackService.tap();
    await Permission.camera.request();
    await NativeLauncherService.openWriteSettings();
  }

  Future<void> _requestAccessibility() async {
    await IosFeedbackService.tap();
    await NativeLauncherService.openAccessibilitySettings();
  }

  Future<void> _requestPhotosMedia() async {
    await IosFeedbackService.tap();
    final status = await Permission.photos.request();
    if (!status.isGranted) {
      await Permission.storage.request();
    }
    await _refreshAll();
  }

  Future<void> _continue() async {
    await IosFeedbackService.tap();
    if (!mounted) return;
    final provider = context.read<LauncherProvider>();
    await provider.completeIntro();
    if (!mounted) return;
    if (widget.isOnboarding) {
      Navigator.of(context).pushAndRemoveUntil(
        CupertinoPageRoute<void>(
          builder: (_) => const IosHomeScreen(),
        ),
        (route) => false,
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final assistantName = context.watch<LauncherProvider>().assistantName;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.chevron_back,
                          color: IosColors.systemBlue,
                          size: 20,
                        ),
                        Text(
                          'Back',
                          style: TextStyle(
                            color: IosColors.systemBlue,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '$_grantedCount of 6 Granted',
                    style: const TextStyle(
                      color: IosColors.systemBlue,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'Launcher Setup',
                style: TextStyle(
                  color: Color(0xFF1C1C1E),
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Grant these permissions so your iOS Home Screen, widgets, and $assistantName voice control work smoothly.',
                style: const TextStyle(
                  color: Color(0xFF6E6E73),
                  fontSize: 14,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _PermCardRow(
                          icon: CupertinoIcons.house_fill,
                          iconBg: IosColors.systemBlue,
                          title: 'Default Home App',
                          subtitle:
                              'Make iOS Switch your real Android Home launcher',
                          granted: _defaultHome,
                          onTap: _requestDefaultHome,
                        ),
                        const _LightDivider(),
                        _PermCardRow(
                          icon: CupertinoIcons.mic_fill,
                          iconBg: IosColors.systemPurple,
                          title: '$assistantName Microphone',
                          subtitle:
                              'Wake word & hands-free Jarvis voice commands',
                          granted: _micAccess,
                          onTap: _requestMicrophone,
                        ),
                        const _LightDivider(),
                        _PermCardRow(
                          icon: CupertinoIcons.bell_fill,
                          iconBg: IosColors.systemRed,
                          title: 'Notification Access',
                          subtitle:
                              'Voice notification reader, live music sync & badges',
                          granted: _notifAccess,
                          onTap: _requestNotifAccess,
                        ),
                        const _LightDivider(),
                        _PermCardRow(
                          icon: CupertinoIcons.slider_horizontal_3,
                          iconBg: IosColors.systemOrange,
                          title: 'System Controls',
                          subtitle:
                              'Hardware brightness, flashlight & rotation control',
                          granted: _systemControls,
                          onTap: _requestSystemControls,
                        ),
                        const _LightDivider(),
                        _PermCardRow(
                          icon: CupertinoIcons.sparkles,
                          iconBg: IosColors.systemIndigo,
                          title: 'Voice System Actions',
                          subtitle:
                              'Lock screen, take screenshots & navigate by voice',
                          granted: _accessibility,
                          onTap: _requestAccessibility,
                        ),
                        const _LightDivider(),
                        _PermCardRow(
                          icon: CupertinoIcons.photo_fill,
                          iconBg: const Color(0xFF0A84FF),
                          title: 'Photos & Media',
                          subtitle:
                              'Photos Home widget, Photos app & custom wallpapers',
                          granted: _photosMedia,
                          onTap: _requestPhotosMedia,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: CupertinoButton(
                  color: IosColors.systemBlue,
                  borderRadius: BorderRadius.circular(16),
                  onPressed: _continue,
                  child: Text(
                    widget.isOnboarding ? 'Enter iPhone Home' : 'Done',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Center(
                child: Text(
                  'All data stays private and local on your device.',
                  style: TextStyle(color: Color(0xFF8E8E93), fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermCardRow extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onTap;

  const _PermCardRow({
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: ShapeDecoration(
              color: iconBg,
              shape: ContinuousRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: Icon(icon, color: Colors.white, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF1C1C1E),
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF8E8E93),
                    fontSize: 12,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: granted
                    ? IosColors.systemGreen.withValues(alpha: 0.16)
                    : IosColors.systemBlue,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                granted ? 'Granted' : 'Allow',
                style: TextStyle(
                  color: granted ? const Color(0xFF1E9E3E) : Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LightDivider extends StatelessWidget {
  const _LightDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(left: 64),
      child: Divider(height: 1, thickness: 0.7, color: Color(0xFFE5E5EA)),
    );
  }
}
