import 'package:flutter/material.dart';
import 'ios_system_shade.dart';

class IosControlCenter {
  static Future<void> show(
    BuildContext context, {
    VoidCallback? onOpenSettings,
    VoidCallback? onLockScreen,
  }) {
    return IosSystemShade.show(context, initialPage: 1);
  }
}
