import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/native_launcher_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_theme.dart';
import '../../providers/apps_provider.dart';
import '../../providers/launcher_provider.dart';
import '../../widgets/ios/ios_home_widgets.dart';
import '../companion/app_icons_grid_screen.dart';
import '../companion/permissions_screen.dart';
import '../companion/siri_voice_settings_screen.dart';
import '../companion/wallpapers_lock_screen.dart';

class IosNativeSettingsApp extends StatefulWidget {
  const IosNativeSettingsApp({super.key});

  @override
  State<IosNativeSettingsApp> createState() => _IosNativeSettingsAppState();
}

class _IosNativeSettingsAppState extends State<IosNativeSettingsApp>
    with WidgetsBindingObserver {
  String _search = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() {
      if (mounted) {
        final apps = context.read<AppsProvider>();
        apps.refreshSystemStatus();
        apps.refreshDeviceInfo();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<AppsProvider>().refreshSystemStatus();
    }
  }

  void _tap() {
    final s = context.read<LauncherProvider>();
    IosFeedbackService.tap(haptics: s.hapticsEnabled, sounds: s.soundsEnabled);
  }

  void _showAboutDevice(AppsProvider apps) {
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('About'),
        content: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            'Experience: iPhone 16 Pro (iOS 18.2)\n'
            'Device: ${apps.deviceName}\n'
            'Android: ${apps.androidVersion}\n'
            'Storage: ${apps.availableStorageGb.toStringAsFixed(1)} GB free / ${apps.totalStorageGb.toStringAsFixed(1)} GB',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () {
              Navigator.pop(ctx);
              NativeLauncherService.openSystemSettings('general');
            },
            child: const Text('Android Settings'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _openHiddenAppsSheet() {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => const _HiddenAppsModal(),
    );
  }

  bool _matches(String label) {
    final q = _search.trim().toLowerCase();
    return q.isEmpty || label.toLowerCase().contains(q);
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
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: const Icon(
                            CupertinoIcons.chevron_back,
                            color: IosColors.systemBlue,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Settings',
                          style: TextStyle(
                            color: textPrimary,
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.7,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    CupertinoSearchTextField(
                      placeholder: 'Search',
                      style: TextStyle(color: textPrimary),
                      backgroundColor: isDark
                          ? const Color(0xFF1C1C1E)
                          : const Color(0xFFE5E5EA),
                      onChanged: (v) => setState(() => _search = v),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Device Profile Card
                  GestureDetector(
                    onTap: () {
                      _tap();
                      _showAboutDevice(apps);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: const BoxDecoration(
                              color: IosColors.systemBlue,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              apps.deviceName.isNotEmpty
                                  ? apps.deviceName.substring(0, 1).toUpperCase()
                                  : 'i',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  apps.deviceName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'iPhone 16 Pro • iOS 18.2 Launcher',
                                  style: TextStyle(
                                    color: textPrimary.withValues(alpha: 0.56),
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            CupertinoIcons.chevron_right,
                            color: Color(0xFF8E8E93),
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Connectivity Group
                  _GroupCard(
                    color: card,
                    children: [
                      if (_matches('Airplane Mode'))
                        _SettingsSwitchRow(
                          icon: CupertinoIcons.airplane,
                          iconBg: IosColors.systemOrange,
                          title: 'Airplane Mode',
                          textColor: textPrimary,
                          value: apps.airplaneEnabled,
                          onChanged: (_) {
                            _tap();
                            NativeLauncherService.openSystemSettings('airplane');
                          },
                        ),
                      if (_matches('Wi-Fi')) ...[
                        _RowDivider(color: divColor),
                        _SettingsNavRow(
                          icon: CupertinoIcons.wifi,
                          iconBg: IosColors.systemBlue,
                          title: 'Wi-Fi',
                          textColor: textPrimary,
                          trailingText: apps.wifiEnabled ? 'On' : 'Off',
                          onTap: () {
                            _tap();
                            NativeLauncherService.openInternetPanel();
                          },
                        ),
                      ],
                      if (_matches('Bluetooth')) ...[
                        _RowDivider(color: divColor),
                        _SettingsNavRow(
                          icon: CupertinoIcons.bluetooth,
                          iconBg: IosColors.systemBlue,
                          title: 'Bluetooth',
                          textColor: textPrimary,
                          trailingText: apps.bluetoothEnabled ? 'On' : 'Off',
                          onTap: () {
                            _tap();
                            NativeLauncherService.openSystemSettings(
                              'bluetooth',
                            );
                          },
                        ),
                      ],
                      if (_matches('Cellular')) ...[
                        _RowDivider(color: divColor),
                        _SettingsNavRow(
                          icon: Icons.cell_tower_rounded,
                          iconBg: IosColors.systemGreen,
                          title: 'Cellular',
                          textColor: textPrimary,
                          onTap: () {
                            _tap();
                            NativeLauncherService.openInternetPanel();
                          },
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Home Screen Customization (Widgets, Wallpaper, Icons, Default Launcher)
                  _GroupCard(
                    color: card,
                    children: [
                      if (_matches('Default Home App'))
                        _SettingsNavRow(
                          icon: CupertinoIcons.house_fill,
                          iconBg: apps.isDefaultLauncher
                              ? IosColors.systemGreen
                              : IosColors.systemBlue,
                          title: 'Default Home App',
                          textColor: textPrimary,
                          trailingText:
                              apps.isDefaultLauncher ? 'Active' : 'Set Now',
                          onTap: () {
                            _tap();
                            NativeLauncherService.requestDefaultLauncher();
                          },
                        ),
                      if (_matches('Siri') || _matches('Voice') || _matches('Jarvis')) ...[
                        _RowDivider(color: divColor),
                        _SettingsNavRow(
                          icon: CupertinoIcons.mic_fill,
                          iconBg: const Color(0xFFAF52DE),
                          title: '${settings.assistantName} & Voice Assistant',
                          textColor: textPrimary,
                          trailingText: settings.voiceWakeEnabled ? 'On' : 'Tap',
                          onTap: () {
                            _tap();
                            Navigator.of(context).push(
                              CupertinoPageRoute<void>(
                                builder: (_) => const SiriVoiceSettingsScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                      if (_matches('Home Screen Widgets')) ...[
                        _RowDivider(color: divColor),
                        _SettingsNavRow(
                          icon: CupertinoIcons.square_grid_2x2_fill,
                          iconBg: IosColors.systemIndigo,
                          title: 'Home Screen Widgets',
                          textColor: textPrimary,
                          trailingText: '${settings.homeWidgets.length} Active',
                          onTap: () {
                            _tap();
                            IosWidgetGallerySheet.show(context);
                          },
                        ),
                      ],
                      if (_matches('Wallpaper')) ...[
                        _RowDivider(color: divColor),
                        _SettingsNavRow(
                          icon: CupertinoIcons.photo_fill,
                          iconBg: const Color(0xFF32ADE6),
                          title: 'Wallpaper & Lock Screen',
                          textColor: textPrimary,
                          onTap: () {
                            _tap();
                            Navigator.of(context).push(
                              CupertinoPageRoute<void>(
                                builder: (_) => const WallpapersLockScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                      if (_matches('App Icons & Grid')) ...[
                        _RowDivider(color: divColor),
                        _SettingsNavRow(
                          icon: CupertinoIcons.app_badge_fill,
                          iconBg: IosColors.systemBlue,
                          title: 'App Icons & Grid',
                          textColor: textPrimary,
                          trailingText:
                              '${settings.gridColumns}×${settings.gridRows}',
                          onTap: () {
                            _tap();
                            Navigator.of(context).push(
                              CupertinoPageRoute<void>(
                                builder: (_) => const AppIconsGridScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                      if (_matches('Hidden Apps')) ...[
                        _RowDivider(color: divColor),
                        _SettingsNavRow(
                          icon: CupertinoIcons.eye_slash_fill,
                          iconBg: const Color(0xFF636366),
                          title: 'Hidden Apps',
                          textColor: textPrimary,
                          trailingText: '${settings.hiddenPackages.length}',
                          onTap: () {
                            _tap();
                            _openHiddenAppsSheet();
                          },
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Appearance, Notifications & Sound Toggles
                  _GroupCard(
                    color: card,
                    children: [
                      if (_matches('Dark Mode'))
                        _SettingsSwitchRow(
                          icon: CupertinoIcons.moon_stars_fill,
                          iconBg: IosColors.systemPurple,
                          title: 'Dark Mode',
                          textColor: textPrimary,
                          value: settings.isDarkMode,
                          onChanged: (v) {
                            _tap();
                            settings.setDarkMode(v);
                          },
                        ),
                      if (_matches('Dynamic Island')) ...[
                        _RowDivider(color: divColor),
                        _SettingsSwitchRow(
                          icon: CupertinoIcons.capsule_fill,
                          iconBg: Colors.black87,
                          title: 'Dynamic Island',
                          textColor: textPrimary,
                          value: settings.dynamicIslandEnabled,
                          onChanged: (v) {
                            _tap();
                            settings.setDynamicIslandEnabled(v);
                          },
                        ),
                      ],
                      if (_matches('Unread Badges')) ...[
                        _RowDivider(color: divColor),
                        _SettingsSwitchRow(
                          icon: CupertinoIcons.bell_fill,
                          iconBg: IosColors.systemRed,
                          title: 'Unread Badges',
                          textColor: textPrimary,
                          value: settings.showBadges,
                          onChanged: (v) {
                            _tap();
                            settings.setShowBadges(v);
                          },
                        ),
                      ],
                      if (_matches('Sounds & Haptics')) ...[
                        _RowDivider(color: divColor),
                        _SettingsSwitchRow(
                          icon: CupertinoIcons.speaker_2_fill,
                          iconBg: const Color(0xFFFF2D55),
                          title: 'UI Sounds & Haptics',
                          textColor: textPrimary,
                          value: settings.soundsEnabled,
                          onChanged: (v) {
                            settings.setSoundsEnabled(v);
                            settings.setHapticsEnabled(v);
                          },
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 18),

                  // System Permissions & Android Settings
                  _GroupCard(
                    color: card,
                    children: [
                      _SettingsNavRow(
                        icon: CupertinoIcons.lock_shield_fill,
                        iconBg: IosColors.systemOrange,
                        title: 'Launcher Permissions',
                        textColor: textPrimary,
                        onTap: () {
                          _tap();
                          Navigator.of(context).push(
                            CupertinoPageRoute<void>(
                              builder: (_) =>
                                  const PermissionsScreen(isOnboarding: false),
                            ),
                          );
                        },
                      ),
                      _RowDivider(color: divColor),
                      _SettingsNavRow(
                        icon: CupertinoIcons.battery_75_percent,
                        iconBg: IosColors.systemGreen,
                        title: 'Battery',
                        textColor: textPrimary,
                        trailingText: '${apps.batteryLevel}%',
                        onTap: () {
                          _tap();
                          NativeLauncherService.openSystemSettings('general');
                        },
                      ),
                      _RowDivider(color: divColor),
                      _SettingsNavRow(
                        icon: Icons.android_rounded,
                        iconBg: const Color(0xFF34C759),
                        title: 'Android System Settings',
                        textColor: textPrimary,
                        onTap: () {
                          _tap();
                          NativeLauncherService.openSystemSettings('general');
                        },
                      ),
                    ],
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HiddenAppsModal extends StatelessWidget {
  const _HiddenAppsModal();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<LauncherProvider>();
    final apps = context.watch<AppsProvider>().apps;
    final hidden = apps
        .where((a) => settings.hiddenPackages.contains(a.packageName))
        .toList();
    final isDark = settings.isDarkMode;

    return Container(
      height: 420,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
              child: Row(
                children: [
                  Text(
                    'Hidden Apps',
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  CupertinoButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: hidden.isEmpty
                  ? Center(
                      child: Text(
                        'No hidden apps.',
                        style: TextStyle(
                          color: isDark ? Colors.white54 : Colors.black54,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: hidden.length,
                      itemBuilder: (ctx, idx) {
                        final app = hidden[idx];
                        return ListTile(
                          title: Text(
                            app.name,
                            style: TextStyle(
                              color: isDark ? Colors.white : Colors.black,
                            ),
                          ),
                          trailing: CupertinoButton(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            color: IosColors.systemBlue.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                            onPressed: () =>
                                settings.toggleHiddenPackage(app.packageName),
                            child: const Text('Unhide'),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  final Color color;
  final List<Widget> children;

  const _GroupCard({required this.color, required this.children});

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsNavRow extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final String title;
  final Color textColor;
  final String? trailingText;
  final VoidCallback onTap;

  const _SettingsNavRow({
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.textColor,
    this.trailingText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: Colors.white, size: 17),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: textColor,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (trailingText != null) ...[
              Text(
                trailingText!,
                style: const TextStyle(
                  color: Color(0xFF8E8E93),
                  fontSize: 14.5,
                ),
              ),
              const SizedBox(width: 6),
            ],
            const Icon(
              CupertinoIcons.chevron_right,
              color: Color(0xFF8E8E93),
              size: 15,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsSwitchRow extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final String title;
  final Color textColor;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingsSwitchRow({
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.textColor,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white, size: 17),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: textColor,
                fontSize: 15.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          CupertinoSwitch(
            value: value,
            activeTrackColor: IosColors.systemGreen,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  final Color color;

  const _RowDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 58),
      child: Divider(height: 1, thickness: 0.6, color: color),
    );
  }
}
