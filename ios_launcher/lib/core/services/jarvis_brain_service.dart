import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../models/installed_app.dart';
import '../../models/ios_notification.dart';
import '../../providers/apps_provider.dart';
import '../../providers/launcher_provider.dart';
import '../../screens/ios_apps/ios_apps_router.dart';
import 'native_launcher_service.dart';

class JarvisTurnResult {
  final String reply;
  final bool followUpListen;
  final String? actionBadge;
  final List<IosNotificationItem> highlightedNotifications;
  final String? focusedAppName;
  final String? focusedNotifKey;
  final bool awaitingNotifSelection;

  const JarvisTurnResult({
    required this.reply,
    this.followUpListen = false,
    this.actionBadge,
    this.highlightedNotifications = const [],
    this.focusedAppName,
    this.focusedNotifKey,
    this.awaitingNotifSelection = false,
  });
}

class JarvisBrainService {
  static Future<JarvisTurnResult> processCommand({
    required String rawCommand,
    required LauncherProvider launcher,
    required AppsProvider apps,
    BuildContext? context,
    bool awaitingNotifSelection = false,
    String? focusedAppName,
    String? focusedNotifKey,
  }) async {
    final cleaned = _stripWakePrefix(rawCommand, launcher.assistantName);
    final q = cleaned.toLowerCase().trim();

    if (q.isEmpty) {
      return JarvisTurnResult(
        reply: 'Yes? How can I help you?',
        followUpListen: true,
        actionBadge: launcher.assistantName,
      );
    }

    // -------------------------------------------------------------------------
    // 1. MULTI-TURN NOTIFICATION FOLLOW-UPS (Open / Clear / Next / Specific App)
    // -------------------------------------------------------------------------
    if (focusedNotifKey != null &&
        _matchesAny(q, ['open it', 'open that', 'open notification', 'reply'])) {
      await apps.openNotification(focusedNotifKey);
      return JarvisTurnResult(
        reply: 'Opening ${focusedAppName ?? 'notification'}.',
        actionBadge: 'Opened App',
      );
    }

    if (focusedNotifKey != null &&
        _matchesAny(q, ['clear it', 'dismiss it', 'delete it', 'remove it'])) {
      await apps.dismissNotification(focusedNotifKey);
      return const JarvisTurnResult(
        reply: 'Notification cleared.',
        actionBadge: 'Cleared',
      );
    }

    if (_matchesAny(q, [
      'clear all notifications',
      'dismiss all notifications',
      'clear notifications',
      'delete all notifications',
    ])) {
      await apps.dismissAllNotifications();
      return const JarvisTurnResult(
        reply: 'All notifications cleared.',
        actionBadge: 'Cleared All',
      );
    }

    // Check if user asks about notifications or replies with an app name during follow-up
    final isNotifQuery = _matchesAny(q, [
      'notification',
      'notifications',
      'alerts',
      'unread',
      'who messaged',
      'any message',
      'check messages',
    ]);

    if (isNotifQuery || awaitingNotifSelection || focusedAppName != null) {
      final notifs = apps.notifications;

      // Check if user named a specific app that has notifications
      final matchedAppNotifs = _findNotificationsForQuery(q, notifs);
      if (matchedAppNotifs.isNotEmpty) {
        return _buildAppNotificationDetails(matchedAppNotifs);
      }

      if (q == 'read all' || q == 'read them' || q == 'details' || q == 'read it') {
        if (focusedAppName != null) {
          final focusedList = notifs
              .where(
                (n) => n.appName.toLowerCase() == focusedAppName.toLowerCase(),
              )
              .toList();
          if (focusedList.isNotEmpty) {
            return _buildAppNotificationDetails(focusedList);
          }
        }
        if (notifs.isNotEmpty) {
          return _buildAllNotificationsSummary(notifs, readBodies: true);
        }
      }

      if (isNotifQuery) {
        if (!apps.notifListenerEnabled) {
          await NativeLauncherService.openNotificationListenerSettings();
          return const JarvisTurnResult(
            reply:
                'Notification access is off. I opened settings so you can enable it.',
            actionBadge: 'Permission Needed',
          );
        }
        if (notifs.isEmpty) {
          return const JarvisTurnResult(
            reply: 'You have zero active notifications right now.',
            actionBadge: 'No Alerts',
          );
        }
        return _buildAllNotificationsSummary(notifs, readBodies: false);
      }
    }

    // -------------------------------------------------------------------------
    // 2. JARVIS SYSTEM ACCESSIBILITY ACTIONS (Lock, Screenshot, Home, Back, Recents)
    // -------------------------------------------------------------------------
    if (_matchesAny(q, ['take a screenshot', 'screenshot', 'capture screen'])) {
      final ok = await NativeLauncherService.performGlobalAction('screenshot');
      if (ok) {
        return const JarvisTurnResult(
          reply: 'Screenshot captured.',
          actionBadge: 'Screenshot',
        );
      }
      await NativeLauncherService.openAccessibilitySettings();
      return const JarvisTurnResult(
        reply:
            'Enable iOS Switch Voice Control in Accessibility Settings to take screenshots by voice.',
        actionBadge: 'Accessibility',
      );
    }

    if (_matchesAny(q, ['lock screen', 'lock the phone', 'lock phone', 'sleep'])) {
      final ok = await NativeLauncherService.performGlobalAction('lock');
      if (ok) {
        return const JarvisTurnResult(
          reply: 'Locking device.',
          actionBadge: 'Locked',
        );
      }
      await NativeLauncherService.openAccessibilitySettings();
      return const JarvisTurnResult(
        reply:
            'Enable iOS Switch Voice Control in Accessibility Settings so I can lock your screen.',
        actionBadge: 'Accessibility',
      );
    }

    if (_matchesAny(q, ['go home', 'home screen', 'back to home'])) {
      await NativeLauncherService.performGlobalAction('home');
      return const JarvisTurnResult(
        reply: 'Going to Home Screen.',
        actionBadge: 'Home',
      );
    }

    if (q == 'go back' || q == 'back') {
      await NativeLauncherService.performGlobalAction('back');
      return const JarvisTurnResult(
        reply: 'Done.',
        actionBadge: 'Back',
      );
    }

    if (_matchesAny(q, ['recent apps', 'open recents', 'app switcher'])) {
      await NativeLauncherService.performGlobalAction('recents');
      return const JarvisTurnResult(
        reply: 'Opening recent apps.',
        actionBadge: 'Recents',
      );
    }

    // -------------------------------------------------------------------------
    // 3. HARDWARE & QUICK CONTROLS (Torch, Brightness, Volume, Silent, Rotate, Wi-Fi, BT)
    // -------------------------------------------------------------------------
    if (_matchesAny(q, ['flashlight', 'torch', 'flash light'])) {
      final turnOff = _matchesAny(q, ['off', 'disable', 'stop', 'close']);
      final turnOn = _matchesAny(q, ['on', 'enable', 'start', 'open']);
      final target = turnOff ? false : (turnOn ? true : !apps.torchOn);
      if (apps.torchOn != target) {
        await apps.toggleTorch();
      }
      return JarvisTurnResult(
        reply: target ? 'Flashlight is on.' : 'Flashlight turned off.',
        actionBadge: target ? 'Torch On' : 'Torch Off',
      );
    }

    if (q.contains('brightness')) {
      if (!apps.canWriteSettings) {
        await NativeLauncherService.openWriteSettings();
        return const JarvisTurnResult(
          reply:
              'Please allow Modify System Settings so I can adjust screen brightness.',
          actionBadge: 'System Settings',
        );
      }
      final pct = _extractPercentage(q);
      double next = apps.brightness;
      if (pct != null) {
        next = (pct / 100.0).clamp(0.05, 1.0);
      } else if (_matchesAny(q, ['max', 'full', '100'])) {
        next = 1.0;
      } else if (_matchesAny(q, ['min', 'low', 'dim'])) {
        next = 0.15;
      } else if (_matchesAny(q, ['up', 'increase', 'higher', 'brighter'])) {
        next = (apps.brightness + 0.25).clamp(0.05, 1.0);
      } else if (_matchesAny(q, ['down', 'decrease', 'lower', 'darker'])) {
        next = (apps.brightness - 0.25).clamp(0.05, 1.0);
      }
      await apps.updateBrightness(next);
      return JarvisTurnResult(
        reply: 'Brightness set to ${(next * 100).round()} percent.',
        actionBadge: 'Brightness ${(next * 100).round()}%',
      );
    }

    if (q.contains('volume') || _matchesAny(q, ['mute', 'unmute', 'silent'])) {
      if (_matchesAny(q, ['silent', 'vibrate', 'mute'])) {
        if (!apps.silentEnabled) await apps.toggleSilentMode();
        await apps.updateVolume(0.0);
        return const JarvisTurnResult(
          reply: 'Phone set to silent mode.',
          actionBadge: 'Silent Mode',
        );
      }
      if (_matchesAny(q, ['unmute', 'ring', 'normal'])) {
        if (apps.silentEnabled) await apps.toggleSilentMode();
        if (apps.volume < 0.3) await apps.updateVolume(0.6);
        return const JarvisTurnResult(
          reply: 'Ringer and volume restored.',
          actionBadge: 'Ringer On',
        );
      }
      final pct = _extractPercentage(q);
      double next = apps.volume;
      if (pct != null) {
        next = (pct / 100.0).clamp(0.0, 1.0);
      } else if (_matchesAny(q, ['max', 'full'])) {
        next = 1.0;
      } else if (_matchesAny(q, ['up', 'increase', 'louder', 'higher'])) {
        next = (apps.volume + 0.2).clamp(0.0, 1.0);
      } else if (_matchesAny(q, ['down', 'decrease', 'quieter', 'lower'])) {
        next = (apps.volume - 0.2).clamp(0.0, 1.0);
      }
      await apps.updateVolume(next);
      return JarvisTurnResult(
        reply: 'Volume set to ${(next * 100).round()} percent.',
        actionBadge: 'Volume ${(next * 100).round()}%',
      );
    }

    if (_matchesAny(q, ['auto rotate', 'rotation', 'orientation'])) {
      if (!apps.canWriteSettings) {
        await NativeLauncherService.openWriteSettings();
        return const JarvisTurnResult(
          reply: 'Please grant Modify System Settings to toggle rotation.',
          actionBadge: 'System Settings',
        );
      }
      await apps.toggleAutoRotate();
      return JarvisTurnResult(
        reply: apps.autoRotateEnabled
            ? 'Auto-rotate enabled.'
            : 'Portrait orientation locked.',
        actionBadge: apps.autoRotateEnabled ? 'Rotate On' : 'Rotate Locked',
      );
    }

    if (_matchesAny(q, ['wi-fi', 'wifi', 'internet', 'mobile data'])) {
      await NativeLauncherService.openInternetPanel();
      return const JarvisTurnResult(
        reply: 'Opened internet and Wi-Fi controls.',
        actionBadge: 'Internet Panel',
      );
    }

    if (q.contains('bluetooth')) {
      await NativeLauncherService.openSystemSettings('bluetooth');
      return const JarvisTurnResult(
        reply: 'Opening Bluetooth settings.',
        actionBadge: 'Bluetooth',
      );
    }

    if (q.contains('airplane')) {
      await NativeLauncherService.openSystemSettings('airplane');
      return const JarvisTurnResult(
        reply: 'Opening Airplane Mode settings.',
        actionBadge: 'Airplane Mode',
      );
    }

    // -------------------------------------------------------------------------
    // 4. MEDIA PLAYBACK (Play, Pause, Next, Previous, What's Playing)
    // -------------------------------------------------------------------------
    if (_matchesAny(q, [
      'what song',
      'what is playing',
      'what\'s playing',
      'current track',
      'current song',
    ])) {
      final m = apps.mediaState;
      if (m.hasActive && m.title.isNotEmpty) {
        return JarvisTurnResult(
          reply: 'Currently playing ${m.title} by ${m.artist}.',
          actionBadge: 'Now Playing',
        );
      }
      return const JarvisTurnResult(
        reply: 'Nothing is playing right now.',
        actionBadge: 'Media Idle',
      );
    }

    if (_matchesAny(q, ['next song', 'next track', 'skip song', 'skip track'])) {
      await apps.mediaControl('next');
      return const JarvisTurnResult(
        reply: 'Skipped to the next track.',
        actionBadge: 'Next Track',
      );
    }

    if (_matchesAny(q, ['previous song', 'previous track', 'last song'])) {
      await apps.mediaControl('previous');
      return const JarvisTurnResult(
        reply: 'Playing previous track.',
        actionBadge: 'Previous Track',
      );
    }

    if (_matchesAny(q, ['pause music', 'pause song', 'stop music', 'pause'])) {
      await apps.mediaControl('play_pause');
      return const JarvisTurnResult(
        reply: 'Playback paused.',
        actionBadge: 'Paused',
      );
    }

    if (_matchesAny(q, ['play music', 'resume music', 'resume song', 'play'])) {
      if (q.startsWith('play ') && q.length > 5 && !q.contains('music')) {
        final songQuery = cleaned.substring(5).trim();
        await NativeLauncherService.openWebSearch(
          query: songQuery,
          engine: 'youtube',
        );
        return JarvisTurnResult(
          reply: 'Playing $songQuery on YouTube.',
          actionBadge: 'YouTube Music',
        );
      }
      await apps.mediaControl('play_pause');
      return const JarvisTurnResult(
        reply: 'Resuming playback.',
        actionBadge: 'Playing',
      );
    }

    // -------------------------------------------------------------------------
    // 5. PHONE CALLS & SMS MESSAGING
    // -------------------------------------------------------------------------
    if (q.startsWith('call ') || q.startsWith('dial ')) {
      final target = cleaned.replaceFirst(RegExp(r'^(call|dial)\s+', caseSensitive: false), '').trim();
      if (target.isNotEmpty) {
        final digitOnly = target.replaceAll(RegExp(r'[^0-9+]'), '');
        if (digitOnly.length >= 3 &&
            digitOnly.length >= target.replaceAll(' ', '').length - 1) {
          await Permission.phone.request();
          await NativeLauncherService.placePhoneCall(digitOnly, direct: true);
          return JarvisTurnResult(
            reply: 'Calling $digitOnly.',
            actionBadge: 'Calling',
          );
        }

        await Permission.contacts.request();
        final contacts = await NativeLauncherService.getContacts();
        final match = contacts.where(
          (c) => ((c['name'] as String?) ?? '')
              .toLowerCase()
              .contains(target.toLowerCase()),
        );
        if (match.isNotEmpty) {
          final contact = match.first;
          final cName = (contact['name'] as String?) ?? target;
          final cNum = (contact['number'] as String?) ?? '';
          await Permission.phone.request();
          await NativeLauncherService.placePhoneCall(cNum, direct: true);
          return JarvisTurnResult(
            reply: 'Calling $cName.',
            actionBadge: 'Calling $cName',
          );
        }
        return JarvisTurnResult(
          reply: 'I could not find $target in your contacts.',
          followUpListen: true,
          actionBadge: 'Contact Not Found',
        );
      }
    }

    if (_matchesAny(q, ['send message to ', 'message ', 'text ', 'sms '])) {
      final smsMatch = RegExp(
        r'^(?:send\s+(?:a\s+)?(?:message|text|sms)\s+to|message|text|sms)\s+(.+?)\s+(?:saying|that|message)\s+(.+)$',
        caseSensitive: false,
      ).firstMatch(cleaned);

      if (smsMatch != null) {
        final recipient = smsMatch.group(1)!.trim();
        final body = smsMatch.group(2)!.trim();
        await [Permission.contacts, Permission.sms].request();
        final contacts = await NativeLauncherService.getContacts();
        final found = contacts.where(
          (c) => ((c['name'] as String?) ?? '')
              .toLowerCase()
              .contains(recipient.toLowerCase()),
        );
        if (found.isNotEmpty) {
          final cName = (found.first['name'] as String?) ?? recipient;
          final cNum = (found.first['number'] as String?) ?? '';
          final ok = await NativeLauncherService.sendSms(cNum, body);
          return JarvisTurnResult(
            reply: ok
                ? 'Sent message to $cName: $body'
                : 'Could not send message to $cName.',
            actionBadge: 'Message Sent',
          );
        }
        return JarvisTurnResult(
          reply: 'I could not find $recipient in your contacts.',
          actionBadge: 'Not Found',
        );
      }
    }

    // -------------------------------------------------------------------------
    // 6. ALARMS, TIMERS, NOTES & REMINDERS
    // -------------------------------------------------------------------------
    if (q.contains('timer')) {
      final secs = _extractDurationSeconds(q);
      if (secs > 0) {
        await NativeLauncherService.setSystemTimer(
          seconds: secs,
          label: 'Jarvis Timer',
        );
        return JarvisTurnResult(
          reply: 'Timer set for ${_formatDurationWords(secs)}.',
          actionBadge: 'Timer Set',
        );
      }
    }

    if (q.contains('alarm')) {
      final hm = _extractHourMinute(q);
      if (hm != null) {
        await NativeLauncherService.setSystemAlarm(
          hour: hm.$1,
          minute: hm.$2,
          label: 'Jarvis Alarm',
        );
        final formatted = DateFormat('h:mm a').format(
          DateTime(2026, 1, 1, hm.$1, hm.$2),
        );
        return JarvisTurnResult(
          reply: 'Alarm set for $formatted.',
          actionBadge: 'Alarm $formatted',
        );
      }
    }

    if (_matchesAny(q, ['take a note', 'create note', 'new note', 'note that', 'write down'])) {
      final body = cleaned
          .replaceFirst(
            RegExp(
              r'^(?:take\s+a\s+note|create\s+(?:a\s+)?note|new\s+note|note\s+that|write\s+down)\s*',
              caseSensitive: false,
            ),
            '',
          )
          .trim();
      if (body.isNotEmpty) {
        await launcher.saveNote(title: '', body: body);
        return JarvisTurnResult(
          reply: 'Saved to Notes: $body',
          actionBadge: 'Note Saved',
        );
      }
    }

    if (_matchesAny(q, ['remind me', 'add reminder', 'add a reminder'])) {
      final task = cleaned
          .replaceFirst(
            RegExp(
              r'^(?:remind\s+me\s+(?:to\s+)?|add\s+(?:a\s+)?reminder\s+(?:to\s+)?)',
              caseSensitive: false,
            ),
            '',
          )
          .trim();
      if (task.isNotEmpty) {
        await launcher.addReminder(task);
        return JarvisTurnResult(
          reply: 'Added reminder: $task',
          actionBadge: 'Reminder Added',
        );
      }
    }

    // -------------------------------------------------------------------------
    // 7. WEATHER, BATTERY, TIME & DATE
    // -------------------------------------------------------------------------
    if (_matchesAny(q, ['weather', 'temperature', 'forecast', 'outside'])) {
      await apps.refreshWeather(requestPermission: true);
      final w = apps.weather;
      if (w != null) {
        return JarvisTurnResult(
          reply:
              'In ${w.city}, it is currently ${w.currentTemp} degrees and ${w.condition}, with a high of ${w.highTemp} and a low of ${w.lowTemp}.',
          actionBadge: '${w.currentTemp}° ${w.city}',
        );
      }
      return const JarvisTurnResult(
        reply: 'Fetching live weather forecast.',
        actionBadge: 'Weather',
      );
    }

    if (_matchesAny(q, ['battery', 'charge', 'power level'])) {
      return JarvisTurnResult(
        reply:
            'Battery is at ${apps.batteryLevel} percent${apps.isCharging ? ' and currently charging' : ''}.',
        actionBadge: 'Battery ${apps.batteryLevel}%',
      );
    }

    if (_matchesAny(q, ['what time', 'current time', 'tell me the time', 'time is it'])) {
      final nowStr = DateFormat('h:mm a').format(DateTime.now());
      return JarvisTurnResult(
        reply: 'It is $nowStr.',
        actionBadge: nowStr,
      );
    }

    if (_matchesAny(q, ['what date', 'today\'s date', 'what day is it', 'today date'])) {
      final dateStr = DateFormat('EEEE, MMMM d').format(DateTime.now());
      return JarvisTurnResult(
        reply: 'Today is $dateStr.',
        actionBadge: dateStr,
      );
    }

    // -------------------------------------------------------------------------
    // 8. WEB & YOUTUBE SEARCH
    // -------------------------------------------------------------------------
    if (q.contains('youtube') && _matchesAny(q, ['search', 'find', 'look up'])) {
      final query = cleaned
          .replaceAll(
            RegExp(r'(search|find|look up|on youtube|youtube|for)', caseSensitive: false),
            '',
          )
          .trim();
      if (query.isNotEmpty) {
        await NativeLauncherService.openWebSearch(
          query: query,
          engine: 'youtube',
        );
        return JarvisTurnResult(
          reply: 'Searching YouTube for $query.',
          actionBadge: 'YouTube Search',
        );
      }
    }

    if (_matchesAny(q, ['search for ', 'google ', 'search google for ', 'look up '])) {
      final query = cleaned
          .replaceFirst(
            RegExp(
              r'^(?:search\s+google\s+for|search\s+for|google|look\s+up)\s+',
              caseSensitive: false,
            ),
            '',
          )
          .trim();
      if (query.isNotEmpty) {
        await NativeLauncherService.openWebSearch(
          query: query,
          engine: 'google',
        );
        return JarvisTurnResult(
          reply: 'Searching Google for $query.',
          actionBadge: 'Web Search',
        );
      }
    }

    // -------------------------------------------------------------------------
    // 9. OPEN BUILT-IN iOS APPS OR ANY INSTALLED ANDROID APP
    // -------------------------------------------------------------------------
    if (_matchesAny(q, ['open ', 'launch ', 'start '])) {
      final target = cleaned
          .replaceFirst(
            RegExp(r'^(?:open|launch|start)\s+', caseSensitive: false),
            '',
          )
          .trim()
          .toLowerCase();

      if (context != null && context.mounted) {
        if (target == 'weather') {
          IosAppsRouter.openWeather(context);
          return const JarvisTurnResult(
            reply: 'Opening Weather.',
            actionBadge: 'Weather',
          );
        }
        if (target == 'notes' || target == 'note') {
          IosAppsRouter.openNotes(context);
          return const JarvisTurnResult(
            reply: 'Opening Notes.',
            actionBadge: 'Notes',
          );
        }
        if (target == 'reminders' || target == 'reminder') {
          IosAppsRouter.openReminders(context);
          return const JarvisTurnResult(
            reply: 'Opening Reminders.',
            actionBadge: 'Reminders',
          );
        }
        if (target == 'clock' || target == 'alarms' || target == 'alarm') {
          IosAppsRouter.openClock(context);
          return const JarvisTurnResult(
            reply: 'Opening Clock.',
            actionBadge: 'Clock',
          );
        }
        if (target == 'calculator') {
          IosAppsRouter.openCalculator(context);
          return const JarvisTurnResult(
            reply: 'Opening Calculator.',
            actionBadge: 'Calculator',
          );
        }
        if (target == 'camera') {
          IosAppsRouter.openCamera(context);
          return const JarvisTurnResult(
            reply: 'Opening Camera.',
            actionBadge: 'Camera',
          );
        }
        if (target == 'photos' || target == 'gallery') {
          IosAppsRouter.openPhotos(context);
          return const JarvisTurnResult(
            reply: 'Opening Photos.',
            actionBadge: 'Photos',
          );
        }
        if (target == 'phone' || target == 'dialer' || target == 'contacts') {
          IosAppsRouter.openPhone(context);
          return const JarvisTurnResult(
            reply: 'Opening Phone.',
            actionBadge: 'Phone',
          );
        }
        if (target == 'settings') {
          IosAppsRouter.openSettings(context);
          return const JarvisTurnResult(
            reply: 'Opening Settings.',
            actionBadge: 'Settings',
          );
        }
      }

      final match = _findBestInstalledApp(target, apps.apps);
      if (match != null) {
        if (context != null && context.mounted) {
          await IosAppsRouter.openApp(context, match);
        } else {
          await apps.launchApp(match.packageName);
        }
        return JarvisTurnResult(
          reply: 'Opening ${match.name}.',
          actionBadge: match.name,
        );
      }

      return JarvisTurnResult(
        reply: 'I couldn\'t find an app named $target.',
        actionBadge: 'App Not Found',
      );
    }

    // Fallback: check if user directly spoke an installed app name
    final directApp = _findBestInstalledApp(q, apps.apps, exactOnly: true);
    if (directApp != null) {
      if (context != null && context.mounted) {
        await IosAppsRouter.openApp(context, directApp);
      } else {
        await apps.launchApp(directApp.packageName);
      }
      return JarvisTurnResult(
        reply: 'Opening ${directApp.name}.',
        actionBadge: directApp.name,
      );
    }

    return JarvisTurnResult(
      reply:
          'I heard "$cleaned". You can ask me to check notifications, call a contact, open an app, control brightness or torch, or set a timer.',
      followUpListen: true,
      actionBadge: launcher.assistantName,
    );
  }

