import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_theme.dart';
import '../../models/installed_app.dart';
import '../../providers/apps_provider.dart';
import '../../providers/launcher_provider.dart';
import '../../screens/ios_apps/ios_apps_router.dart';
import 'ios_app_icon.dart';
import 'ios_icon_pack.dart';
import 'ios_spotlight_sheet.dart';

class IosAppLibraryPage extends StatelessWidget {
  final VoidCallback? onBackHome;

  const IosAppLibraryPage({super.key, this.onBackHome});

  void _openFolder(BuildContext context, String title, List<InstalledApp> apps) {
    final settings = context.read<LauncherProvider>();
    IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: title,
      barrierColor: Colors.black.withValues(alpha: 0.58),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, a1, a2) {
        return Material(
          color: Colors.transparent,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.pop(ctx),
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
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 18),
                          IosGlassContainer(
                            borderRadius: 34,
                            blur: settings.glassBlur,
                            padding: const EdgeInsets.all(20),
                            color: Colors.black.withValues(alpha: 0.38),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 420),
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
                                itemCount: apps.length,
                                itemBuilder: (context, idx) => IosAppIcon(
                                  app: apps[idx],
                                  customSize: 58,
                                ),
                              ),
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
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<LauncherProvider>();
    final grouped = context
        .watch<AppsProvider>()
        .getGroupedCategories(settings.hiddenPackages);
    final entries = grouped.entries.toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: Column(
        children: [
          Row(
            children: [
              if (onBackHome != null) ...[
                GestureDetector(
                  onTap: onBackHome,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.28),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      CupertinoIcons.arrow_left,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: GestureDetector(
                  onTap: () => IosSpotlightSheet.show(context),
                  child: IosGlassContainer(
                    borderRadius: 18,
                    blur: settings.glassBlur,
                    color: Colors.black.withValues(alpha: 0.34),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.search,
                          size: 17,
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'App Library',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GridView.builder(
              physics: const BouncingScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 0.86,
              ),
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final category = entries[index].key;
                final items = entries[index].value;
                return _Ios18SmartFolderCard(
                  title: category,
                  apps: items,
                  blur: settings.glassBlur,
                  useIosIcons: settings.iosIconPackEnabled,
                  onOpenFolder: () => _openFolder(context, category, items),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Ios18SmartFolderCard extends StatelessWidget {
  final String title;
  final List<InstalledApp> apps;
  final double blur;
  final bool useIosIcons;
  final VoidCallback onOpenFolder;

  const _Ios18SmartFolderCard({
    required this.title,
    required this.apps,
    required this.blur,
    required this.useIosIcons,
    required this.onOpenFolder,
  });

  Widget _tileVisual(InstalledApp app, double size) {
    final shape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(size * 0.56),
    );
    final override = useIosIcons ? IosIconPack.buildOverride(app, size) : null;
    return ClipPath(
      clipper: ShapeBorderClipper(shape: shape),
      child: override ??
          (app.iconBytes != null
              ? Image.memory(
                  app.iconBytes!,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                )
              : Container(
                  color: IosColors.systemBlue,
                  alignment: Alignment.center,
                  child: Text(
                    app.name.isNotEmpty ? app.name[0].toUpperCase() : 'A',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topThree = apps.take(3).toList();
    final miniCluster = apps.length > 3 ? apps.skip(3).take(4).toList() : <InstalledApp>[];

    return Column(
      children: [
        Expanded(
          child: IosGlassContainer(
            borderRadius: 30,
            blur: blur,
            color: Colors.black.withValues(alpha: 0.34),
            padding: const EdgeInsets.all(12),
            child: GridView.count(
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              children: [
                for (var i = 0; i < 3; i++)
                  if (i < topThree.length)
                    GestureDetector(
                      onTap: () => IosAppsRouter.openApp(context, topThree[i]),
                      child: _tileVisual(topThree[i], 62),
                    )
                  else
                    const SizedBox.shrink(),
                if (miniCluster.isNotEmpty)
                  GestureDetector(
                    onTap: onOpenFolder,
                    child: GridView.count(
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 4,
                      crossAxisSpacing: 4,
                      children: miniCluster
                          .map((a) => _tileVisual(a, 28))
                          .toList(),
                    ),
                  )
                else if (apps.length == 4)
                  GestureDetector(
                    onTap: () => IosAppsRouter.openApp(context, apps[3]),
                    child: _tileVisual(apps[3], 62),
                  )
                else
                  const SizedBox.shrink(),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            shadows: [Shadow(color: Colors.black87, blurRadius: 4)],
          ),
        ),
      ],
    );
  }
}
