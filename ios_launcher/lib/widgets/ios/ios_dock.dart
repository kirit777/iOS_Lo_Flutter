import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/ios_theme.dart';
import '../../models/installed_app.dart';
import '../../providers/launcher_provider.dart';
import 'ios_app_icon.dart';

class IosDock extends StatelessWidget {
  final List<InstalledApp> dockApps;
  final bool isEditing;

  const IosDock({
    super.key,
    required this.dockApps,
    this.isEditing = false,
  });

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<LauncherProvider>();
    final dockIconSize = (settings.iconSize - 2).clamp(48.0, 62.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      child: RepaintBoundary(
        child: IosGlassContainer(
          borderRadius: 34,
          blur: 24,
          enableBlur: true,
          borderOpacity: 0.16,
          color: Colors.white
              .withValues(alpha: settings.isDarkMode ? 0.16 : 0.34),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: dockApps
                .map(
                  (app) => IosAppIcon(
                    app: app,
                    showLabel: false,
                    customSize: dockIconSize,
                    isEditing: isEditing,
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }
}
