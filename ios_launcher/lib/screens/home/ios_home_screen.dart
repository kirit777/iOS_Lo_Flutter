import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/ios_wallpapers.dart';
import '../../core/services/native_launcher_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_animations.dart';
import '../../core/theme/ios_theme.dart';
import '../../models/installed_app.dart';
import '../../providers/apps_provider.dart';
import '../../providers/launcher_provider.dart';
import '../../widgets/ios/ios_siri_overlay.dart';
import '../../providers/voice_provider.dart';
import '../../widgets/ios/ios_app_icon.dart';
import '../../widgets/ios/ios_app_library_page.dart';
import '../../widgets/ios/ios_dock.dart';
import '../../widgets/ios/ios_dynamic_island.dart';
import '../../widgets/ios/ios_folder_icon.dart';
import '../../widgets/ios/ios_home_widgets.dart';
import '../../widgets/ios/ios_lock_screen.dart';
import '../../widgets/ios/ios_spotlight_sheet.dart';
import '../../widgets/ios/ios_system_shade.dart';
import '../ios_apps/ios_apps_router.dart';

class _HomeGridEntry {
  final InstalledApp? app;
  final String? folderName;
  final List<InstalledApp>? folderApps;

  const _HomeGridEntry.app(this.app)
      : folderName = null,
        folderApps = null;

  const _HomeGridEntry.folder(this.folderName, this.folderApps) : app = null;

  bool get isFolder => folderName != null;
}

class IosHomeScreen extends StatefulWidget {
  const IosHomeScreen({super.key});

  @override
  State<IosHomeScreen> createState() => _IosHomeScreenState();
}

