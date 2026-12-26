import 'dart:async';

import 'package:e_medrese/data/repositories/prayer_repository.dart';
import 'package:e_medrese/data/repositories/settings_repository.dart';
import 'package:e_medrese/domain/entities/prayer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/timezone.dart' as tz;

/// Hatırlatma açılabilen vakitler; güneş bir namaz vakti değildir.
const alertVakits = [
  Vakit.imsak,
  Vakit.ogle,
  Vakit.ikindi,
  Vakit.aksam,
  Vakit.yatsi,
];

/// Hatırlatması açık vakitler; telefonda durur.
final prayerAlertsProvider = NotifierProvider<PrayerAlertsNotifier, Set<Vakit>>(
  PrayerAlertsNotifier.new,
);

/// Vakit hatırlatması seçimlerini tutar.
class PrayerAlertsNotifier extends Notifier<Set<Vakit>> {
  static const _key = 'prayer_alerts';

  @override
  Set<Vakit> build() {
    final names =
        ref.watch(sharedPreferencesProvider).getStringList(_key) ?? const [];
    return alertVakits.where((v) => names.contains(v.name)).toSet();
  }

  /// Bütün hatırlatmaları kapatır.
  Future<void> clear() async {
    state = {};
    await ref.read(sharedPreferencesProvider).remove(_key);
  }

  /// [vakit] hatırlatmasını açar ya da kapatır.
  Future<void> toggle(Vakit vakit, {required bool on}) async {
    state = {...state.where((v) => v != vakit), if (on) vakit};
    await ref.read(sharedPreferencesProvider).setStringList(_key, [
      for (final v in state) v.name,
    ]);
  }
}

/// Telefonda bildirim izni açık mı.
final notificationAllowedProvider = FutureProvider.autoDispose<bool>(
  (ref) => Permission.notification.isGranted,
);

/// Hatırlatma tam vaktinde kurulabiliyor mu; izin yoksa Android bir saate
/// kadar geciktirebilir.
final exactAlertsProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(prayerAlertServiceProvider).canBeExact(),
);

/// Kurulacak bir hatırlatma.
typedef PrayerAlert = ({int id, Vakit vakit, DateTime time});

/// Kimlikler bu sayıdan başlar; push ve indirme bildirimleriyle çakışmaz.
const _firstId = 7100000;
const _days = 7;

/// [now]'dan sonraki 7 günün hatırlatmaları, saat sırasıyla.
List<PrayerAlert> prayerAlertPlan(City? city, Set<Vakit> on, DateTime now) {
  if (city == null) return const [];
  final plan = <PrayerAlert>[];
  for (var i = 0; i < _days; i++) {
    final day = DateTime(now.year, now.month, now.day + i);
    final times = prayerDay(city, day).times;
    // Gün numarası 7'ye göre döner: aynı vaktin kimliği her açılışta aynı.
    final slot =
        DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay %
        _days;
    for (final v in alertVakits.where(on.contains)) {
      if (!times[v]!.isAfter(now)) continue;
      plan.add((id: _firstId + slot * 10 + v.index, vakit: v, time: times[v]!));
    }
  }
  return plan;
}

/// Uygulama genelindeki [PrayerAlertService].
final prayerAlertServiceProvider = Provider<PrayerAlertService>(
  PrayerAlertService.new,
);

/// Vakit hatırlatmalarını telefona kurar; internet kullanmaz.
class PrayerAlertService {
  /// Servis.
  PrayerAlertService(this._ref);

  final Ref _ref;
  Future<void> _queue = Future.value();

  // Eklenti tek örnektir ve PushService'te başlatılır; burada yeniden
  // başlatmak onun dokunma dinleyicisini silerdi.
  final _local = FlutterLocalNotificationsPlugin();

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _local.resolvePlatformSpecificImplementation();

  /// Tam vaktinde kurma izni var mı.
  Future<bool> canBeExact() async =>
      await _android?.canScheduleExactNotifications() ?? false;

  /// Tam vaktinde kurma iznini telefonun ayarlarında açtırır.
  Future<void> askExact() async {
    await _android?.requestExactAlarmsPermission();
    await sync();
  }

  /// Seçilen şehir ve vakitlere göre gelecek 7 günü yeniden kurar.
  /// Uygulama açılınca, öne gelince ve seçim değişince çağrılır.
  Future<void> sync() => _queue = _queue.then((_) => _sync());

  Future<void> _sync() async {
    try {
      final city = _ref.read(cityProvider);
      final plan = prayerAlertPlan(
        city,
        _ref.read(prayerAlertsProvider),
        _ref.read(clockProvider)(),
      );
      final keep = {for (final a in plan) a.id};
      // Yalnız bekleyenler: ekranda duran bildirim silinmesin.
      for (final p in await _local.pendingNotificationRequests()) {
        final ours = p.id >= _firstId && p.id < _firstId + _days * 10;
        if (ours && !keep.contains(p.id)) await _local.cancel(p.id);
      }
      final exact = await canBeExact();
      for (final a in plan) {
        // Kurulum sürerken vakit geçmiş olabilir; eklenti geçmişi reddeder.
        if (!a.time.isAfter(DateTime.now())) continue;
        await _local.zonedSchedule(
          a.id,
          '${a.vakit.label} vakti girdi',
          '${city!.name}, ${DateFormat('HH:mm').format(a.time)}',
          // Saat zaten kesin bir an; dilim veritabanı gerekmez.
          tz.TZDateTime.from(a.time, tz.UTC),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'vakitler',
              'Namaz vakitleri',
              channelDescription: 'Seçtiğin vakitler girince hatırlatır.',
              icon: '@drawable/ic_notification',
              importance: Importance.high,
              priority: Priority.high,
              category: AndroidNotificationCategory.reminder,
            ),
          ),
          // Dokununca yalnız uygulama açılır; PushService JSON bekler.
          payload: '{}',
          androidScheduleMode: exact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    } on PlatformException catch (_) {
      // Kurulamazsa vakitler sayfası yine çalışır; sonraki açılışta denenir.
    } on MissingPluginException catch (_) {}
  }
}
