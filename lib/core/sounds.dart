import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../features/dashboard/dashboard_cubit.dart';
import 'haptics.dart';

enum Cue {
  water250,
  water500,
  water750,
  water1000,
  arrow,
  weight,
  food,
  workout,
  bmi,
  achievement,
  bell;

  static Cue pour(double ml) => switch (ml) {
    <= 250 => water250,
    <= 500 => water500,
    <= 750 => water750,
    _ => water1000,
  };
}

abstract final class AppSounds {
  static const _channel = MethodChannel('bmi/sounds');
  static bool _enabled = false;

  static Future<void> _send(String method, [Object? argument]) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.android))
      return;
    try {
      await _channel.invokeMethod<void>(method, argument);
    } on MissingPluginException {
      // Sound is optional on platforms without a native player.
    } on PlatformException {
      // Audio interruptions must never block diary actions.
    }
  }

  static void play(Cue cue) {
    if (_enabled) unawaited(_send('play', cue.name));
  }

  static void _preferences(DashboardState state) {
    AppHaptics.enabled = state.prefs['haptics'] != '0';
    final enabled = state.prefs['sounds'] != '0';
    if (enabled == _enabled) return;
    _enabled = enabled;
    if (enabled) {
      unawaited(_send('prepare', [for (final cue in Cue.values) cue.name]));
    } else {
      unawaited(_send('stop'));
    }
  }

  // Observe accepted diary changes only. Loading old entries is silent.
  static StreamSubscription<DashboardState> bind(DashboardCubit diary) {
    var previous = diary.state;
    _preferences(previous);
    return diary.stream.listen((next) {
      final old = previous;
      previous = next;
      _preferences(next);
      if (next.replaced) return;
      if (old.prefs['haptics'] == '0' && next.prefs['haptics'] == '1')
        AppHaptics.tap();
      if (!_enabled || next.saveFailed) return;
      if (old.prefs['sounds'] == '0' && next.prefs['sounds'] == '1')
        play(Cue.food);
      if (next.prefs.entries.any(
        (p) =>
            p.key.startsWith('reminder.') &&
            p.key.split('.').length == 2 &&
            p.value == '1' &&
            old.prefs[p.key] != '1',
      )) {
        play(Cue.bell);
      }
      if (identical(old.entries, next.entries) ||
          next.entries.isEmpty ||
          next.entries.length < old.entries.length)
        return;
      final ids = old.entries.map((e) => e.id).toSet();
      for (final e in next.entries.reversed) {
        if (ids.contains(e.id)) continue;
        final cue = switch (e.kind) {
          'water' => Cue.pour(e.amount),
          'food' => Cue.food,
          'workout' => Cue.workout,
          'weight' => Cue.weight,
          _ => null,
        };
        if (cue != null) play(cue);
        if (_reached(old, next, e.kind)) play(Cue.achievement);
        break;
      }
    });
  }

  static bool _reached(DashboardState old, DashboardState next, String kind) {
    if (kind == 'weight') {
      final start = double.tryParse(next.prefs['startWeight'] ?? '');
      final goal = double.tryParse(next.prefs['targetWeight'] ?? '');
      final before = old.profile.kg, after = next.profile.kg;
      if (start == null ||
          goal == null ||
          before == null ||
          after == null ||
          start == goal)
        return false;
      return start > goal
          ? before > goal && after <= goal
          : before < goal && after >= goal;
    }
    final metric = switch (kind) {
      'water' => Metric.water,
      'steps' => Metric.steps,
      _ => null,
    };
    if (metric == null) return false;
    final target = next.targets[metric];
    return target != null &&
        target > 0 &&
        old.total(kind, next.day) < target &&
        next.total(kind, next.day) >= target;
  }
}
