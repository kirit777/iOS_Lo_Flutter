import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../core/services/native_launcher_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_theme.dart';
import '../../providers/launcher_provider.dart';

class IosPhotosApp extends StatefulWidget {
  const IosPhotosApp({super.key});

  @override
  State<IosPhotosApp> createState() => _IosPhotosAppState();
}

class _IosPhotosAppState extends State<IosPhotosApp> {
  bool _loading = true;
  int _viewFilter = 2; // 0: Years, 1: Months, 2: All
  JsonRecordList _photos = [];

  @override
  void initState() {
    super.initState();
    _loadPhotos();
  }

  Future<void> _loadPhotos({bool requestPerms = false}) async {
    setState(() => _loading = true);
    if (requestPerms) {
      final s = await Permission.photos.request();
      if (!s.isGranted) {
        await Permission.storage.request();
      }
    }
    final items = await NativeLauncherService.getDevicePhotos();
    if (!mounted) return;
    setState(() {
      _photos = items;
      _loading = false;
    });
  }

  Map<String, JsonRecordList> _groupByDay() {
    final map = <String, JsonRecordList>{};
    for (final p in _photos) {
      final ts = (p['timestamp'] as num?)?.toInt() ?? 0;
      final dt = DateTime.fromMillisecondsSinceEpoch(ts);
      final label = DateFormat('MMM d').format(dt);
      map.putIfAbsent(label, () => []).add(p);
    }
    return map;
  }

