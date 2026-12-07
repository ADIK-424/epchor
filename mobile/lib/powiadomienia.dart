// Przypomnienia o zajęciach: lokalne powiadomienie (push z aplikacji) 15 minut przed każdymi zajęciami.
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'api.dart';

final _powiadomienia = FlutterLocalNotificationsPlugin();

const _kanal = NotificationDetails(
  android: AndroidNotificationDetails(
    'zajecia',
    'Zajęcia',
    channelDescription: 'Przypomnienia 15 minut przed zajęciami',
    importance: Importance.high,
    priority: Priority.high,
  ),
);

// Wywoływane raz przy starcie aplikacji (main.dart).
Future<void> przygotujPowiadomienia() async {
  tz.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Europe/Warsaw'));
  await _powiadomienia.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );
}

// Włącznik w Planie / Profilu - zapamiętany w telefonie.
Future<bool> przypomnieniaWlaczone() async {
  final ustawienia = await SharedPreferences.getInstance();
  return ustawienia.getBool('przypomnienia') ?? true;
}

Future<void> ustawPrzypomnienia(bool wlaczone) async {
  final ustawienia = await SharedPreferences.getInstance();
  await ustawienia.setBool('przypomnienia', wlaczone);
  if (wlaczone) {
    await zaplanujPrzypomnienia();
  } else {
    await _powiadomienia.cancelAll();
  }
}

// Ustawia przypomnienia na najbliższe 7 dni. Stare kasujemy, żeby się nie dublowały.
// Zwraca liczbę zaplanowanych powiadomień.
Future<int> zaplanujPrzypomnienia() async {
  if (!await przypomnieniaWlaczone()) return 0;

  await _powiadomienia
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.requestNotificationsPermission();

  final zajecia = await pobierzPlan(DateTime.now(), dni: 7);
  await _powiadomienia.cancelAll();

  final teraz = tz.TZDateTime.now(tz.local);
  var id = 0;
  for (final z in zajecia) {
    final dzien = DateTime.parse(z['date']);
    final godzina = (z['time_start'] as String).split(':');
    final start = tz.TZDateTime(
      tz.local,
      dzien.year,
      dzien.month,
      dzien.day,
      int.parse(godzina[0]),
      int.parse(godzina[1]),
    );
    final kiedy = start.subtract(const Duration(minutes: 15));
    if (kiedy.isBefore(teraz)) continue;

    // przedmiot w tytule, w treści: kiedy, gdzie i z kim
    final tresc = [
      '${z['time_start']}–${z['time_end']}',
      if (z['room'] != '') 'sala ${z['room']}',
      if (z['prof'] != '') z['prof'],
    ].join(' · ');
    await _powiadomienia.zonedSchedule(
      id: id++,
      title: 'Za 15 min: ${z['title']}',
      body: tresc,
      scheduledDate: kiedy,
      notificationDetails: _kanal,
      // bez dokładnych alarmów - Android może przesunąć o chwilę, ale nie trzeba dodatkowej zgody
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
  return id;
}
