import 'dart:async';
import 'package:flutter/material.dart';
import '../core/services/native_launcher_service.dart';
import '../core/services/weather_service.dart';
import '../models/installed_app.dart';
import '../models/ios_media_state.dart';
import '../models/ios_notification.dart';

class AppsProvider extends ChangeNotifier {
  List<InstalledApp> _apps = [];
  List<IosNotificationItem> _notifications = [];
  Map<String, int> _badges = {};
  IosMediaState _mediaState = const IosMediaState();
  List<String> _recentPhotoPaths = [];

  StreamSubscription<NotificationSnapshot>? _notifSub;
  StreamSubscription<IosMediaState>? _mediaSub;

  bool _isLoading = false;
  int _batteryLevel = 100;
  bool _isCharging = false;
  double _volume = 0.5;
  double _brightness = 0.75;
  bool _torchOn = false;
  bool _isDefaultLauncher = false;

  bool _wifiEnabled = true;
  bool _bluetoothEnabled = false;
  bool _airplaneEnabled = false;
  bool _autoRotateEnabled = false;
  bool _silentEnabled = false;
  bool _canWriteSettings = false;
  bool _notifListenerEnabled = false;

  String _deviceName = 'iPhone 16 Pro';
  String _androidVersion = '';
  double _totalStorageGb = 0;
  double _availableStorageGb = 0;
  LiveWeatherData? _weather;

  List<InstalledApp> get apps => _apps;
  List<IosNotificationItem> get notifications => _notifications;
  Map<String, int> get badges => _badges;
  IosMediaState get mediaState => _mediaState;
  bool get isMediaPlaying => _mediaState.isPlaying;
  List<String> get recentPhotoPaths => _recentPhotoPaths;

  bool get isLoading => _isLoading;
  int get batteryLevel => _batteryLevel;
  bool get isCharging => _isCharging;
  double get volume => _volume;
  double get brightness => _brightness;
  bool get torchOn => _torchOn;
  bool get isDefaultLauncher => _isDefaultLauncher;

  bool get wifiEnabled => _wifiEnabled;
  bool get bluetoothEnabled => _bluetoothEnabled;
  bool get airplaneEnabled => _airplaneEnabled;
  bool get autoRotateEnabled => _autoRotateEnabled;
  bool get silentEnabled => _silentEnabled;
  bool get canWriteSettings => _canWriteSettings;
  bool get notifListenerEnabled => _notifListenerEnabled;

  String get deviceName => _deviceName;
  String get androidVersion => _androidVersion;
  double get totalStorageGb => _totalStorageGb;
  double get availableStorageGb => _availableStorageGb;
  LiveWeatherData? get weather => _weather;

