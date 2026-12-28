import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract final class AppHaptics {
  static bool enabled = true;
  static void tap() {
    if (!enabled || kIsWeb) return;
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        HapticFeedback.lightImpact();
      case TargetPlatform.android:
        HapticFeedback.selectionClick();
      default:
        break;
    }
  }

  static VoidCallback? optional(VoidCallback? action) =>
      action == null ? null : press(action);
  static VoidCallback press(VoidCallback action) => () {
    tap();
    action();
  };
}
