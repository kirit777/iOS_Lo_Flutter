import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/services/sound_service.dart';
import '../../core/theme/ios_theme.dart';
import 'permissions_screen.dart';

class SplashWelcomeScreen extends StatefulWidget {
  const SplashWelcomeScreen({super.key});

  @override
  State<SplashWelcomeScreen> createState() => _SplashWelcomeScreenState();
}

class _SplashWelcomeScreenState extends State<SplashWelcomeScreen>
    with SingleTickerProviderStateMixin {
  bool _showWelcome = false;
  late final AnimationController _progressCtrl;
  Timer? _autoAdvanceTimer;

  @override
  void initState() {
    super.initState();
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..forward();

    _autoAdvanceTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted && !_showWelcome) {
        setState(() => _showWelcome = true);
      }
    });
  }

  @override
  void dispose() {
    _autoAdvanceTimer?.cancel();
    _progressCtrl.dispose();
    super.dispose();
  }

  void _goToWelcome() {
    _autoAdvanceTimer?.cancel();
    IosFeedbackService.tap();
    setState(() => _showWelcome = true);
  }

  void _openPermissions() {
    IosFeedbackService.tap();
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => const PermissionsScreen(isOnboarding: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 360),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _showWelcome ? _buildWelcome() : _buildSplash(),
        ),
      ),
    );
  }

  Widget _buildSplash() {
    return LayoutBuilder(
      key: const ValueKey('splash'),
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(),
                    Container(
                      width: 86,
                      height: 86,
                      decoration: ShapeDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF1A8CFF), Color(0xFF0066F5)],
                        ),
                        shape: ContinuousRectangleBorder(
                          borderRadius: BorderRadius.circular(50),
                        ),
                        shadows: [
                          BoxShadow(
                            color: IosColors.systemBlue.withValues(alpha: 0.28),
                            blurRadius: 22,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Icon(
                        CupertinoIcons.device_phone_portrait,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'iOS Switch',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF1C1C1E),
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'iPhone 16 Pro • iOS 18.2 Launcher',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF8E8E93),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: 154,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: AnimatedBuilder(
                          animation: _progressCtrl,
                          builder: (ctx, _) => LinearProgressIndicator(
                            value: _progressCtrl.value,
                            minHeight: 4,
                            backgroundColor: const Color(0xFFE0E0E6),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              IosColors.systemBlue,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 10,
                      ),
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      onPressed: _goToWelcome,
                      child: const Text(
                        'Continue',
                        style: TextStyle(
                          color: IosColors.systemBlue,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildWelcome() {
    return LayoutBuilder(
      key: const ValueKey('welcome'),
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    Container(
                      width: 56,
                      height: 56,
                      decoration: ShapeDecoration(
                        color: IosColors.systemBlue.withValues(alpha: 0.12),
                        shape: ContinuousRectangleBorder(
                          borderRadius: BorderRadius.circular(32),
                        ),
                      ),
                      child: const Icon(
                        CupertinoIcons.device_phone_portrait,
                        color: IosColors.systemBlue,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Welcome to\niOS Switch',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF1C1C1E),
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8,
                        height: 1.12,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Real native iPhone 16 Pro Home Launcher for Android.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF6E6E73),
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 32),
                    const _FeatureHighlightRow(
                      icon: CupertinoIcons.square_grid_2x2_fill,
                      iconColor: IosColors.systemBlue,
                      title: 'Real Apple Home Widgets',
                      subtitle:
                          'Live Weather, Batteries, Analog Clock, Calendar, Notes, Reminders, Photos & Music.',
                    ),
                    const SizedBox(height: 20),
                    const _FeatureHighlightRow(
                      icon: CupertinoIcons.slider_horizontal_3,
                      iconColor: IosColors.systemGreen,
                      title: 'Dynamic Island & Control Center',
                      subtitle:
                          'Live music controls, swipeable Control & Notification Centers, and instant Spotlight.',
                    ),
                    const SizedBox(height: 20),
                    const _FeatureHighlightRow(
                      icon: CupertinoIcons.phone_fill,
                      iconColor: IosColors.systemPurple,
                      title: 'Built-In iPhone Core Apps',
                      subtitle:
                          'Detailed iPhone Dialer & Contact Posters, Messages, Camera, Photos, Clock, Notes & Weather.',
                    ),
                    const Spacer(),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: CupertinoButton(
                        color: IosColors.systemBlue,
                        borderRadius: BorderRadius.circular(16),
                        onPressed: _openPermissions,
                        child: const Text(
                          'Get Started',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FeatureHighlightRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  const _FeatureHighlightRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: ShapeDecoration(
            color: iconColor.withValues(alpha: 0.14),
            shape: ContinuousRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),
          child: Icon(icon, color: iconColor, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF1C1C1E),
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF6E6E73),
                  fontSize: 13.5,
                  height: 1.32,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
