import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/ios_wallpapers.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_theme.dart';
import '../../providers/launcher_provider.dart';
import '../../widgets/ios/ios_lock_screen.dart';

class WallpapersLockScreen extends StatefulWidget {
  const WallpapersLockScreen({super.key});

  @override
  State<WallpapersLockScreen> createState() => _WallpapersLockScreenState();
}

class _WallpapersLockScreenState extends State<WallpapersLockScreen> {
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickGalleryPhoto(LauncherProvider settings) async {
    await IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery);
      if (file != null) {
        await settings.setCustomWallpaperPath(file.path);
      }
    } catch (_) {}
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

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<LauncherProvider>();
    final preset = IosWallpapers.byIndex(settings.wallpaperIndex);
    final customPath = settings.customWallpaperPath;
    final hasCustom = customPath != null && File(customPath).existsSync();
    final now = DateTime.now();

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
                      'Wallpapers & Lock',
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
                      IosLockScreen.show(context);
                    },
                    child: const Text(
                      'Live',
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
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        width: 176,
                        height: 310,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(34),
                          border: Border.all(
                            color: const Color(0xFF1C1C1E),
                            width: 4.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.18),
                              blurRadius: 24,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(29),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (hasCustom)
                                Image.file(
                                  File(customPath),
                                  fit: BoxFit.cover,
                                )
                              else
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        preset.baseColors.first,
                                        preset.orbTop,
                                        preset.orbMid,
                                        preset.baseColors.last,
                                      ],
                                    ),
                                  ),
                                ),
                              if (settings.alwaysOnDisplay)
                                ColoredBox(
                                  color: Colors.black.withValues(alpha: 0.14),
                                ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      width: 46,
                                      height: 12,
                                      decoration: BoxDecoration(
                                        color: Colors.black,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    Text(
                                      DateFormat('EEEE, MMM d').format(now),
                                      style: TextStyle(
                                        color:
                                            Colors.white.withValues(alpha: 0.9),
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      DateFormat('HH:mm').format(now),
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 40,
                                        fontWeight: _clockWeight(
                                          settings.clockTypography,
                                        ),
                                        letterSpacing: -1.4,
                                        height: 1.0,
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            Colors.black.withValues(alpha: 0.36),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Text(
                                        'Depth Effect • iOS 18.2',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Container(
                                      width: 54,
                                      height: 3,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(3),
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
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'iOS 18 Wallpaper Pack',
                          style: TextStyle(
                            color: Color(0xFF1C1C1E),
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _pickGalleryPhoto(settings),
                          child: const Text(
                            'Pick Photo',
                            style: TextStyle(
                              color: IosColors.systemBlue,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 112,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: IosWallpapers.presets.length + 1,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (ctx, index) {
                          if (index == 0) {
                            return GestureDetector(
                              onTap: () => _pickGalleryPhoto(settings),
                              child: Column(
                                children: [
                                  Container(
                                    width: 62,
                                    height: 86,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: hasCustom
                                            ? IosColors.systemBlue
                                            : const Color(0xFFD1D1D6),
                                        width: hasCustom ? 2.5 : 1,
                                      ),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: hasCustom
                                          ? Image.file(
                                              File(customPath),
                                              fit: BoxFit.cover,
                                            )
                                          : const Icon(
                                              CupertinoIcons.photo_fill,
                                              color: IosColors.systemBlue,
                                              size: 24,
                                            ),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Gallery',
                                    style: TextStyle(
                                      color: hasCustom
                                          ? IosColors.systemBlue
                                          : const Color(0xFF6E6E73),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          final wpIndex = index - 1;
                          final item = IosWallpapers.presets[wpIndex];
                          final selected =
                              !hasCustom && settings.wallpaperIndex == wpIndex;
                          return GestureDetector(
                            onTap: () {
                              IosFeedbackService.tap(
                                haptics: settings.hapticsEnabled,
                                sounds: settings.soundsEnabled,
                              );
                              settings.setWallpaperIndex(wpIndex);
                            },
                            child: Column(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 62,
                                  height: 86,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        item.baseColors.first,
                                        item.orbTop,
                                        item.orbMid,
                                      ],
                                    ),
                                    border: Border.all(
                                      color: selected
                                          ? IosColors.systemBlue
                                          : Colors.transparent,
                                      width: 2.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  item.name.split(' ').first,
                                  style: TextStyle(
                                    color: selected
                                        ? IosColors.systemBlue
                                        : const Color(0xFF6E6E73),
                                    fontSize: 11,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Clock Typography',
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
                          child: _TypographyCard(
                            label: 'Rounded',
                            weight: FontWeight.w600,
                            selected: settings.clockTypography == 'rounded',
                            onTap: () {
                              IosFeedbackService.tap(
                                haptics: settings.hapticsEnabled,
                                sounds: settings.soundsEnabled,
                              );
                              settings.setClockTypography('rounded');
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _TypographyCard(
                            label: 'Thin',
                            weight: FontWeight.w200,
                            selected: settings.clockTypography == 'thin',
                            onTap: () {
                              IosFeedbackService.tap(
                                haptics: settings.hapticsEnabled,
                                sounds: settings.soundsEnabled,
                              );
                              settings.setClockTypography('thin');
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _TypographyCard(
                            label: 'Heavy',
                            weight: FontWeight.w800,
                            selected: settings.clockTypography == 'heavy',
                            onTap: () {
                              IosFeedbackService.tap(
                                haptics: settings.hapticsEnabled,
                                sounds: settings.soundsEnabled,
                              );
                              settings.setClockTypography('heavy');
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        children: [
                          _WhiteSwitchRow(
                            title: 'Always-On Display',
                            subtitle: 'Dim wallpaper when Lock Screen idles',
                            value: settings.alwaysOnDisplay,
                            onChanged: (v) {
                              IosFeedbackService.tap(
                                haptics: settings.hapticsEnabled,
                                sounds: settings.soundsEnabled,
                              );
                              settings.setAlwaysOnDisplay(v);
                            },
                          ),
                          const Divider(
                            height: 1,
                            indent: 16,
                            color: Color(0xFFE5E5EA),
                          ),
                          _WhiteSwitchRow(
                            title: 'Blur Home Screen Wallpaper',
                            subtitle: 'Soft glass backdrop behind app icons',
                            value: settings.blurHomeWallpaper,
                            onChanged: (v) {
                              IosFeedbackService.tap(
                                haptics: settings.hapticsEnabled,
                                sounds: settings.soundsEnabled,
                              );
                              settings.setBlurHomeWallpaper(v);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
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
                              CupertinoIcons.checkmark_circle_fill,
                              color: Colors.white,
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Apply to Lock & Home',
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

class _TypographyCard extends StatelessWidget {
  final String label;
  final FontWeight weight;
  final bool selected;
  final VoidCallback onTap;

  const _TypographyCard({
    required this.label,
    required this.weight,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14),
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
          children: [
            Text(
              '9:41',
              style: TextStyle(
                color: selected ? IosColors.systemBlue : const Color(0xFF1C1C1E),
                fontSize: 21,
                fontWeight: weight,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: selected ? IosColors.systemBlue : const Color(0xFF6E6E73),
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

class _WhiteSwitchRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _WhiteSwitchRow({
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
