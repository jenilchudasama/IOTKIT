import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/providers.dart';
import '../logging/log.dart';

final _plugin = FlutterLocalNotificationsPlugin();
bool _ready = false;

const _channel = AndroidNotificationDetails(
  'orders',
  'Order updates',
  channelDescription: 'Confirmed, shipped and delivered orders',
  importance: Importance.high,
  priority: Priority.high,
);

/// Call once at launch. Asks for the notification permission on Android 13+.
Future<void> initNotifications() async {
  try {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    _ready = true;
  } catch (e, s) {
    logError('init notifications', e, s);
  }
}

Future<void> _show(String id, String title, String body) async {
  if (!_ready) return;
  try {
    await _plugin.show(
      id: id.hashCode & 0x7fffffff,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(android: _channel),
    );
  } catch (e, s) {
    logError('show notification', e, s);
  }
}

/// Alerts the customer when a new order update arrives while the app is running.
/// The first load only remembers what already exists, so old updates do not fire.
final notificationAlertsProvider = Provider<void>((ref) {
  final seen = <String>{};
  var primed = false;
  ref.listen<AsyncValue<List<AppNotification>>>(notificationsProvider, (prev, next) {
    final list = next.asData?.value;
    if (list == null) return;
    if (!primed) {
      seen.addAll(list.map((n) => n.id));
      primed = true;
      return;
    }
    for (final n in list) {
      if (!n.read && seen.add(n.id)) {
        _show(n.id, n.title, n.body);
      }
    }
  });
});
