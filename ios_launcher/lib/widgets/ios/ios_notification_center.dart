import 'package:flutter/material.dart';
import 'ios_system_shade.dart';

class IosNotificationCenter {
  static Future<void> show(BuildContext context) {
    return IosSystemShade.show(context, initialPage: 0);
  }
}