  static JarvisTurnResult _buildAllNotificationsSummary(
    List<IosNotificationItem> notifs, {
    required bool readBodies,
  }) {
    final counts = <String, int>{};
    final latestByApp = <String, IosNotificationItem>{};

    for (final n in notifs) {
      final app = n.appName.isNotEmpty ? n.appName : 'System';
      counts[app] = (counts[app] ?? 0) + 1;
      latestByApp.putIfAbsent(app, () => n);
    }

    final appNames = counts.keys.toList();
    if (appNames.length == 1) {
      final app = appNames.first;
      final items = notifs.where((n) => n.appName == app).toList();
      if (readBodies) return _buildAppNotificationDetails(items);
      return JarvisTurnResult(
        reply:
            'You have ${items.length} ${items.length == 1 ? 'notification' : 'notifications'} from $app. Would you like me to read the details?',
        followUpListen: true,
        actionBadge: '$app (${items.length})',
        highlightedNotifications: items,
        focusedAppName: app,
        focusedNotifKey: items.first.key,
        awaitingNotifSelection: true,
      );
    }

    final parts = appNames.take(5).map((app) {
      final c = counts[app]!;
      return '$c from $app';
    }).toList();

    final summary = parts.length > 1
        ? '${parts.sublist(0, parts.length - 1).join(', ')}, and ${parts.last}'
        : parts.first;

    if (readBodies) {
      final detailed = latestByApp.values.take(3).map((n) {
        final sender = n.title.isNotEmpty ? ' from ${n.title}' : '';
        final msg = n.text.isNotEmpty ? ': ${n.text}' : '';
        return '${n.appName}$sender$msg';
      }).join('. ');
      return JarvisTurnResult(
        reply: detailed,
        followUpListen: true,
        actionBadge: '${notifs.length} Alerts',
        highlightedNotifications: notifs.take(4).toList(),
        awaitingNotifSelection: true,
      );
    }

    return JarvisTurnResult(
      reply:
          'You have ${notifs.length} notifications: $summary. Which app would you like details on?',
      followUpListen: true,
      actionBadge: '${notifs.length} Alerts',
      highlightedNotifications: latestByApp.values.take(4).toList(),
      awaitingNotifSelection: true,
    );
  }

