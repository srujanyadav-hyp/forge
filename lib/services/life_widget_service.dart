import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';

import '../theme/app_colors.dart';
import '../widgets/life_grid.dart';
import 'preferences_service.dart';

/// Pushes life-in-weeks data to the Android home-screen LifeWidget.
///
/// The 4,680-dot grid is too dense for native RemoteViews to render row by
/// row, so the Flutter side draws it once to a PNG via
/// [HomeWidget.renderFlutterWidget], saves the file path under
/// `life_widget_image_path`, and the Kotlin widget loads it into a single
/// ImageView. Stats (weeks lived / remaining) are pushed separately as ints
/// so the native text views can show fresh numbers without re-rendering the
/// image.
class LifeWidgetService {
  LifeWidgetService._();

  static const _androidProviderName = 'LifeWidget';
  static const _qualifiedProvider = 'com.example.mybucket.LifeWidget';
  // Shares the same app-group container as HomeWidgetService — both widgets
  // read from the same SharedPreferences instance on Android.
  static const _appGroupId = 'group.com.example.mybucket';

  static bool _initialised = false;

  static Future<void> init() async {
    if (_initialised) return;
    try {
      await HomeWidget.setAppGroupId(_appGroupId);
    } catch (e) {
      if (kDebugMode) debugPrint('life_widget setAppGroupId failed: $e');
    }
    _initialised = true;
  }

  /// Re-renders the grid bitmap, pushes the latest stats, and triggers a
  /// widget refresh. Safe to call repeatedly.
  static Future<void> push() async {
    if (!_initialised) await init();
    try {
      final prefs = PreferencesService.instance;
      final hasBirthDate = prefs.birthDate != null;
      final lived = prefs.weeksLived;
      final remaining = prefs.weeksRemaining;
      final total = prefs.weeksTotal;

      await HomeWidget.saveWidgetData<bool>(
          'life_widget_has_birth_date', hasBirthDate);
      await HomeWidget.saveWidgetData<int>('life_widget_weeks_lived', lived);
      await HomeWidget.saveWidgetData<int>(
          'life_widget_weeks_remaining', remaining);

      if (hasBirthDate) {
        // Render the grid at its natural 52:90 aspect ratio. 10dp per cell
        // gives 520 logical px wide × 900 tall; pixelRatio 2 yields a
        // 1040×1800 PNG — sharp on every density without exploding file size.
        await HomeWidget.renderFlutterWidget(
          _RenderableLifeGrid(
            weeksLived: lived,
            totalWeeks: total,
          ),
          key: 'life_widget_image_path',
          logicalSize: const Size(520, 900),
          pixelRatio: 2.0,
        );
      }

      await HomeWidget.updateWidget(
        androidName: _androidProviderName,
        qualifiedAndroidName: _qualifiedProvider,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('life_widget push failed: $e');
    }
  }
}

/// Standalone render target for the life grid PNG. Wrapped in a coloured
/// background so the PNG sits cleanly on top of the widget's dark gradient
/// (transparent PNGs work, but a matched background avoids any compositing
/// artifacts at the ImageView edges).
class _RenderableLifeGrid extends StatelessWidget {
  const _RenderableLifeGrid({
    required this.weeksLived,
    required this.totalWeeks,
  });

  final int weeksLived;
  final int totalWeeks;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 520,
      height: 900,
      color: AppColors.bg,
      padding: const EdgeInsets.all(4),
      child: LifeGrid(
        weeksLived: weeksLived,
        totalWeeks: totalWeeks,
      ),
    );
  }
}
