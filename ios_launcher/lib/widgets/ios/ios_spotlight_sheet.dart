import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/apps_provider.dart';
import '../../providers/launcher_provider.dart';
import 'ios_app_icon.dart';

class IosSpotlightSheet extends StatefulWidget {
  const IosSpotlightSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Spotlight',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (ctx, anim1, anim2) => const IosSpotlightSheet(),
      transitionBuilder: (ctx, anim1, anim2, child) {
        return FadeTransition(
          opacity: anim1,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -0.06),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic)),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<IosSpotlightSheet> createState() => _IosSpotlightSheetState();
}

class _IosSpotlightSheetState extends State<IosSpotlightSheet> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<LauncherProvider>();
    final appsProvider = context.watch<AppsProvider>();
    final results = appsProvider.searchApps(_query, settings.hiddenPackages);

    return Material(
      color: Colors.transparent,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: CupertinoSearchTextField(
                        controller: _controller,
                        autofocus: true,
                        placeholder: 'Spotlight Search',
                        style: const TextStyle(color: Colors.white, fontSize: 16),
                        placeholderStyle: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                        prefixIcon: const Icon(
                          CupertinoIcons.search,
                          color: Colors.white70,
                        ),
                        backgroundColor: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                        onChanged: (val) => setState(() => _query = val),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(color: Colors.white, fontSize: 15),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: results.isEmpty
                      ? Center(
                          child: Text(
                            'No matching apps',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: 15,
                            ),
                          ),
                        )
                      : GridView.builder(
                          physics: const BouncingScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 10,
                            childAspectRatio: 0.82,
                          ),
                          itemCount: results.length,
                          itemBuilder: (ctx, index) => IosAppIcon(
                            app: results[index],
                            customSize: 56,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
