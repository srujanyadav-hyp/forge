import 'package:flutter/foundation.dart';

import 'hive_service.dart';

/// User preferences stored in the existing Hive `settings` box.
/// Listenable so screens can rebuild when settings change.
class PreferencesService extends ChangeNotifier {
  PreferencesService._();
  static final PreferencesService instance = PreferencesService._();

  static const _kBedtimeHour = 'bedtime_hour';
  static const _kActiveBehavior1 = 'active_behavior_1';
  static const _kActiveBehavior2 = 'active_behavior_2';
  static const _kBirthDateMs = 'birth_date_ms';
  static const _kLifeYears = 'life_years';

  /// Hour at which night-mode arms (0-23). Default 23 = 11pm.
  int get bedtimeHour =>
      HiveService.settings.get(_kBedtimeHour, defaultValue: 23) as int;

  /// First active behavior shown in the Redirect modal.
  String get activeBehavior1 =>
      HiveService.settings.get(_kActiveBehavior1, defaultValue: 'Go out') as String;

  /// Second active behavior shown in the Redirect modal.
  String get activeBehavior2 => HiveService.settings.get(
        _kActiveBehavior2,
        defaultValue: 'Code without touching mobile',
      ) as String;

  /// True if the current time is at or past the user's bedtime hour.
  /// Used to grow the Redirect button at night.
  bool get isNightMode {
    final h = DateTime.now().hour;
    final bedtime = bedtimeHour;
    // If bedtime is 0 (midnight), night mode never triggers based on hour alone.
    // Treat 0 as "all hours after 23" for practical UX.
    if (bedtime == 0) return h == 0 || h >= 23;
    return h >= bedtime;
  }

  Future<void> setBedtimeHour(int hour) async {
    await HiveService.settings.put(_kBedtimeHour, hour);
    notifyListeners();
  }

  Future<void> setActiveBehavior1(String value) async {
    await HiveService.settings.put(_kActiveBehavior1, value);
    notifyListeners();
  }

  Future<void> setActiveBehavior2(String value) async {
    await HiveService.settings.put(_kActiveBehavior2, value);
    notifyListeners();
  }

  // ─── LIFE WIDGET ───────────────────────────────────────────

  /// Birth date used by the life-in-weeks grid. Null until the user sets it.
  DateTime? get birthDate {
    final ms = HiveService.settings.get(_kBirthDateMs) as int?;
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// Total life span used to draw the grid. Tim Urban / Memento Mori default
  /// is 90 years. User-configurable later if needed.
  int get lifeYears =>
      HiveService.settings.get(_kLifeYears, defaultValue: 90) as int;

  /// Weeks lived since birth (0 if unset, never negative, clamped to total).
  int get weeksLived {
    final b = birthDate;
    if (b == null) return 0;
    final diff = DateTime.now().difference(b).inDays;
    if (diff < 0) return 0;
    final weeks = diff ~/ 7;
    final total = lifeYears * 52;
    return weeks.clamp(0, total);
  }

  /// Total weeks in the configured life span (e.g. 90 * 52 = 4680).
  int get weeksTotal => lifeYears * 52;

  /// Weeks remaining = total - lived. Never negative.
  int get weeksRemaining =>
      (weeksTotal - weeksLived).clamp(0, weeksTotal);

  Future<void> setBirthDate(DateTime date) async {
    await HiveService.settings
        .put(_kBirthDateMs, date.millisecondsSinceEpoch);
    notifyListeners();
  }

  Future<void> clearBirthDate() async {
    await HiveService.settings.delete(_kBirthDateMs);
    notifyListeners();
  }
}