  void _openViewer(String path, String name) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => _FullPhotoViewer(path: path, name: name),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dayGroups = _groupByDay().entries.toList();
    final cols = _viewFilter == 0 ? 5 : (_viewFilter == 1 ? 4 : 3);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Row(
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
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Photos',
                            style: TextStyle(
                              color: Color(0xFF1C1C1E),
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.6,
                            ),
                          ),
                          Text(
                            '${_photos.length} Items on Device',
                            style: const TextStyle(
                              color: Color(0xFF8E8E93),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => _loadPhotos(requestPerms: true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F2F7),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Text(
                            'Refresh',
                            style: TextStyle(
                              color: Color(0xFF1C1C1E),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _loading
                      ? const Center(child: CupertinoActivityIndicator())
                      : _photos.isEmpty
                          ? Center(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 28),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      CupertinoIcons.photo_on_rectangle,
                                      size: 48,
                                      color: IosColors.systemBlue,
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'Access Your Photos',
                                      style: TextStyle(
                                        color: Color(0xFF1C1C1E),
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Allow Photos & Media access to view your real gallery and set wallpapers.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Color(0xFF8E8E93),
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    CupertinoButton(
                                      color: IosColors.systemBlue,
                                      borderRadius: BorderRadius.circular(14),
                                      onPressed: () =>
                                          _loadPhotos(requestPerms: true),
                                      child: const Text(
                                        'Allow Photos Access',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : CustomScrollView(
                              physics: const BouncingScrollPhysics(),
                              slivers: [
                                SliverGrid(
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: cols,
                                    mainAxisSpacing: 2,
                                    crossAxisSpacing: 2,
                                  ),
                                  delegate: SliverChildBuilderDelegate(
                                    (ctx, idx) {
                                      final item = _photos[idx];
                                      final path =
                                          (item['path'] as String?) ?? '';
                                      final name =
                                          (item['name'] as String?) ?? 'Photo';
                                      return GestureDetector(
                                        onTap: () => _openViewer(path, name),
                                        child: Hero(
                                          tag: path,
                                          child: Image.file(
                                            File(path),
                                            fit: BoxFit.cover,
                                            cacheWidth: 320,
                                          ),
                                        ),
                                      );
                                    },
                                    childCount: _photos.length > 18
                                        ? 18
                                        : _photos.length,
                                  ),
                                ),
                                if (dayGroups.isNotEmpty)
                                  SliverToBoxAdapter(
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        22,
                                        16,
                                        96,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                'Recent Days',
                                                style: TextStyle(
                                                  color: Color(0xFF1C1C1E),
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              Icon(
                                                CupertinoIcons.chevron_right,
                                                size: 18,
                                                color: Color(0xFF8E8E93),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          SizedBox(
                                            height: 184,
                                            child: ListView.separated(
                                              scrollDirection: Axis.horizontal,
                                              physics:
                                                  const BouncingScrollPhysics(),
                                              itemCount: dayGroups.length,
                                              separatorBuilder: (_, __) =>
                                                  const SizedBox(width: 12),
                                              itemBuilder: (ctx, idx) {
                                                final entry = dayGroups[idx];
                                                final cover = (entry.value
                                                            .first['path']
                                                        as String?) ??
                                                    '';
                                                return GestureDetector(
                                                  onTap: () => _openViewer(
                                                    cover,
                                                    entry.key,
                                                  ),
                                                  child: ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            20),
                                                    child: SizedBox(
                                                      width: 146,
                                                      child: Stack(
                                                        fit: StackFit.expand,
                                                        children: [
                                                          Image.file(
                                                            File(cover),
                                                            fit: BoxFit.cover,
                                                            cacheWidth: 360,
                                                          ),
                                                          DecoratedBox(
                                                            decoration:
                                                                BoxDecoration(
                                                              gradient:
                                                                  LinearGradient(
                                                                begin: Alignment
                                                                    .topCenter,
                                                                end: Alignment
                                                                    .bottomCenter,
                                                                colors: [
                                                                  Colors
                                                                      .transparent,
                                                                  Colors.black
                                                                      .withValues(
                                                                          alpha:
                                                                              0.65),
                                                                ],
                                                              ),
                                                            ),
                                                          ),
                                                          Positioned(
                                                            left: 12,
                                                            bottom: 12,
                                                            child: Column(
                                                              crossAxisAlignment:
                                                                  CrossAxisAlignment
                                                                      .start,
                                                              children: [
                                                                Text(
                                                                  entry.key,
                                                                  style:
                                                                      const TextStyle(
                                                                    color: Colors
                                                                        .white,
                                                                    fontSize:
                                                                        16,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w700,
                                                                  ),
                                                                ),
                                                                Text(
                                                                  '${entry.value.length} Photos',
                                                                  style:
                                                                      TextStyle(
                                                                    color: Colors
                                                                        .white
                                                                        .withValues(
                                                                            alpha:
                                                                                0.82),
                                                                    fontSize:
                                                                        12,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                ),
              ],
            ),

            // Floating Bottom Filter Pill ("Years | Months | All")
            Positioned(
              left: 0,
              right: 0,
              bottom: 14,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xF2F2F2F7),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _FilterChip(
                        label: 'Years',
                        active: _viewFilter == 0,
                        onTap: () => setState(() => _viewFilter = 0),
                      ),
                      _FilterChip(
                        label: 'Months',
                        active: _viewFilter == 1,
                        onTap: () => setState(() => _viewFilter = 1),
                      ),
                      _FilterChip(
                        label: 'All',
                        active: _viewFilter == 2,
                        onTap: () => setState(() => _viewFilter = 2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? const Color(0xFF1C1C1E) : const Color(0xFF6E6E73),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _FullPhotoViewer extends StatelessWidget {
  final String path;
  final String name;

  const _FullPhotoViewer({required this.path, required this.name});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(
                      CupertinoIcons.chevron_back,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  CupertinoButton(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    color: IosColors.systemBlue,
                    borderRadius: BorderRadius.circular(14),
                    onPressed: () async {
                      final settings = context.read<LauncherProvider>();
                      await IosFeedbackService.heavy(
                        haptics: settings.hapticsEnabled,
                        sounds: settings.soundsEnabled,
                      );
                      await settings.setCustomWallpaperPath(path);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Applied as iOS Lock & Home Wallpaper'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    child: const Text(
                      'Set Wallpaper',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: Hero(
                  tag: path,
                  child: InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 4.0,
                    child: Image.file(File(path), fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