  void startListening() {
    _notifSub ??= NativeLauncherService.notificationStream().listen(
      (snapshot) {
        _notifications = snapshot.notifications;
        _badges = snapshot.badges;
        notifyListeners();
      },
      onError: (_) {},
    );
    _mediaSub ??= NativeLauncherService.mediaStream().listen(
      (state) {
        _mediaState = state;
        notifyListeners();
      },
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    _mediaSub?.cancel();
    super.dispose();
  }

  int badgeCountFor(String packageName) => _badges[packageName] ?? 0;

  Future<void> loadApps() async {
    _isLoading = true;
    notifyListeners();
    startListening();
    _apps = await NativeLauncherService.getInstalledApps();
    await refreshDeviceInfo();
    await refreshSystemStatus();
    _weather ??= await WeatherService.loadCached();
    _isLoading = false;
    notifyListeners();
    refreshWeather();
    refreshWidgetPhotos();
  }

  Future<void> refreshWidgetPhotos() async {
    final photos = await NativeLauncherService.getDevicePhotos();
    final paths = photos
        .map((p) => (p['path'] as String?) ?? '')
        .where((p) => p.isNotEmpty)
        .take(8)
        .toList();
    _recentPhotoPaths = paths;
    notifyListeners();
  }

  Future<void> refreshDeviceInfo() async {
    final info = await NativeLauncherService.getDeviceInfo();
    _deviceName = (info['deviceName'] as String?) ?? 'Android Phone';
    _androidVersion = (info['androidVersion'] as String?) ?? '';
    _totalStorageGb = ((info['totalStorageGb'] as num?) ?? 0).toDouble();
    _availableStorageGb = ((info['availableStorageGb'] as num?) ?? 0).toDouble();
    notifyListeners();
  }

  Future<void> refreshWeather({bool requestPermission = false}) async {
    final fresh = await WeatherService.fetchLiveWeather(
      requestPermission: requestPermission,
    );
    if (fresh != null) {
      _weather = fresh;
      notifyListeners();
    }
  }

  Future<void> refreshSystemStatus() async {
    final battery = await NativeLauncherService.getBatteryInfo();
    _batteryLevel = battery['level'] as int;
    _isCharging = battery['isCharging'] as bool;

    final hw = await NativeLauncherService.getHardwareState();
    _wifiEnabled = (hw['wifi'] as bool?) ?? true;
    _bluetoothEnabled = (hw['bluetooth'] as bool?) ?? false;
    _airplaneEnabled = (hw['airplane'] as bool?) ?? false;
    _autoRotateEnabled = (hw['autoRotate'] as bool?) ?? false;
    _silentEnabled = (hw['silent'] as bool?) ?? false;
    _canWriteSettings = (hw['canWriteSettings'] as bool?) ?? false;
    _notifListenerEnabled = (hw['notifListenerEnabled'] as bool?) ?? false;
    _brightness = ((hw['brightness'] as num?) ?? 0.75).toDouble();
    _volume = ((hw['volume'] as num?) ?? 0.5).toDouble();

    _isDefaultLauncher = await NativeLauncherService.isDefaultLauncher();

    final snapshot = await NativeLauncherService.getActiveNotifications();
    _notifications = snapshot.notifications;
    _badges = snapshot.badges;

    _mediaState = await NativeLauncherService.getMediaState();
    notifyListeners();
  }

  Future<void> mediaControl(String action) async {
    if (action == 'next') {
      await NativeLauncherService.mediaNext();
    } else if (action == 'previous') {
      await NativeLauncherService.mediaPrevious();
    } else {
      await NativeLauncherService.mediaPlayPause();
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
    _mediaState = await NativeLauncherService.getMediaState();
    notifyListeners();
  }

  Future<void> openActiveMediaApp() async {
    await NativeLauncherService.openMediaApp();
  }

  List<InstalledApp> getVisibleApps(
    List<String> hiddenPackages, {
    List<String> savedOrder = const [],
  }) {
    final visible =
        _apps.where((app) => !hiddenPackages.contains(app.packageName)).toList();
    if (savedOrder.isEmpty) return visible;

    final rank = <String, int>{};
    for (var i = 0; i < savedOrder.length; i++) {
      rank[savedOrder[i]] = i;
    }

    visible.sort((a, b) {
      final ra = rank[a.packageName];
      final rb = rank[b.packageName];
      if (ra != null && rb != null) return ra.compareTo(rb);
      if (ra != null) return -1;
      if (rb != null) return 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return visible;
  }

  List<InstalledApp> resolveDockApps(List<String> savedDockPackages) {
    if (_apps.isEmpty) return [];
    final List<InstalledApp> resolved = [];

    for (final pkg in savedDockPackages) {
      final match = _apps.where((a) => a.packageName == pkg);
      if (match.isNotEmpty) resolved.add(match.first);
    }

    if (resolved.isNotEmpty) return resolved.take(4).toList();

    final preferredKeywords = [
      'dialer',
      'chrome',
      'messaging',
      'camera',
    ];
    for (final kw in preferredKeywords) {
      if (resolved.length >= 4) break;
      final found = _apps.where(
        (a) =>
            (a.packageName.toLowerCase().contains(kw) ||
                a.name.toLowerCase().contains(kw)) &&
            !resolved.any((r) => r.packageName == a.packageName),
      );
      if (found.isNotEmpty) resolved.add(found.first);
    }

    for (final app in _apps) {
      if (resolved.length >= 4) break;
      if (!resolved.any((r) => r.packageName == app.packageName)) {
        resolved.add(app);
      }
    }
    return resolved;
  }

  Map<String, List<InstalledApp>> getGroupedCategories(
    List<String> hiddenPackages,
  ) {
    final visible = getVisibleApps(hiddenPackages);
    final map = <String, List<InstalledApp>>{};
    if (visible.isNotEmpty) {
      map['Suggestions'] = visible.take(6).toList();
      map['Recently Added'] = visible.reversed.take(6).toList();
    }
    for (final app in visible) {
      map.putIfAbsent(app.category, () => []).add(app);
    }
    return map;
  }

  List<InstalledApp> searchApps(String query, List<String> hiddenPackages) {
    final q = query.trim().toLowerCase();
    final visible = getVisibleApps(hiddenPackages);
    if (q.isEmpty) return visible;
    return visible
        .where(
          (a) =>
              a.name.toLowerCase().contains(q) ||
              a.packageName.toLowerCase().contains(q),
        )
        .toList();
  }

  Future<void> launchApp(String packageName) async {
    await NativeLauncherService.launchApp(packageName);
  }

  Future<void> dismissNotification(String key) async {
    _notifications = _notifications.where((n) => n.key != key).toList();
    notifyListeners();
    await NativeLauncherService.dismissNotification(key);
  }

  Future<void> dismissAllNotifications() async {
    _notifications = [];
    _badges = {};
    notifyListeners();
    await NativeLauncherService.dismissAllNotifications();
  }

  Future<void> openNotification(String key) async {
    await NativeLauncherService.openNotification(key);
  }

  Future<void> toggleTorch() async {
    _torchOn = await NativeLauncherService.toggleTorch(!_torchOn);
    notifyListeners();
  }

  Future<void> updateVolume(double value) async {
    _volume = value.clamp(0.0, 1.0);
    notifyListeners();
    await NativeLauncherService.setVolume(_volume);
  }

  Future<void> updateBrightness(double value) async {
    _brightness = value.clamp(0.05, 1.0);
    notifyListeners();
    await NativeLauncherService.setSystemBrightness(_brightness);
  }

  Future<void> toggleAutoRotate() async {
    final ok = await NativeLauncherService.setAutoRotate(!_autoRotateEnabled);
    if (ok) {
      _autoRotateEnabled = !_autoRotateEnabled;
      notifyListeners();
    }
  }

  Future<void> toggleSilentMode() async {
    _silentEnabled = await NativeLauncherService.toggleSilentMode();
    notifyListeners();
  }
}
