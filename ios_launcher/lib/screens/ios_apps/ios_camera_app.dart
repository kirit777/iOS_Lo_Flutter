import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../core/services/native_launcher_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_theme.dart';
import '../../providers/launcher_provider.dart';
import 'ios_photos_app.dart';

class IosCameraApp extends StatefulWidget {
  const IosCameraApp({super.key});

  @override
  State<IosCameraApp> createState() => _IosCameraAppState();
}

class _IosCameraAppState extends State<IosCameraApp>
    with WidgetsBindingObserver {
  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  int _cameraIndex = 0;
  bool _initializing = true;
  bool _capturing = false;
  bool _shutterFlash = false;
  String? _error;
  String? _lastPhotoPath;

  FlashMode _flashMode = FlashMode.off;
  double _minZoom = 1.0;
  double _maxZoom = 4.0;
  double _selectedZoom = 1.0;
  int _modeIndex = 2; // PHOTO
  Offset? _focusTap;

  static const _modes = ['SLO-MO', 'VIDEO', 'PHOTO', 'PORTRAIT', 'PANO'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final ctrl = _controller;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (ctrl != null && ctrl.value.isInitialized) {
        ctrl.dispose();
        _controller = null;
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_cameras.isNotEmpty) {
        _startController(_cameraIndex);
      } else {
        _initCamera();
      }
    }
  }

  Future<void> _initCamera() async {
    if (!mounted) return;
    setState(() {
      _initializing = true;
      _error = null;
    });

    final status = await Permission.camera.request();
    if (!status.isGranted) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _error = 'Camera permission is required to use iOS Camera.';
      });
      return;
    }

    try {
      _cameras = await availableCameras().timeout(const Duration(seconds: 6));
      if (_cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _initializing = false;
          _error = 'No camera hardware detected on this device.';
        });
        return;
      }

      // Prefer back camera on first open
      final backIdx = _cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      if (backIdx != -1) _cameraIndex = backIdx;

      await _startController(_cameraIndex);

      final recent = await NativeLauncherService.getDevicePhotos();
      if (mounted && recent.isNotEmpty) {
        setState(() => _lastPhotoPath = recent.first['path'] as String?);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _error = 'Unable to start camera: $e';
      });
    }
  }

  Future<void> _startController(int index) async {
    final prev = _controller;
    _controller = null;
    if (mounted) {
      setState(() {
        _initializing = true;
        _error = null;
      });
    }
    try {
      await prev?.dispose();
    } catch (_) {}

    final desc = _cameras[index % _cameras.length];
    CameraController? ctrl;

    for (final preset in [ResolutionPreset.medium, ResolutionPreset.low]) {
      try {
        final candidate = CameraController(
          desc,
          preset,
          enableAudio: false,
          imageFormatGroup: ImageFormatGroup.jpeg,
        );
        await candidate.initialize().timeout(const Duration(seconds: 7));
        ctrl = candidate;
        break;
      } catch (_) {}
    }

    if (ctrl == null) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _error = 'Camera preview could not initialize on this device.';
      });
      return;
    }

    var minZ = 1.0;
    var maxZ = 4.0;
    try {
      minZ = await ctrl.getMinZoomLevel();
      maxZ = await ctrl.getMaxZoomLevel();
    } catch (_) {}

    try {
      await ctrl.setFlashMode(_flashMode);
    } catch (_) {}

    if (!mounted) {
      await ctrl.dispose();
      return;
    }

    setState(() {
      _controller = ctrl;
      _minZoom = minZ;
      _maxZoom = maxZ;
      _selectedZoom = 1.0.clamp(minZ, maxZ);
      _initializing = false;
      _error = null;
    });
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    final settings = context.read<LauncherProvider>();
    await IosFeedbackService.tap(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    await _startController(_cameraIndex);
  }

  Future<void> _cycleFlash() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    final next = switch (_flashMode) {
      FlashMode.off => FlashMode.auto,
      FlashMode.auto => FlashMode.always,
      _ => FlashMode.off,
    };
    try {
      await ctrl.setFlashMode(next);
      if (mounted) setState(() => _flashMode = next);
    } catch (_) {}
  }

  Future<void> _setZoom(double target) async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    final clamped = target.clamp(_minZoom, _maxZoom);
    try {
      await ctrl.setZoomLevel(clamped);
      if (mounted) setState(() => _selectedZoom = target);
    } catch (_) {}
  }

  Future<void> _capture() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized || _capturing) return;
    final settings = context.read<LauncherProvider>();
    setState(() {
      _capturing = true;
      _shutterFlash = true;
    });
    await IosFeedbackService.lock(
      haptics: settings.hapticsEnabled,
      sounds: settings.soundsEnabled,
    );
    Future<void>.delayed(const Duration(milliseconds: 110), () {
      if (mounted) setState(() => _shutterFlash = false);
    });

    try {
      final shot = await ctrl.takePicture();
      await NativeLauncherService.savePhotoToGallery(shot.path);
      if (mounted) {
        setState(() => _lastPhotoPath = shot.path);
      }
    } catch (_) {}

    if (mounted) setState(() => _capturing = false);
  }

  Future<void> _handleFocusTap(
    TapDownDetails details,
    BoxConstraints box,
  ) async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    final local = details.localPosition;
    setState(() => _focusTap = local);
    try {
      final x = (local.dx / box.maxWidth).clamp(0.0, 1.0);
      final y = (local.dy / box.maxHeight).clamp(0.0, 1.0);
      await ctrl.setFocusPoint(Offset(x, y));
    } catch (_) {}
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _focusTap = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;
    final ready = !_initializing && ctrl != null && ctrl.value.isInitialized;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: _cycleFlash,
                    child: Icon(
                      _flashMode == FlashMode.off
                          ? CupertinoIcons.bolt_slash_fill
                          : CupertinoIcons.bolt_fill,
                      color: _flashMode == FlashMode.always
                          ? const Color(0xFFFFD60A)
                          : Colors.white,
                      size: 22,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      _modes[_modeIndex],
                      style: const TextStyle(
                        color: Color(0xFFFFD60A),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(
                      CupertinoIcons.xmark_circle_fill,
                      color: Colors.white70,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      if (_initializing) {
                        return const ColoredBox(
                          color: Color(0xFF111114),
                          child: Center(
                            child: CupertinoActivityIndicator(
                              color: Colors.white,
                              radius: 14,
                            ),
                          ),
                        );
                      }
                      if (_error != null || !ready) {
                        return ColoredBox(
                          color: const Color(0xFF111114),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _error ?? 'Camera unavailable',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  CupertinoButton(
                                    color: IosColors.systemBlue,
                                    borderRadius: BorderRadius.circular(14),
                                    onPressed: _initCamera,
                                    child: const Text(
                                      'Retry',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }

                      final previewSize = ctrl.value.previewSize;
                      final previewW = previewSize?.height ?? 720;
                      final previewH = previewSize?.width ?? 1280;

                      return GestureDetector(
                        onTapDown: (d) => _handleFocusTap(d, constraints),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            FittedBox(
                              fit: BoxFit.cover,
                              child: SizedBox(
                                width: previewW,
                                height: previewH,
                                child: CameraPreview(ctrl),
                              ),
                            ),
                            if (_focusTap != null)
                              Positioned(
                                left: _focusTap!.dx - 36,
                                top: _focusTap!.dy - 36,
                                child: Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: const Color(0xFFFFD60A),
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                            if (_shutterFlash)
                              ColoredBox(
                                color: Colors.black.withValues(alpha: 0.75),
                              ),
                            Positioned(
                              bottom: 16,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.52),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _ZoomChip(
                                        label: '.5',
                                        active: _selectedZoom < 0.9,
                                        onTap: () => _setZoom(_minZoom),
                                      ),
                                      _ZoomChip(
                                        label: '1x',
                                        active: _selectedZoom >= 0.9 &&
                                            _selectedZoom < 1.8,
                                        onTap: () => _setZoom(1.0),
                                      ),
                                      _ZoomChip(
                                        label: '2',
                                        active: _selectedZoom >= 1.8,
                                        onTap: () => _setZoom(2.0),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(_modes.length, (idx) {
                  final active = idx == _modeIndex;
                  return GestureDetector(
                    onTap: () => setState(() => _modeIndex = idx),
                    child: Text(
                      _modes[idx],
                      style: TextStyle(
                        color:
                            active ? const Color(0xFFFFD60A) : Colors.white60,
                        fontSize: 12,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        letterSpacing: 0.6,
                      ),
                    ),
                  );
                }),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        CupertinoPageRoute<void>(
                          builder: (_) => const IosPhotosApp(),
                        ),
                      );
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 48,
                        height: 48,
                        color: const Color(0xFF1C1C1E),
                        child: _lastPhotoPath != null &&
                                File(_lastPhotoPath!).existsSync()
                            ? Image.file(
                                File(_lastPhotoPath!),
                                fit: BoxFit.cover,
                                cacheWidth: 160,
                              )
                            : const Icon(
                                CupertinoIcons.photo,
                                color: Colors.white54,
                                size: 22,
                              ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _capture,
                    child: AnimatedScale(
                      scale: _capturing ? 0.90 : 1.0,
                      duration: const Duration(milliseconds: 110),
                      child: Container(
                        width: 76,
                        height: 76,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 4),
                        ),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _switchCamera,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        CupertinoIcons.arrow_2_circlepath,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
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

class _ZoomChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ZoomChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 34,
        height: 34,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color:
              active ? Colors.black.withValues(alpha: 0.72) : Colors.transparent,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: active ? const Color(0xFFFFD60A) : Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