class _IosHomeScreenState extends State<IosHomeScreen>
    with WidgetsBindingObserver {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isEditMode = false;
  DateTime _now = DateTime.now();
  Timer? _clockTimer;
  Offset? _dragStartPosition;
  StreamSubscription<String>? _shadeSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<VoiceProvider>().attachContext(context);
      }
    });
    _shadeSub = NativeLauncherService.shadeEventStream().listen(
      (target) {
        if (!mounted) return;
        if (target == 'control_center') {
          _openControlCenter();
        } else if (target == 'notification_center') {
          _openNotificationCenter();
        } else if (target == 'lock_screen') {
          _openLockScreen();
        }
      },
      onError: (_) {},
    );
    _clockTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
        context.read<AppsProvider>().refreshSystemStatus();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shadeSub?.cancel();
    _clockTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<AppsProvider>().loadApps();
      context.read<LauncherProvider>().syncNativeServices();
    }
  }

  void _openControlCenter() {
    final settings = context.read<LauncherProvider>();
    IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    IosSystemShade.show(context, initialPage: 1);
  }

  void _openNotificationCenter() {
    final settings = context.read<LauncherProvider>();
    IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    IosSystemShade.show(context, initialPage: 0);
  }

  void _openLockScreen() {
    final settings = context.read<LauncherProvider>();
    IosFeedbackService.lock(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    IosLockScreen.show(context);
  }

  void _enterEditMode() {
    final settings = context.read<LauncherProvider>();
    IosFeedbackService.heavy(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    setState(() => _isEditMode = true);
  }

  void _exitEditMode() {
    if (!_isEditMode) return;
    final settings = context.read<LauncherProvider>();
    IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    setState(() => _isEditMode = false);
  }

  void _reorderApp(
    List<InstalledApp> currentGridApps,
    String draggedPkg,
    String targetPkg,
  ) {
    if (draggedPkg == targetPkg) return;
    final order = currentGridApps.map((e) => e.packageName).toList();
    final oldIdx = order.indexOf(draggedPkg);
    final newIdx = order.indexOf(targetPkg);
    if (oldIdx == -1 || newIdx == -1) return;

    order.removeAt(oldIdx);
    order.insert(newIdx, draggedPkg);
    final settings = context.read<LauncherProvider>();
    IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    settings.setAppOrder(order);
  }

  List<List<_HomeGridEntry>> _paginateEntries(
    List<_HomeGridEntry> entries, {
    required int columns,
    required int rows,
    required int widgetRowsOnFirstPage,
  }) {
    if (entries.isEmpty) return [[]];
    // Each widget row occupies 2 icon rows vertically
    final firstPageRows = (rows - (widgetRowsOnFirstPage * 2)).clamp(1, rows);
    final firstPageCapacity = columns * firstPageRows;
    final otherPageCapacity = columns * rows.clamp(5, 7);
    final pages = <List<_HomeGridEntry>>[];

    final firstEnd =
        entries.length < firstPageCapacity ? entries.length : firstPageCapacity;
    pages.add(entries.sublist(0, firstEnd));

    var start = firstEnd;
    while (start < entries.length) {
      final end = (start + otherPageCapacity) > entries.length
          ? entries.length
          : start + otherPageCapacity;
      pages.add(entries.sublist(start, end));
      start = end;
    }
    return pages;
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<LauncherProvider>();
    final appsProvider = context.watch<AppsProvider>();
    final screenWidth = MediaQuery.of(context).size.width;
    final topSafe = MediaQuery.of(context).padding.top;

    final dockApps = appsProvider.resolveDockApps(settings.dockPackages);
    final dockSet = dockApps.map((e) => e.packageName).toSet();

    final folderedPkgs = <String>{};
    final folderEntries = <_HomeGridEntry>[];
    final allVisible = appsProvider.getVisibleApps(
      settings.hiddenPackages,
      savedOrder: settings.appOrder,
    );

    settings.customFolders.forEach((folderName, pkgs) {
      final matched =
          allVisible.where((a) => pkgs.contains(a.packageName)).toList();
      if (matched.isNotEmpty) {
        folderEntries.add(_HomeGridEntry.folder(folderName, matched));
        for (final a in matched) {
          folderedPkgs.add(a.packageName);
        }
      }
    });

    final looseApps = allVisible
        .where(
          (app) =>
              !dockSet.contains(app.packageName) &&
              !folderedPkgs.contains(app.packageName),
        )
        .toList();

    final combinedEntries = <_HomeGridEntry>[
      ...folderEntries,
      ...looseApps.map(_HomeGridEntry.app),
    ];

    final activeWidgets = settings.homeWidgets.take(4).toList();
    final widgetRowCount = (activeWidgets.length / 2).ceil();

    final appPages = _paginateEntries(
      combinedEntries,
      columns: settings.gridColumns,
      rows: settings.gridRows,
      widgetRowsOnFirstPage: widgetRowCount,
    );
    final totalPages = appPages.length + 1;
    final isAppLibrary = _currentPage == totalPages - 1;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          if (_isEditMode) {
            _exitEditMode();
            return;
          }
          if (_currentPage != 0) {
            _pageController.animateToPage(
              0,
              duration: const Duration(milliseconds: 300),
              curve: IosSpring.snappy,
            );
          }
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
          onLongPress: _isEditMode ? null : _enterEditMode,
          onVerticalDragStart: (d) => _dragStartPosition = d.globalPosition,
          onVerticalDragEnd: (details) {
            if (_isEditMode) return;
            final vy = details.primaryVelocity ?? 0;
            final start = _dragStartPosition;
            _dragStartPosition = null;
            if (vy > 360) {
              if (start != null && start.dy < 165) {
                if (start.dx > screenWidth * 0.54) {
                  _openControlCenter();
                  return;
                }
                if (start.dx < screenWidth * 0.46) {
                  _openNotificationCenter();
                  return;
                }
              }
              IosSpotlightSheet.show(context);
            }
          },
          child: IosWallpaperBackground(
            wallpaperIndex: settings.wallpaperIndex,
            customImagePath: settings.customWallpaperPath,
            blurBackground: settings.blurHomeWallpaper,
            child: Padding(
              padding: EdgeInsets.only(
                top: settings.hideSystemStatusBar ? 8 : topSafe,
              ),
              child: SafeArea(
                top: false,
                bottom: true,
                child: Column(
                  children: [
                    _buildTopHeader(appsProvider, settings),
                    Expanded(
                      child: appsProvider.isLoading && appsProvider.apps.isEmpty
                          ? const Center(
                              child: CupertinoActivityIndicator(
                                color: Colors.white,
                                radius: 14,
                              ),
                            )
                          : PageView.builder(
                              controller: _pageController,
                              physics: const BouncingScrollPhysics(),
                              onPageChanged: (index) {
                                setState(() => _currentPage = index);
                              },
                              itemCount: totalPages,
                              itemBuilder: (ctx, pageIndex) {
                                if (pageIndex == totalPages - 1) {
                                  return IosAppLibraryPage(
                                    onBackHome: () {
                                      _pageController.animateToPage(
                                        0,
                                        duration: const Duration(
                                          milliseconds: 300,
                                        ),
                                        curve: IosSpring.snappy,
                                      );
                                    },
                                  );
                                }
                                return _buildAppGridPage(
                                  entries: appPages[pageIndex],
                                  allLooseApps: looseApps,
                                  columns: settings.gridColumns,
                                  widgets:
                                      pageIndex == 0 ? activeWidgets : const [],
                                  settings: settings,
                                );
                              },
                            ),
                    ),
                    if (!isAppLibrary) ...[
                      _buildSearchPillAndDots(totalPages - 1, settings),
                      IosDock(dockApps: dockApps, isEditing: _isEditMode),
                    ],
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onLongPress: () => context
                          .read<VoiceProvider>()
                          .activateManually(context: context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Container(
                          width: 134,
                          height: 4.5,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(4),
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
            if (context.select<VoiceProvider, bool>((v) => v.overlayVisible))
              const Positioned.fill(child: IosSiriOverlay()),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader(AppsProvider appsProvider, LauncherProvider settings) {
    final timeLabel = DateFormat('h:mm').format(_now);

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 4, 18, 6),
      child: Column(
        children: [
          if (settings.hideSystemStatusBar)
            SizedBox(
              height: 38,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _openNotificationCenter,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          timeLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _openControlCenter,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              appsProvider.airplaneEnabled
                                  ? CupertinoIcons.airplane
                                  : CupertinoIcons.wifi,
                              color: Colors.white,
                              size: 14.5,
                            ),
                            const SizedBox(width: 6),
                            _IosBatteryPill(
                              level: appsProvider.batteryLevel,
                              isCharging: appsProvider.isCharging,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (settings.dynamicIslandEnabled)
                    IosDynamicIsland(
                      onOpenControlCenter: _openControlCenter,
                      onOpenNotifications: _openNotificationCenter,
                      onOpenSettings: () => IosAppsRouter.openSettings(context),
                    ),
                ],
              ),
            )
          else if (settings.dynamicIslandEnabled)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 2),
              child: IosDynamicIsland(
                onOpenControlCenter: _openControlCenter,
                onOpenNotifications: _openNotificationCenter,
                onOpenSettings: () => IosAppsRouter.openSettings(context),
              ),
            ),
          if (_isEditMode)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IosSpringButton(
                    highlightRadius: 16,
                    onTap: () => IosWidgetGallerySheet.show(context),
                    child: IosGlassContainer(
                      borderRadius: 16,
                      color: Colors.white.withValues(alpha: 0.24),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(CupertinoIcons.add,
                              size: 15, color: Colors.white),
                          SizedBox(width: 4),
                          Text(
                            'Widgets',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IosSpringButton(
                    highlightRadius: 16,
                    onTap: _exitEditMode,
                    child: IosGlassContainer(
                      borderRadius: 16,
                      color: Colors.white.withValues(alpha: 0.24),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      child: const Text(
                        'Done',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAppGridPage({
    required List<_HomeGridEntry> entries,
    required List<InstalledApp> allLooseApps,
    required int columns,
    required List<String> widgets,
    required LauncherProvider settings,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        children: [
          if (widgets.isNotEmpty) ...[
            _buildWidgetRows(widgets, settings),
            const SizedBox(height: 12),
          ],
          Expanded(
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: 12,
                crossAxisSpacing: 10,
                childAspectRatio: settings.showLabels ? 0.78 : 0.92,
              ),
              itemCount: entries.length,
              itemBuilder: (ctx, index) {
                final entry = entries[index];
                if (entry.isFolder) {
                  return IosFolderIcon(
                    name: entry.folderName!,
                    apps: entry.folderApps!,
                    isEditing: _isEditMode,
                  );
                }

                final app = entry.app!;
                final iconWidget = IosAppIcon(
                  app: app,
                  isEditing: _isEditMode,
                  onEnterEditMode: _enterEditMode,
                  onAddToFolder: () => showAddToFolderDialog(context, app),
                );

                if (!_isEditMode) return iconWidget;

                return DragTarget<String>(
                  onAcceptWithDetails: (details) => _reorderApp(
                    allLooseApps,
                    details.data,
                    app.packageName,
                  ),
                  builder: (ctx, candidateData, rejectedData) {
                    return LongPressDraggable<String>(
                      data: app.packageName,
                      delay: const Duration(milliseconds: 120),
                      feedback: Material(
                        color: Colors.transparent,
                        child: Transform.scale(
                          scale: 1.12,
                          child: IosAppIcon(app: app, showLabel: false),
                        ),
                      ),
                      childWhenDragging: Opacity(
                        opacity: 0.25,
                        child: iconWidget,
                      ),
                      child: AnimatedScale(
                        scale: candidateData.isNotEmpty ? 1.08 : 1.0,
                        duration: const Duration(milliseconds: 140),
                        child: iconWidget,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWidgetRows(List<String> widgets, LauncherProvider settings) {
    final rows = <Widget>[];
    for (var i = 0; i < widgets.length; i += 2) {
      final leftId = widgets[i];
      final rightId = (i + 1 < widgets.length) ? widgets[i + 1] : null;
      rows.add(
        Row(
          children: [
            Expanded(
              child: IosHomeWidgetCard(
                widgetId: leftId,
                isEditing: _isEditMode,
                onOpenControlCenter: _openControlCenter,
                onRemove: () => settings.removeHomeWidget(leftId),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: rightId != null
                  ? IosHomeWidgetCard(
                      widgetId: rightId,
                      isEditing: _isEditMode,
                      onOpenControlCenter: _openControlCenter,
                      onRemove: () => settings.removeHomeWidget(rightId),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
      if (i + 2 < widgets.length) {
        rows.add(const SizedBox(height: 12));
      }
    }
    return Column(children: rows);
  }

  Widget _buildSearchPillAndDots(int dotCount, LauncherProvider settings) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IosSpringButton(
                highlightRadius: 18,
                onTap: () {
                  IosFeedbackService.tap(
                    haptics: settings.hapticsEnabled,
                    sounds: settings.soundsEnabled,
                  );
                  IosSpotlightSheet.show(context);
                },
                child: IosGlassContainer(
                  borderRadius: 18,
                  enableBlur: true,
                  blur: 18,
                  borderOpacity: 0.16,
                  color: Colors.white.withValues(alpha: 0.16),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(CupertinoIcons.search, size: 13, color: Colors.white),
                      SizedBox(width: 5),
                      Text(
                        'Search',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IosSpringButton(
                highlightRadius: 18,
                onTap: () => context
                    .read<VoiceProvider>()
                    .activateManually(context: context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF007AFF),
                        Color(0xFFAF52DE),
                        Color(0xFFFF2D55),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        CupertinoIcons.mic_fill,
                        size: 13,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        settings.assistantName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (dotCount > 1)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(dotCount, (index) {
                  final active = index == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: active ? 7 : 5.5,
                    height: active ? 7 : 5.5,
                    decoration: BoxDecoration(
                      color: active
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.35),
                      shape: BoxShape.circle,
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}

class _IosBatteryPill extends StatelessWidget {
  final int level;
  final bool isCharging;

  const _IosBatteryPill({
    required this.level,
    required this.isCharging,
  });

  @override
  Widget build(BuildContext context) {
    final fillColor = isCharging
        ? IosColors.systemGreen
        : (level <= 20 ? IosColors.systemRed : Colors.white);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 27,
          height: 14,
          padding: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.65),
              width: 1,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: (level / 100.0).clamp(0.1, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: fillColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              Text(
                '$level',
                style: TextStyle(
                  color: fillColor == Colors.white ? Colors.black : Colors.white,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 2,
          height: 5,
          margin: const EdgeInsets.only(left: 1),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.65),
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(2),
            ),
          ),
        ),
      ],
    );
  }
}
