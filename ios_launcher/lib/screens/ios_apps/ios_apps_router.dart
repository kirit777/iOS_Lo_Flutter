import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import '../../core/theme/ios_animations.dart';
import '../../models/installed_app.dart';
import '../../providers/apps_provider.dart';
import 'ios_calculator_app.dart';
import 'ios_camera_app.dart';
import 'ios_clock_app.dart';
import 'ios_messages_app.dart';
import 'ios_native_settings_app.dart';
import 'ios_phone_app.dart';
import 'ios_photos_app.dart';
import 'ios_weather_app.dart';
import 'ios_reminders_app.dart';
import 'ios_notes_app.dart';

class IosAppsRouter {
  static Future<bool> openApp(BuildContext context, InstalledApp app) async {
    final pkg = app.packageName.trim().toLowerCase();
    final name = app.name.trim().toLowerCase();

    if (name == 'phone' ||
        name == 'dialer' ||
        pkg == 'com.google.android.dialer' ||
        pkg == 'com.android.dialer' ||
        pkg == 'com.samsung.android.dialer') {
      await openPhone(context);
      return true;
    }

    if (name == 'messages' ||
        name == 'messaging' ||
        pkg == 'com.google.android.apps.messaging' ||
        pkg == 'com.android.mms' ||
        pkg == 'com.samsung.android.messaging') {
      await Navigator.of(context).push(
        IosAppLaunchRoute<void>(builder: (_) => const IosMessagesApp()),
      );
      return true;
    }

    if (name == 'photos' ||
        name == 'gallery' ||
        pkg == 'com.google.android.apps.photos' ||
        pkg == 'com.sec.android.gallery3d' ||
        pkg == 'com.miui.gallery') {
      await openPhotos(context);
      return true;
    }

    if (name == 'camera' ||
        pkg == 'com.android.camera' ||
        pkg == 'com.android.camera2' ||
        pkg == 'com.google.android.googlecamera' ||
        pkg == 'com.sec.android.app.camera') {
      await openCamera(context);
      return true;
    }

    if (name == 'settings' || pkg == 'com.android.settings') {
      await openSettings(context);
      return true;
    }

    if (name == 'notes' ||
        name == 'keep notes' ||
        name == 'samsung notes' ||
        pkg == 'com.google.android.keep' ||
        pkg == 'com.samsung.android.app.notes') {
      await openNotes(context);
      return true;
    }

    if (name == 'reminders') {
      await openReminders(context);
      return true;
    }

    if (name == 'weather') {
      await openWeather(context);
      return true;
    }

    if (name == 'clock' ||
        pkg == 'com.google.android.deskclock' ||
        pkg == 'com.android.deskclock' ||
        pkg == 'com.sec.android.app.clockpackage') {
      await openClock(context);
      return true;
    }

    if (name == 'calculator' ||
        pkg == 'com.google.android.calculator' ||
        pkg == 'com.android.calculator2' ||
        pkg == 'com.sec.android.app.popupcalculator') {
      await openCalculator(context);
      return true;
    }

    // All other apps (including Chrome/Browser, WhatsApp, YouTube, etc.) open natively
    await context.read<AppsProvider>().launchApp(app.packageName);
    return true;
  }

  static Future<void> openPhone(BuildContext context) async {
    await Navigator.of(context).push(
      IosAppLaunchRoute<void>(builder: (_) => const IosPhoneApp()),
    );
  }

  static Future<void> openPhotos(BuildContext context) async {
    await Navigator.of(context).push(
      IosAppLaunchRoute<void>(builder: (_) => const IosPhotosApp()),
    );
  }

  static Future<void> openCamera(BuildContext context) async {
    await Navigator.of(context).push(
      IosAppLaunchRoute<void>(builder: (_) => const IosCameraApp()),
    );
  }

  static Future<void> openWeather(BuildContext context) async {
    await Navigator.of(context).push(
      IosAppLaunchRoute<void>(builder: (_) => const IosWeatherApp()),
    );
  }

  static Future<void> openClock(BuildContext context) async {
    await Navigator.of(context).push(
      IosAppLaunchRoute<void>(builder: (_) => const IosClockApp()),
    );
  }

  static Future<void> openCalculator(BuildContext context) async {
    await Navigator.of(context).push(
      IosAppLaunchRoute<void>(builder: (_) => const IosCalculatorApp()),
    );
  }

  static Future<void> openSettings(BuildContext context) async {
    await Navigator.of(context).push(
      IosAppLaunchRoute<void>(builder: (_) => const IosNativeSettingsApp()),
    );
  }

  static Future<void> openNotes(
    BuildContext context, {
    String? noteId,
    bool openComposer = false,
  }) async {
    await Navigator.of(context).push(
      IosAppLaunchRoute<void>(
        builder: (_) => IosNotesApp(
          initialNoteId: noteId,
          openComposerOnLaunch: openComposer,
        ),
      ),
    );
  }

  static Future<void> openReminders(BuildContext context) async {
    await Navigator.of(context).push(
      IosAppLaunchRoute<void>(builder: (_) => const IosRemindersApp()),
    );
  }
}
