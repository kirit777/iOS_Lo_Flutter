import 'package:flutter/services.dart';
import '../../models/installed_app.dart';
import '../../models/ios_media_state.dart';
import '../../models/ios_notification.dart';

typedef BatteryStatus = Map<String, dynamic>;
typedef HardwareState = Map<String, dynamic>;
typedef JsonRecord = Map<String, dynamic>;
typedef JsonRecordList = List<JsonRecord>;
typedef InstalledAppList = List<InstalledApp>;
typedef DynamicList = List<dynamic>;

class NotificationSnapshot {
  final List<IosNotificationItem> notifications;
  final Map<String, int> badges;

  const NotificationSnapshot({
    required this.notifications,
    required this.badges,
  });
}

class NativeLauncherService {
  static const MethodChannel _channel = MethodChannel('com.ioslauncher/native');
  static const EventChannel _notifEvents =
      EventChannel('com.ioslauncher/notifications');
  static const EventChannel _mediaEvents =
      EventChannel('com.ioslauncher/media');
  static const EventChannel _shadeEvents =
      EventChannel('com.ioslauncher/shade');
  static const EventChannel _voiceEvents =
      EventChannel('com.ioslauncher/voice');

  static Stream<NotificationSnapshot> notificationStream() {
    return _notifEvents.receiveBroadcastStream().map(_parseSnapshot);
  }

  static Stream<IosMediaState> mediaStream() {
    return _mediaEvents.receiveBroadcastStream().map((raw) {
      if (raw is Map) return IosMediaState.fromMap(raw);
      return const IosMediaState();
    });
  }

  static Stream<JsonRecord> voiceEventStream() {
    return _voiceEvents.receiveBroadcastStream().map((raw) {
      if (raw is Map) return Map<String, dynamic>.from(raw);
      return <String, dynamic>{};
    });
  }

  static Stream<String> shadeEventStream() {
    return _shadeEvents
        .receiveBroadcastStream()
        .map((event) => event?.toString() ?? '')
        .where((s) => s.isNotEmpty);
  }

  static NotificationSnapshot _parseSnapshot(dynamic raw) {
    final list = <IosNotificationItem>[];
    final badges = <String, int>{};
    if (raw is Map) {
      final rawList = raw['notifications'];
      if (rawList is List) {
        for (final item in rawList) {
          if (item is Map) {
            list.add(IosNotificationItem.fromMap(item));
          }
        }
      }
      final rawBadges = raw['badges'];
      if (rawBadges is Map) {
        rawBadges.forEach((k, v) {
          if (k is String && v is int) {
            badges[k] = v;
          }
        });
      }
    }
    return NotificationSnapshot(notifications: list, badges: badges);
  }

  static JsonRecordList _toRecordList(DynamicList? raw) {
    if (raw == null) return [];
    final items = <JsonRecord>[];
    for (final item in raw) {
      if (item is Map) {
        items.add(Map<String, dynamic>.from(item));
      }
    }
    return items;
  }