  static JarvisTurnResult _buildAppNotificationDetails(
    List<IosNotificationItem> items,
  ) {
    final first = items.first;
    final appName = first.appName;
    final spokenItems = items.take(3).map((n) {
      final titlePart = n.title.isNotEmpty ? '${n.title}: ' : '';
      final bodyPart = n.text.isNotEmpty ? n.text : 'No message preview';
      return '$titlePart$bodyPart';
    }).join('. Next, ');

    final prefix = items.length == 1
        ? 'From $appName, '
        : 'You have ${items.length} notifications from $appName. ';

    return JarvisTurnResult(
      reply: '$prefix$spokenItems. Say open it, clear it, or ask about another app.',
      followUpListen: true,
      actionBadge: appName,
      highlightedNotifications: items.take(4).toList(),
      focusedAppName: appName,
      focusedNotifKey: first.key,
      awaitingNotifSelection: true,
    );
  }

  static List<IosNotificationItem> _findNotificationsForQuery(
    String query,
    List<IosNotificationItem> notifs,
  ) {
    final matches = <IosNotificationItem>[];
    for (final n in notifs) {
      final app = n.appName.toLowerCase();
      if (app.length >= 2 && query.contains(app)) {
        matches.add(n);
      }
    }
    return matches;
  }

  static InstalledApp? _findBestInstalledApp(
    String target,
    List<InstalledApp> apps, {
    bool exactOnly = false,
  }) {
    if (target.isEmpty) return null;
    for (final a in apps) {
      if (a.name.trim().toLowerCase() == target) return a;
    }
    if (exactOnly) return null;
    for (final a in apps) {
      final n = a.name.trim().toLowerCase();
      if (n.startsWith(target) || n.contains(target)) return a;
    }
    return null;
  }

