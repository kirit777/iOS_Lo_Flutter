import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_theme.dart';
import '../../providers/launcher_provider.dart';
import '../home/ios_home_screen.dart';

class AppIconsGridScreen extends StatelessWidget {
  const AppIconsGridScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<LauncherProvider>();
    final largeIcons = !settings.showLabels;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.chevron_back,
                          color: IosColors.systemBlue,
                          size: 20,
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
                  const Expanded(
                    child: Text(
                      'App Icons & Grid',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF1C1C1E),
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      IosFeedbackService.tap(
                        haptics: settings.hapticsEnabled,
                        sounds: settings.soundsEnabled,
                      );
                      Navigator.of(context).push(
                        CupertinoPageRoute<void>(
                          builder: (_) => const IosHomeScreen(),
                        ),
                      );
                    },
                    child: const Text(
                      'Preview',
                      style: TextStyle(
                        color: IosColors.systemBlue,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Live Dock Icon Preview
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 22,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF1C2C36),
                            Color(0xFF334954),
                            Color(0xFF1B242B),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _LivePreviewIcon(
                            label: 'Safari',
                            icon: CupertinoIcons.compass_fill,
                            color: const Color(0xFF007AFF),
                            appearance: settings.iconAppearance,
                            showLabel: settings.showLabels,
                            large: largeIcons,
                          ),
                          _LivePreviewIcon(
                            label: 'Messages',
                            icon: CupertinoIcons.chat_bubble_fill,
                            color: const Color(0xFF34C759),
                            appearance: settings.iconAppearance,
                            showLabel: settings.showLabels,
                            large: largeIcons,
                          ),
                          _LivePreviewIcon(
                            label: 'Music',
                            icon: CupertinoIcons.music_note_2,
                            color: const Color(0xFFFF3B30),
                            appearance: settings.iconAppearance,
                            showLabel: settings.showLabels,
                            large: largeIcons,
                          ),
                          _LivePreviewIcon(
                            label: 'Photos',
                            icon: CupertinoIcons.photo_fill,
                            color: const Color(0xFFFF9500),
                            appearance: settings.iconAppearance,
                            showLabel: settings.showLabels,
                            large: largeIcons,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Icon Appearance',
                      style: TextStyle(
                        color: Color(0xFF1C1C1E),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: CupertinoSlidingSegmentedControl<String>(
                        groupValue: settings.iconAppearance,
                        backgroundColor: const Color(0xFFE5E5EA),
                        thumbColor: Colors.white,
                        children: const {
                          'light': Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Text(
                              'Light',
                              style: TextStyle(
                                color: Color(0xFF1C1C1E),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          'dark': Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Text(
                              'Dark',
                              style: TextStyle(
                                color: Color(0xFF1C1C1E),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          'tinted': Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Text(
                              'Tinted',
                              style: TextStyle(
                                color: Color(0xFF1C1C1E),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        },
                        onValueChanged: (val) {
                          if (val != null) {
                            IosFeedbackService.tap(
                              haptics: settings.hapticsEnabled,
                              sounds: settings.soundsEnabled,
                            );
                            settings.setIconAppearance(val);
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Home Screen Grid',
                      style: TextStyle(
                        color: Color(0xFF1C1C1E),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _GridPresetCard(
                            title: '4 × 6',
                            subtitle: 'iPhone 16 Default',
                            selected: settings.gridRows == 6,
                            onTap: () {
                              IosFeedbackService.tap(
                                haptics: settings.hapticsEnabled,
                                sounds: settings.soundsEnabled,
                              );
                              settings.setGridLayout(columns: 4, rows: 6);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _GridPresetCard(
                            title: '4 × 7',
                            subtitle: 'High-Density Android',
                            selected: settings.gridRows == 7,
                            onTap: () {
                              IosFeedbackService.tap(
                                haptics: settings.hapticsEnabled,
                                sounds: settings.soundsEnabled,
                              );
                              settings.setGridLayout(columns: 4, rows: 7);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        children: [
                          _ToggleRow(
                            title: 'Large Icons (Hide Labels)',
                            subtitle: 'Matches iOS 18 clean Home Screen mode',
                            value: largeIcons,
                            onChanged: (val) {
                              IosFeedbackService.tap(
                                haptics: settings.hapticsEnabled,
                                sounds: settings.soundsEnabled,
                              );
                              settings.setShowLabels(!val);
                              settings.setIconSize(val ? 66.0 : 60.0);
                            },
                          ),
                          const Divider(
                            height: 1,
                            indent: 16,
                            color: Color(0xFFE5E5EA),
                          ),
                          _ToggleRow(
                            title: 'Auto-Convert Android Adaptive Icons',
                            subtitle:
                                'Apply continuous iOS squircles & iOS core icons',
                            value: settings.iosIconPackEnabled,
                            onChanged: (val) {
                              IosFeedbackService.tap(
                                haptics: settings.hapticsEnabled,
                                sounds: settings.soundsEnabled,
                              );
                              settings.setIosIconPackEnabled(val);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: CupertinoButton(
                        color: IosColors.systemBlue,
                        borderRadius: BorderRadius.circular(16),
                        onPressed: () {
                          IosFeedbackService.heavy(
                            haptics: settings.hapticsEnabled,
                            sounds: settings.soundsEnabled,
                          );
                          Navigator.pop(context);
                        },
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              CupertinoIcons.check_mark,
                              color: Colors.white,
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Save Icon Layout',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LivePreviewIcon extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final String appearance;
  final bool showLabel;
  final bool large;

  const _LivePreviewIcon({
    required this.label,
    required this.icon,
    required this.color,
    required this.appearance,
    required this.showLabel,
    required this.large,
  });

  @override
  Widget build(BuildContext context) {
    final size = large ? 58.0 : 52.0;
    final bgColor = switch (appearance) {
      'dark' => const Color(0xFF1C1C1E),
      'tinted' => const Color(0xFF1B2B3A),
      _ => color,
    };
    final glyphColor = switch (appearance) {
      'dark' => color,
      'tinted' => const Color(0xFF70C9FF),
      _ => Colors.white,
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: size,
          height: size,
          decoration: ShapeDecoration(
            color: bgColor,
            shape: ContinuousRectangleBorder(
              borderRadius: BorderRadius.circular(size * 0.56),
            ),
            shadows: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, color: glyphColor, size: size * 0.5),
        ),
        if (showLabel) ...[
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

class _GridPresetCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _GridPresetCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? IosColors.systemBlue.withValues(alpha: 0.10)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? IosColors.systemBlue : const Color(0xFFE5E5EA),
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: selected
                        ? IosColors.systemBlue
                        : const Color(0xFF1C1C1E),
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (selected)
                  const Icon(
                    CupertinoIcons.checkmark_circle_fill,
                    color: IosColors.systemBlue,
                    size: 18,
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(
                color: Color(0xFF6E6E73),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF1C1C1E),
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF8E8E93),
                    fontSize: 12,
                  ),
                ),
              ],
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