  static Future<bool> isDefaultLauncher() async {
    try {
      return await _channel.invokeMethod<bool>('isDefaultLauncher') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestDefaultLauncher() async {
    try {
      await _channel.invokeMethod<void>('requestDefaultLauncher');
    } catch (_) {}
  }

  static Future<void> setHideSystemStatusBar(bool hide) async {
    try {
      await _channel.invokeMethod<void>('setHideSystemStatusBar', {'hide': hide});
    } catch (_) {}
  }

  static Future<bool> isNotificationListenerEnabled() async {
    try {
      return await _channel.invokeMethod<bool>('isNotificationListenerEnabled') ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openNotificationListenerSettings() async {
    try {
      await _channel.invokeMethod<void>('openNotificationListenerSettings');
    } catch (_) {}
  }

  static Future<bool> canWriteSettings() async {
    try {
      return await _channel.invokeMethod<bool>('canWriteSettings') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openWriteSettings() async {
    try {
      await _channel.invokeMethod<void>('openWriteSettings');
    } catch (_) {}
  }

  static Future<bool> canDrawOverlays() async {
    try {
      return await _channel.invokeMethod<bool>('canDrawOverlays') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openOverlaySettings() async {
    try {
      await _channel.invokeMethod<void>('openOverlaySettings');
    } catch (_) {}
  }

  static Future<bool> hasUsageStatsPermission() async {
    try {
      return await _channel.invokeMethod<bool>('hasUsageStatsPermission') ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openUsageStatsSettings() async {
    try {
      await _channel.invokeMethod<void>('openUsageStatsSettings');
    } catch (_) {}
  }

  static Future<void> openInternetPanel() async {
    try {
      await _channel.invokeMethod<void>('openInternetPanel');
    } catch (_) {}
  }

  static Future<IosMediaState> getMediaState() async {
    try {
      final raw = await _channel.invokeMethod<dynamic>('getMediaState');
      if (raw is Map) return IosMediaState.fromMap(raw);
    } catch (_) {}
    return const IosMediaState();
  }

  static Future<bool> mediaPlayPause() async {
    try {
      return await _channel.invokeMethod<bool>('mediaPlayPause') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> mediaNext() async {
    try {
      return await _channel.invokeMethod<bool>('mediaNext') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> mediaPrevious() async {
    try {
      return await _channel.invokeMethod<bool>('mediaPrevious') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openMediaApp() async {
    try {
      return await _channel.invokeMethod<bool>('openMediaApp') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> startOverlayService({
    required bool controlCenter,
    required bool notificationCenter,
    required bool dynamicIsland,
    required bool lockScreen,
  }) async {
    try {
      return await _channel.invokeMethod<bool>('startOverlayService', {
            'controlCenter': controlCenter,
            'notificationCenter': notificationCenter,
            'dynamicIsland': dynamicIsland,
            'lockScreen': lockScreen,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> stopOverlayService() async {
    try {
      await _channel.invokeMethod<void>('stopOverlayService');
    } catch (_) {}
  }

  static Future<bool> isOverlayServiceRunning() async {
    try {
      return await _channel.invokeMethod<bool>('isOverlayServiceRunning') ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<NotificationSnapshot> getActiveNotifications() async {
    try {
      final raw = await _channel.invokeMethod<dynamic>('getActiveNotifications');
      return _parseSnapshot(raw);
    } catch (_) {
      return const NotificationSnapshot(notifications: [], badges: {});
    }
  }

  static Future<void> dismissNotification(String key) async {
    try {
      await _channel.invokeMethod<void>('dismissNotification', {'key': key});
    } catch (_) {}
  }

  static Future<void> dismissAllNotifications() async {
    try {
      await _channel.invokeMethod<void>('dismissAllNotifications');
    } catch (_) {}
  }

  static Future<bool> openNotification(String key) async {
    try {
      return await _channel.invokeMethod<bool>('openNotification', {'key': key}) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<InstalledAppList> getInstalledApps() async {
    try {
      final result = await _channel.invokeMethod<DynamicList>('getInstalledApps');
      if (result == null) return [];
      final apps = <InstalledApp>[];
      for (final item in result) {
        if (item is Map) {
          apps.add(InstalledApp.fromMap(item));
        }
      }
      return apps;
    } catch (_) {
      return [];
    }
  }

  static Future<bool> launchApp(String packageName) async {
    try {
      return await _channel.invokeMethod<bool>(
            'launchApp',
            {'packageName': packageName},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openAppInfo(String packageName) async {
    try {
      await _channel.invokeMethod<void>('openAppInfo', {'packageName': packageName});
    } catch (_) {}
  }

  static Future<void> uninstallApp(String packageName) async {
    try {
      await _channel.invokeMethod<void>('uninstallApp', {'packageName': packageName});
    } catch (_) {}
  }

  static Future<bool> toggleTorch(bool enable) async {
    try {
      return await _channel.invokeMethod<bool>('toggleTorch', {'enable': enable}) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<BatteryStatus> getBatteryInfo() async {
    try {
      final raw = await _channel.invokeMethod<dynamic>('getBatteryInfo');
      if (raw is Map) {
        return {
          'level': (raw['level'] as int?) ?? 100,
          'isCharging': (raw['isCharging'] as bool?) ?? false,
        };
      }
      return {'level': 100, 'isCharging': false};
    } catch (_) {
      return {'level': 100, 'isCharging': false};
    }
  }

  static Future<HardwareState> getHardwareState() async {
    try {
      final raw = await _channel.invokeMethod<dynamic>('getHardwareState');
      if (raw is Map) {
        return Map<String, dynamic>.from(raw);
      }
    } catch (_) {}
    return {
      'wifi': true,
      'bluetooth': false,
      'airplane': false,
      'autoRotate': false,
      'silent': false,
      'brightness': 0.75,
      'volume': 0.5,
      'canWriteSettings': false,
      'notifListenerEnabled': false,
      'usageStatsEnabled': false,
    };
  }

  static Future<double> getVolume() async {
    try {
      return await _channel.invokeMethod<double>('getVolume') ?? 0.5;
    } catch (_) {
      return 0.5;
    }
  }

  static Future<void> setVolume(double value) async {
    try {
      await _channel.invokeMethod<void>('setVolume', {'value': value.clamp(0.0, 1.0)});
    } catch (_) {}
  }

  static Future<bool> setSystemBrightness(double value) async {
    try {
      return await _channel.invokeMethod<bool>(
            'setSystemBrightness',
            {'value': value.clamp(0.05, 1.0)},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> setAutoRotate(bool enable) async {
    try {
      return await _channel.invokeMethod<bool>('setAutoRotate', {'enable': enable}) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> toggleSilentMode() async {
    try {
      return await _channel.invokeMethod<bool>('toggleSilentMode') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openSystemSettings(String target) async {
    try {
      await _channel.invokeMethod<void>('openSystemSettings', {'target': target});
    } catch (_) {}
  }

  static Future<JsonRecord> getDeviceInfo() async {
    try {
      final raw = await _channel.invokeMethod<dynamic>('getDeviceInfo');
      if (raw is Map) return Map<String, dynamic>.from(raw);
    } catch (_) {}
    return {
      'deviceName': 'Android Phone',
      'androidVersion': '14',
      'sdkInt': 34,
      'totalStorageGb': 128.0,
      'availableStorageGb': 64.0,
    };
  }

  static Future<bool> dispatchMediaKey(String action) async {
    try {
      return await _channel.invokeMethod<bool>(
            'dispatchMediaKey',
            {'action': action},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<JsonRecordList> getContacts() async {
    try {
      final raw = await _channel.invokeMethod<DynamicList>('getContacts');
      return _toRecordList(raw);
    } catch (_) {
      return [];
    }
  }

  static Future<JsonRecordList> getCallLogs() async {
    try {
      final raw = await _channel.invokeMethod<DynamicList>('getCallLogs');
      return _toRecordList(raw);
    } catch (_) {
      return [];
    }
  }

  static Future<bool> placePhoneCall(String number, {bool direct = false}) async {
    try {
      return await _channel.invokeMethod<bool>(
            'placePhoneCall',
            {'number': number, 'direct': direct},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<JsonRecordList> getSmsMessages() async {
    try {
      final raw = await _channel.invokeMethod<DynamicList>('getSmsMessages');
      return _toRecordList(raw);
    } catch (_) {
      return [];
    }
  }

  static Future<bool> sendSms(String address, String body) async {
    try {
      return await _channel.invokeMethod<bool>(
            'sendSms',
            {'address': address, 'body': body},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<JsonRecordList> getDevicePhotos() async {
    try {
      final raw = await _channel.invokeMethod<DynamicList>('getDevicePhotos');
      return _toRecordList(raw);
    } catch (_) {
      return [];
    }
  }

  static Future<bool> savePhotoToGallery(String filePath) async {
    try {
      return await _channel.invokeMethod<bool>(
            'savePhotoToGallery',
            {'filePath': filePath},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> setSystemAlarm({
    required int hour,
    required int minute,
    required String label,
  }) async {
    try {
      return await _channel.invokeMethod<bool>(
            'setSystemAlarm',
            {'hour': hour, 'minute': minute, 'label': label},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setLockScreenOpen(bool open) async {
    try {
      await _channel.invokeMethod<void>('setLockScreenOpen', {'open': open});
    } catch (_) {}
  }

  static Future<void> openSecuritySettings() async {
    try {
      await _channel.invokeMethod<void>('openSecuritySettings');
    } catch (_) {}
  }

  static Future<void> dismissRecentApp(String packageName) async {
    try {
      await _channel.invokeMethod<void>(
        'dismissRecentApp',
        {'packageName': packageName},
      );
    } catch (_) {}
  }

  static Future<void> configureVoice({
    required String wakeWord,
    required bool alwaysListen,
    double speechRate = 1.04,
    double pitch = 1.0,
  }) async {
    try {
      await _channel.invokeMethod<void>('configureVoice', {
        'wakeWord': wakeWord,
        'alwaysListen': alwaysListen,
        'speechRate': speechRate,
        'pitch': pitch,
      });
    } catch (_) {}
  }

  static Future<void> startVoiceCommand() async {
    try {
      await _channel.invokeMethod<void>('startVoiceCommand');
    } catch (_) {}
  }

  static Future<void> stopVoiceListening() async {
    try {
      await _channel.invokeMethod<void>('stopVoiceListening');
    } catch (_) {}
  }

  static Future<void> speakText(
    String text, {
    bool listenAfter = false,
  }) async {
    try {
      await _channel.invokeMethod<void>('speakText', {
        'text': text,
        'listenAfter': listenAfter,
      });
    } catch (_) {}
  }

  static Future<void> stopSpeaking() async {
    try {
      await _channel.invokeMethod<void>('stopSpeaking');
    } catch (_) {}
  }

  static Future<bool> isAccessibilityEnabled() async {
    try {
      return await _channel.invokeMethod<bool>('isAccessibilityEnabled') ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openAccessibilitySettings() async {
    try {
      await _channel.invokeMethod<void>('openAccessibilitySettings');
    } catch (_) {}
  }

  static Future<bool> performGlobalAction(String action) async {
    try {
      return await _channel.invokeMethod<bool>(
            'performGlobalAction',
            {'action': action},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> setSystemTimer({
    required int seconds,
    required String label,
  }) async {
    try {
      return await _channel.invokeMethod<bool>(
            'setSystemTimer',
            {'seconds': seconds, 'label': label},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openWebSearch({
    required String query,
    String engine = 'google',
  }) async {
    try {
      return await _channel.invokeMethod<bool>(
            'openWebSearch',
            {'query': query, 'engine': engine},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }
}
