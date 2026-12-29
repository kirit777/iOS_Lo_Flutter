import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/theme/ios_theme.dart';
import 'providers/apps_provider.dart';
import 'providers/launcher_provider.dart';
import 'providers/voice_provider.dart';
import 'screens/companion/splash_welcome_screen.dart';
import 'screens/home/ios_home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final launcherProvider = LauncherProvider();
  await launcherProvider.init();
  await launcherProvider.syncNativeServices();

  final appsProvider = AppsProvider();
  appsProvider.loadApps();

  final voiceProvider = VoiceProvider(
    launcher: launcherProvider,
    apps: appsProvider,
  );
  voiceProvider.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LauncherProvider>.value(value: launcherProvider),
        ChangeNotifierProvider<AppsProvider>.value(value: appsProvider),
        ChangeNotifierProvider<VoiceProvider>.value(value: voiceProvider),
      ],
      child: const IosLauncherApp(),
    ),
  );
}

class IosLauncherApp extends StatelessWidget {
  const IosLauncherApp({super.key});

  @override
  Widget build(BuildContext context) {
    final launcher = context.watch<LauncherProvider>();

    return MaterialApp(
      title: 'iOS Switch',
      debugShowCheckedModeBanner: false,
      theme: IosTheme.light(),
      darkTheme: IosTheme.dark(),
      themeMode: launcher.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: launcher.hasCompletedIntro
          ? const IosHomeScreen()
          : const SplashWelcomeScreen(),
    );
  }
}
