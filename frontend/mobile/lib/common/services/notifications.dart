import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mobile/common/utils/utils.dart';
import 'package:mobile/model/recurring_model.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

// Le transazioni ricorrenti le aggiunge il job di Supabase la mattina: il
// telefono programma soltanto l'avviso. Così non servono notifiche push.

final _plugin = FlutterLocalNotificationsPlugin();

const _details = NotificationDetails(
  android: AndroidNotificationDetails(
    "ricorrenti",
    "Transazioni ricorrenti",
    channelDescription: "Avviso quando viene aggiunta una transazione ricorrente",
  ),
);

Future<void> initNotifications() async {
  tz.initializeTimeZones();
  // Lo stesso fuso del job su Supabase.
  tz.setLocalLocation(tz.getLocation("Europe/Rome"));
  await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings("ic_notification")));
}

/// Da Android 13 il permesso va chiesto: il sistema lo chiede una volta sola.
Future<void> askNotificationPermission() async {
  await _plugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.requestNotificationsPermission();
}

/// Riprogramma da capo gli avvisi di tutte le ricorrenti.
Future<void> scheduleRecurringNotifications(List<RecurringModel> items) async {
  await _plugin.cancelAll();
  var id = 0;
  for (final r in items) {
    final title = r.type == Type.entrata ? "ENTRATA AGGIUNTA" : "SPESA AGGIUNTA";
    final body = "${r.title} · ${formatDoubleToString(r.amount)} €";
    for (final date in r.upcomingNotifications(DateTime.now())) {
      await _plugin.zonedSchedule(
        id++,
        title,
        body,
        tz.TZDateTime(tz.local, date.year, date.month, date.day, date.hour),
        _details,
        // Qualche minuto di ritardo va bene: non serve il permesso
        // degli allarmi esatti.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }
}

Future<void> cancelNotifications() => _plugin.cancelAll();
