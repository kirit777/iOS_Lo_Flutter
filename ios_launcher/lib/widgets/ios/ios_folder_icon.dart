import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_theme.dart';
import '../../models/installed_app.dart';
import '../../providers/apps_provider.dart';
import '../../providers/launcher_provider.dart';
import 'ios_app_icon.dart';
import 'ios_icon_pack.dart';

class IosFolderIcon extends StatelessWidget {
  final String name;
  final List<InstalledApp> apps;
  final bool isEditing;

  const IosFolderIcon({
    super.key,
    required this.name,
    required this.apps,
    this.isEditing = false,
  });

  void _openFolder(BuildContext context) {
    final settings = context.read<LauncherProvider>();
    IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: name,
      barrierColor: Colors.black.withValues(alpha: 0.52),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, a1, a2) => _FolderExpandedModal(folderName: name),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<LauncherProvider>();
    final appsProvider = context.watch<AppsProvider>();
    final size = settings.iconSize;
    final squircleShape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(settings.iconRadius * 2.25),
    );

    int totalBadges = 0;
    for (final app in apps) {
      totalBadges += appsProvider.badgeCountFor(app.packageName);
    }

    final preview = apps.take(4).toList();

    return GestureDetector(
      onTap: () => _openFolder(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              ClipPath(
                clipper: ShapeBorderClipper(shape: squircleShape),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    width: size,
                    height: size,
                    padding: const EdgeInsets.all(6),
                    decoration: ShapeDecoration(
                      color: Colors.white.withValues(alpha: 0.26),
                      shape: squircleShape,
                    ),
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 4,
                        crossAxisSpacing: 4,
                      ),
                      itemCount: preview.length,
                      itemBuilder: (ctx, idx) {
                        final app = preview[idx];
                        final override = settings.iosIconPackEnabled
                            ? IosIconPack.buildOverride(app, size * 0.35)
                            : null;
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: override ??
                              (app.iconBytes != null
                                  ? Image.memory(
                                      app.iconBytes!,
                                      fit: BoxFit.cover,
                                      gaplessPlayback: true,
                                    )
                                  : Container(color: IosColors.systemBlue)),
                        );
                      },
                    ),
                  ),
                ),
              ),
              if (settings.showBadges && totalBadges > 0 && !isEditing)
                Positioned(
                  top: -5,
                  right: -5,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(
                      color: IosColors.systemRed,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      totalBadges > 99 ? '99+' : '$totalBadges',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              if (isEditing)
                Positioned(
                  top: -6,
                  left: -6,
                  child: GestureDetector(
                    onTap: () => settings.removeCustomFolder(name),
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        CupertinoIcons.minus,
                        size: 14,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (settings.showLabels) ...[
            const SizedBox(height: 5),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                shadows: [Shadow(color: Colors.black87, blurRadius: 5)],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FolderExpandedModal extends StatelessWidget {
  final String folderName;

  const _FolderExpandedModal({required this.folderName});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<LauncherProvider>();
    final allApps = context.watch<AppsProvider>().apps;
    final pkgList = settings.customFolders[folderName] ?? [];
    final folderApps =
        allApps.where((a) => pkgList.contains(a.packageName)).toList();

    return Material(
      color: Colors.transparent,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.pop(context),
          child: SafeArea(
            child: Center(
              child: GestureDetector(
                onTap: () {},
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        folderName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 20),
                      IosGlassContainer(
                        borderRadius: 36,
                        blur: settings.glassBlur,
                        padding: const EdgeInsets.all(20),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 380),
                          child: GridView.builder(
                            shrinkWrap: true,
                            physics: const BouncingScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              mainAxisSpacing: 16,
                              crossAxisSpacing: 12,
                              childAspectRatio: 0.82,
                            ),
                            itemCount: folderApps.length,
                            itemBuilder: (ctx, idx) => IosAppIcon(
                              app: folderApps[idx],
                              customSize: 58,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      CupertinoButton(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                        onPressed: () {
                          settings.removeCustomFolder(folderName);
                          Navigator.pop(context);
                        },
                        child: const Text(
                          'Ungroup Folder',
                          style: TextStyle(color: Colors.white, fontSize: 13.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showAddToFolderDialog(
  BuildContext context,
  InstalledApp app,
) async {
  final settings = context.read<LauncherProvider>();
  final controller = TextEditingController();
  final existingNames = settings.customFolders.keys.toList();

  await showCupertinoDialog<void>(
    context: context,
    builder: (ctx) => CupertinoAlertDialog(
      title: Text('Add "${app.name}" to Folder'),
      content: Column(
        children: [
          const SizedBox(height: 10),
          CupertinoTextField(
            controller: controller,
            placeholder: 'New folder name (e.g. Social)',
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          ),
          if (existingNames.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: existingNames.map((name) {
                return GestureDetector(
                  onTap: () {
                    final current =
                        List<String>.from(settings.customFolders[name] ?? []);
                    if (!current.contains(app.packageName)) {
                      current.add(app.packageName);
                    }
                    settings.saveCustomFolder(name, current);
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: IosColors.systemBlue.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      name,
                      style: const TextStyle(
                        color: IosColors.systemBlue,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () {
            final name = controller.text.trim();
            if (name.isNotEmpty) {
              final current =
                  List<String>.from(settings.customFolders[name] ?? []);
              if (!current.contains(app.packageName)) {
                current.add(app.packageName);
              }
              settings.saveCustomFolder(name, current);
            }
            Navigator.pop(ctx);
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
  controller.dispose();
}
