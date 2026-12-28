import 'dart:async';
import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../data/local/local_repository.dart';
import '../data/models/stock_models.dart';
import '../data/providers/providers.dart';
import '../utils/formatters.dart';

/// Phone notifications for price alerts when the app runs without a server.
class AlertNotifications {
  AlertNotifications._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static bool get _supported =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> init() async {
    if (_ready || !_supported) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notification'),
          iOS: DarwinInitializationSettings(
              requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('Notifications unavailable: $e');
    }
  }

  /// Asks once for permission to notify (Android 13+ and iOS). Call when the user sets an alert.
  static Future<void> requestPermission() async {
    await init();
    if (!_ready) return;
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, sound: true);
  }

  static Future<void> show(int id, String title, String body) async {
    await init();
    if (!_ready) return;
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'price_alerts',
          'Price alerts',
          channelDescription: 'When a stock crosses the price you set',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }
}

/// Checks every alert against the latest price and sends a notification for each one that hit.
Future<int> checkAlertsAndNotify(LocalRepository repo) async {
  final hits = await repo.checkAlerts();
  for (final (Alert a, double price) in hits) {
    final dir = a.isAbove ? 'rose above' : 'fell below';
    await AlertNotifications.show(
      a.id.hashCode & 0x7fffffff,
      '${a.symbol} $dir ${formatInr(a.targetPrice)}',
      '${a.stockName.isEmpty ? a.symbol : a.stockName} is at ${formatInr(price)}. This alert is now switched off.',
    );
  }
  return hits.length;
}

const _bgTask = 'wallstreet.checkAlerts';

/// Runs in the background, in its own isolate, when Android's WorkManager wakes the app.
@pragma('vm:entry-point')
void alertBackgroundDispatcher() {
  Workmanager().executeTask((task, _) async {
    DartPluginRegistrant.ensureInitialized();
    try {
      final prefs = await SharedPreferences.getInstance();
      // A server sends alert emails itself.
      if ((prefs.getString('serverUrl') ?? '').trim().isNotEmpty) return true;
      await checkAlertsAndNotify(LocalRepository());
      return true;
    } catch (e) {
      debugPrint('Background alert check failed: $e');
      return false; // WorkManager retries later
    }
  });
}

/// Schedules the background check: about every 15 minutes (Android's shortest interval)
/// while the phone is online, including after the app is closed or the phone restarts.
Future<void> scheduleBackgroundAlertChecks() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await Workmanager().initialize(alertBackgroundDispatcher);
    await Workmanager().registerPeriodicTask(
      _bgTask,
      _bgTask,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  } catch (e) {
    debugPrint('Could not schedule background alert checks: $e');
  }
}

/// Checks price alerts when the app opens, when it comes back to the front, and every
/// 5 minutes while it is open. Only in phone mode: a server sends alert emails itself.
class AlertWatcher extends ConsumerStatefulWidget {
  const AlertWatcher({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<AlertWatcher> createState() => _AlertWatcherState();
}

class _AlertWatcherState extends ConsumerState<AlertWatcher> with WidgetsBindingObserver {
  Timer? _timer;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(minutes: 5), (_) => _check());
    Future.microtask(_check);
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final repo = ref.read(repoProvider);
    if (_checking || repo is! LocalRepository) return;
    _checking = true;
    try {
      if (await checkAlertsAndNotify(repo) > 0) ref.invalidate(alertsProvider);
    } catch (e) {
      debugPrint('Alert check failed: $e');
    } finally {
      _checking = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