  static String _stripWakePrefix(String raw, String assistantName) {
    var s = raw.trim();
    final wake = assistantName.trim().toLowerCase();
    final pattern = RegExp(
      '^(?:hey|ok|okay|hi|hello)?\\s*(?:${RegExp.escape(wake)}|siri|jarvis)[,\\s.!?]*',
      caseSensitive: false,
    );
    s = s.replaceFirst(pattern, '').trim();
    return s;
  }

  static bool _matchesAny(String text, List<String> keywords) {
    for (final k in keywords) {
      if (text.contains(k)) return true;
    }
    return false;
  }

  static int? _extractPercentage(String text) {
    final m = RegExp(r'(\d{1,3})\s*%?').firstMatch(text);
    if (m == null) return null;
    return int.tryParse(m.group(1)!);
  }

  static int _extractDurationSeconds(String text) {
    final minMatch = RegExp(r'(\d+)\s*(?:minute|minutes|min|mins)').firstMatch(text);
    final secMatch = RegExp(r'(\d+)\s*(?:second|seconds|sec|secs)').firstMatch(text);
    final hrMatch = RegExp(r'(\d+)\s*(?:hour|hours|hr|hrs)').firstMatch(text);
    var total = 0;
    if (hrMatch != null) total += (int.tryParse(hrMatch.group(1)!) ?? 0) * 3600;
    if (minMatch != null) total += (int.tryParse(minMatch.group(1)!) ?? 0) * 60;
    if (secMatch != null) total += int.tryParse(secMatch.group(1)!) ?? 0;
    return total;
  }

  static String _formatDurationWords(int seconds) {
    if (seconds >= 3600) {
      final h = seconds ~/ 3600;
      return '$h ${h == 1 ? 'hour' : 'hours'}';
    }
    if (seconds >= 60) {
      final m = seconds ~/ 60;
      return '$m ${m == 1 ? 'minute' : 'minutes'}';
    }
    return '$seconds seconds';
  }

  static (int, int)? _extractHourMinute(String text) {
    final m = RegExp(r'(\d{1,2})(?::(\d{2}))?\s*(a\.?m\.?|p\.?m\.?)?').firstMatch(text);
    if (m == null) return null;
    var hour = int.tryParse(m.group(1)!) ?? 7;
    final minute = int.tryParse(m.group(2) ?? '0') ?? 0;
    final ampm = (m.group(3) ?? '').replaceAll('.', '').toLowerCase();
    if (ampm == 'pm' && hour < 12) hour += 12;
    if (ampm == 'am' && hour == 12) hour = 0;
    return (hour.clamp(0, 23), minute.clamp(0, 59));
  }
}
