import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ios_launcher/main.dart';
import 'package:ios_launcher/providers/apps_provider.dart';
import 'package:ios_launcher/providers/launcher_provider.dart';
import 'package:ios_launcher/providers/voice_provider.dart';
import 'package:ios_launcher/screens/home/ios_home_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Home screen and Siri overlay render with zero exceptions', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'hasCompletedIntro': true,
      'voiceWakeEnabledV2': false,
    });

    final launcher = LauncherProvider();
    await launcher.init();
    final apps = AppsProvider();
    final voice = VoiceProvider(launcher: launcher, apps: apps);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<LauncherProvider>.value(value: launcher),
          ChangeNotifierProvider<AppsProvider>.value(value: apps),
          ChangeNotifierProvider<VoiceProvider>.value(value: voice),
        ],
        child: const IosLauncherApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(IosHomeScreen), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Siri'), findsOneWidget);

    // Verify Siri overlay mounts cleanly with zero ParentDataWidget crash
    await voice.submitTextCommand('What time is it?');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('It is '), findsOneWidget);

    await voice.dismissOverlay();
    await tester.pump(const Duration(milliseconds: 200));
  });
}
