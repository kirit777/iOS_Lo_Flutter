import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../core/services/native_launcher_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_theme.dart';
import '../../providers/apps_provider.dart';
import '../../providers/launcher_provider.dart';
import '../../providers/voice_provider.dart';

class SiriVoiceSettingsScreen extends StatefulWidget {
  const SiriVoiceSettingsScreen({super.key});

  @override
  State<SiriVoiceSettingsScreen> createState() =>
      _SiriVoiceSettingsScreenState();
}

class _SiriVoiceSettingsScreenState extends State<SiriVoiceSettingsScreen>
    with WidgetsBindingObserver {
  late final TextEditingController _nameCtrl;
  bool _micGranted = false;
  bool _accessibilityEnabled = false;

  static const _presets = ['Siri', 'Jarvis', 'Friday', 'Nova', 'Max'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _nameCtrl = TextEditingController(
      text: context.read<LauncherProvider>().assistantName,
    );
    _refreshPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPermissions();
    }
  }

  Future<void> _refreshPermissions() async {
    final mic = await Permission.microphone.isGranted;
    final acc = await NativeLauncherService.isAccessibilityEnabled();
    if (!mounted) return;
    setState(() {
      _micGranted = mic;
      _accessibilityEnabled = acc;
    });
    await context.read<AppsProvider>().refreshSystemStatus();
  }

  Future<void> _applyName(String raw) async {
    final settings = context.read<LauncherProvider>();
    final clean = raw.trim().isEmpty ? 'Siri' : raw.trim();
    _nameCtrl.text = clean;
    await settings.setAssistantName(clean);
    if (!mounted) return;
    IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Wake name updated to "$clean"'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _toggleWakeWord(bool enable) async {
    final settings = context.read<LauncherProvider>();
    if (enable) {
      final status = await Permission.microphone.request();
      await _refreshPermissions();
      if (!status.isGranted) return;
    }
    await settings.setVoiceWakeEnabled(enable);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<LauncherProvider>();
    final apps = context.watch<AppsProvider>();
    final isDark = settings.isDarkMode;
    final bg = isDark ? Colors.black : const Color(0xFFF2F2F7);
    final card = isDark ? const Color(0xFF1C1C1E) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1C1C1E);
    final divColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : const Color(0xFFE5E5EA);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.chevron_back,
                        color: IosColors.systemBlue,
                        size: 22,
                      ),
                      Text(
                        'Settings',
                        style: TextStyle(
                          color: IosColors.systemBlue,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () {
                    Navigator.pop(context);
                    context
                        .read<VoiceProvider>()
                        .activateManually(context: context);
                  },
                  child: const Text(
                    'Try Now',
                    style: TextStyle(
                      color: IosColors.systemBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${settings.assistantName} & Voice',
              style: TextStyle(
                color: textPrimary,
                fontSize: 30,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.7,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Call "${settings.assistantName}" anytime on Home Screen to inspect notifications and control your entire Android device.',
              style: TextStyle(
                color: textPrimary.withValues(alpha: 0.58),
                fontSize: 13.5,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 20),

            // Assistant Name Customization Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ASSISTANT WAKE NAME',
                    style: TextStyle(
                      color: textPrimary.withValues(alpha: 0.55),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: CupertinoTextField(
                          controller: _nameCtrl,
                          placeholder: 'Siri, Jarvis, Friday...',
                          style: TextStyle(color: textPrimary, fontSize: 16),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF2C2C2E)
                                : const Color(0xFFF2F2F7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          onSubmitted: _applyName,
                        ),
                      ),
                      const SizedBox(width: 10),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        color: IosColors.systemBlue,
                        borderRadius: BorderRadius.circular(12),
                        onPressed: () => _applyName(_nameCtrl.text),
                        child: const Text(
                          'Save',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _presets.map((preset) {
                      final selected = settings.assistantName.toLowerCase() ==
                          preset.toLowerCase();
                      return GestureDetector(
                        onTap: () => _applyName(preset),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? IosColors.systemBlue
                                : (isDark
                                    ? const Color(0xFF2C2C2E)
                                    : const Color(0xFFE5E5EA)),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            preset,
                            style: TextStyle(
                              color: selected ? Colors.white : textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Wake Word & Voice Tuning Card
            Container(
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Listen for "${settings.assistantName}"',
                                style: TextStyle(
                                  color: textPrimary,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Hands-free wake listening while on Home Screen',
                                style: TextStyle(
                                  color: textPrimary.withValues(alpha: 0.54),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        CupertinoSwitch(
                          value: settings.voiceWakeEnabled && _micGranted,
                          activeTrackColor: IosColors.systemGreen,
                          onChanged: _toggleWakeWord,
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, indent: 16, color: divColor),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Voice Speed',
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              '${settings.voiceRate.toStringAsFixed(2)}x',
                              style: TextStyle(
                                color: textPrimary.withValues(alpha: 0.6),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(
                          width: double.infinity,
                          child: CupertinoSlider(
                            value: settings.voiceRate,
                            min: 0.7,
                            max: 1.5,
                            onChanged: (v) => settings.setVoiceRate(v),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Voice Pitch',
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              '${settings.voicePitch.toStringAsFixed(2)}x',
                              style: TextStyle(
                                color: textPrimary.withValues(alpha: 0.6),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(
                          width: double.infinity,
                          child: CupertinoSlider(
                            value: settings.voicePitch,
                            min: 0.7,
                            max: 1.4,
                            onChanged: (v) => settings.setVoicePitch(v),
                          ),
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          width: double.infinity,
                          child: CupertinoButton(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            color: IosColors.systemBlue.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                            onPressed: () {
                              NativeLauncherService.speakText(
                                'Hello! I am ${settings.assistantName}, ready to control your device.',
                              );
                            },
                            child: const Text(
                              'Test Voice',
                              style: TextStyle(
                                color: IosColors.systemBlue,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Jarvis System Permissions Card
            Container(
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  _VoicePermRow(
                    icon: CupertinoIcons.mic_fill,
                    iconBg: IosColors.systemBlue,
                    title: 'Microphone Access',
                    subtitle: 'Required for voice commands & wake listening',
                    textColor: textPrimary,
                    granted: _micGranted,
                    onTap: () async {
                      await Permission.microphone.request();
                      await _refreshPermissions();
                    },
                  ),
                  Divider(height: 1, indent: 60, color: divColor),
                  _VoicePermRow(
                    icon: CupertinoIcons.bell_fill,
                    iconBg: IosColors.systemRed,
                    title: 'Notification Reader',
                    subtitle: 'Ask which apps have alerts & read message details',
                    textColor: textPrimary,
                    granted: apps.notifListenerEnabled,
                    onTap: () =>
                        NativeLauncherService.openNotificationListenerSettings(),
                  ),
                  Divider(height: 1, indent: 60, color: divColor),
                  _VoicePermRow(
                    icon: CupertinoIcons.sparkles,
                    iconBg: IosColors.systemPurple,
                    title: 'System Voice Control (Accessibility)',
                    subtitle: 'Lock screen, take screenshots & navigate by voice',
                    textColor: textPrimary,
                    granted: _accessibilityEnabled,
                    onTap: () =>
                        NativeLauncherService.openAccessibilitySettings(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Example Jarvis Commands Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WHAT YOU CAN SAY TO ${settings.assistantName.toUpperCase()}',
                    style: TextStyle(
                      color: textPrimary.withValues(alpha: 0.55),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _CmdSample(
                    textColor: textPrimary,
                    prompt: '"Which apps have notifications?" → "WhatsApp"',
                    detail: 'Lists apps with alerts, then reads details & lets you open or clear them.',
                  ),
                  _CmdSample(
                    textColor: textPrimary,
                    prompt: '"Call Mom" / "Message Rahul saying I am on my way"',
                    detail: 'Places direct calls or sends SMS to contacts.',
                  ),
                  _CmdSample(
                    textColor: textPrimary,
                    prompt: '"Flashlight on" / "Brightness 80%" / "Volume silent"',
                    detail: 'Controls torch, brightness, volume, rotation, Wi-Fi & Bluetooth.',
                  ),
                  _CmdSample(
                    textColor: textPrimary,
                    prompt: '"Take a screenshot" / "Lock phone" / "Open Instagram"',
                    detail: 'Executes system actions and opens any installed app.',
                  ),
                  _CmdSample(
                    textColor: textPrimary,
                    prompt: '"Set timer 5 minutes" / "Remind me to buy milk"',
                    detail: 'Sets alarms, timers, reminders, notes & plays music.',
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

class _VoicePermRow extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final String title;
  final String subtitle;
  final Color textColor;
  final bool granted;
  final VoidCallback onTap;

  const _VoicePermRow({
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.textColor,
    required this.granted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: textColor.withValues(alpha: 0.55),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: granted
                    ? IosColors.systemGreen.withValues(alpha: 0.16)
                    : IosColors.systemBlue,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                granted ? 'Active' : 'Enable',
                style: TextStyle(
                  color: granted ? IosColors.systemGreen : Colors.white,
                  fontSize: 12,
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

class _CmdSample extends StatelessWidget {
  final Color textColor;
  final String prompt;
  final String detail;

  const _CmdSample({
    required this.textColor,
    required this.prompt,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            prompt,
            style: const TextStyle(
              color: IosColors.systemBlue,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            detail,
            style: TextStyle(
              color: textColor.withValues(alpha: 0.62),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
