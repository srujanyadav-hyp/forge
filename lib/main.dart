import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

import 'screens/alarm_ringing_screen.dart';
import 'screens/app_shell.dart';
import 'screens/splash_screen.dart';
import 'services/alarm_service.dart';
import 'services/audio_service.dart';
import 'services/hive_service.dart';
import 'services/home_widget_service.dart';
import 'services/journal_repository.dart';
import 'services/life_widget_service.dart';
import 'services/notification_service.dart';
import 'services/preferences_service.dart';
import 'services/task_repository.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

/// Global navigator key so the alarm ring stream can push the full-screen
/// ringing UI from outside the widget tree (e.g. when the alarm fires while
/// the app was backgrounded or killed and then relaunched).
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// Top-level entry-point fired by [HomeWidget] when the user taps a row in
/// the native widget. Must be annotated so it survives tree-shaking and can
/// be resolved by the background isolate.
@pragma('vm:entry-point')
Future<void> widgetBackgroundCallback(Uri? uri) async {
  // Print survives in logcat under the `flutter` tag.
  // Use `adb logcat -s flutter:V` to see this from the background isolate.
  // ignore: avoid_print
  print('[widget-bg] fired uri=$uri');
  if (uri == null) return;
  if (uri.host != 'toggle') {
    // ignore: avoid_print
    print('[widget-bg] ignored uri.host=${uri.host}');
    return;
  }
  final id = uri.queryParameters['id'];
  final day = uri.queryParameters['day'];
  if (id == null || day == null) {
    // ignore: avoid_print
    print('[widget-bg] missing params id=$id day=$day');
    return;
  }
  // ignore: avoid_print
  print('[widget-bg] toggling id=$id day=$day');
  await HomeWidgetService.handleBackgroundToggle(taskId: id, dayKey: day);
  // ignore: avoid_print
  print('[widget-bg] toggle done');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // One-shot capture so the FIRST `borderRadius/uniform colors` error prints
  // with a full stack trace instead of being swallowed by the "Another
  // exception was thrown" repeat-suppressor. Remove once that bug is fixed.
  bool printedOnce = false;
  FlutterError.onError = (FlutterErrorDetails details) {
    if (!printedOnce &&
        details.exception.toString().contains('borderRadius')) {
      printedOnce = true;
      // ignore: avoid_print
      print('==== FIRST borderRadius EXCEPTION ====');
      // ignore: avoid_print
      print(details.exceptionAsString());
      // ignore: avoid_print
      print(details.stack);
      // ignore: avoid_print
      print('==== END ====');
    }
    FlutterError.presentError(details);
  };

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.bg,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  await HiveService.init();
  await AlarmService.init();
  unawaitedInit();

  // Open the audio recorder/player sessions ONCE for the app lifetime —
  // flutter_sound asserts if a session is opened twice, so we share these
  // across journal editor screens via AudioService.instance.
  AudioService.instance.init();

  final repo = TaskRepository();
  final journalRepo = JournalRepository();

  // Bridge the foreground app to the home-screen widget.
  await HomeWidgetService.init();
  // Apply any toggles the background isolate queued while the app was off.
  await HomeWidgetService.drainPendingToggles(repo);
  await HomeWidgetService.push(repo);
  repo.addListener(() => HomeWidgetService.push(repo));

  // Life-in-weeks widget: push initial snapshot + re-push whenever the
  // user's birth date (or any other relevant pref) changes.
  await LifeWidgetService.init();
  await LifeWidgetService.push();
  PreferencesService.instance.addListener(LifeWidgetService.push);

  // Register the background tap handler.
  HomeWidget.registerInteractivityCallback(widgetBackgroundCallback);

  runApp(MyBucketApp(repo: repo, journalRepo: journalRepo));
}

void unawaitedInit() {
  NotificationService.init().then((_) {
    NotificationService.requestPermissions();
  }).catchError((_) {/* non-fatal */});
}

class MyBucketApp extends StatefulWidget {
  const MyBucketApp({
    super.key,
    required this.repo,
    required this.journalRepo,
  });

  final TaskRepository repo;
  final JournalRepository journalRepo;

  @override
  State<MyBucketApp> createState() => _MyBucketAppState();
}

class _MyBucketAppState extends State<MyBucketApp> with WidgetsBindingObserver {
  final Set<int> _shownRinging = <int>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Foreground stream for widget taps (fires when app is alive).
    HomeWidget.widgetClicked.listen((uri) async {
      if (uri == null) return;
      if (uri.host == 'toggle') {
        await widgetBackgroundCallback(uri);
        await HomeWidgetService.drainPendingToggles(widget.repo);
      }
    });

    // When an alarm fires, push the full-screen ringing UI.
    Alarm.ringing.listen((alarmSet) {
      for (final s in alarmSet.alarms) {
        if (_shownRinging.contains(s.id)) continue;
        _shownRinging.add(s.id);
        final nav = rootNavigatorKey.currentState;
        if (nav == null) continue;
        nav.push(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => AlarmRingingScreen(settings: s),
          ),
        ).whenComplete(() => _shownRinging.remove(s.id));
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      // Pick up anything the background isolate queued while we were paused.
      HomeWidgetService.drainPendingToggles(widget.repo)
          .then((_) => HomeWidgetService.push(widget.repo));
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Forge',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      navigatorKey: rootNavigatorKey,
      home: SplashScreen(
        next: AppShell(repo: widget.repo, journalRepo: widget.journalRepo),
      ),
    );
  }
}
