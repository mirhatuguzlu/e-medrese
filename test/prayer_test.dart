import 'package:e_medrese/core/constants/cities.dart';
import 'package:e_medrese/core/constants/duas.dart';
import 'package:e_medrese/core/constants/esma.dart';
import 'package:e_medrese/core/constants/holy_days.dart';
import 'package:e_medrese/data/repositories/prayer_repository.dart';
import 'package:e_medrese/domain/entities/prayer.dart';
import 'package:e_medrese/presentation/features/worship/kaza_page.dart';
import 'package:e_medrese/presentation/features/worship/tesbih_page.dart';
import 'package:e_medrese/presentation/features/worship/worship_text.dart';
import 'package:e_medrese/services/compass_service.dart';
import 'package:e_medrese/services/prayer_alert_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// Diyanet'in yayımladığı vakitler: namazvakitleri.diyanet.gov.tr/tr-TR/9541
/// (İstanbul), 9206 (Ankara), 9451 (Erzurum), 20089 (Hatay). 26.12.2026'da
/// alındı. Aynı gün dört ilin 371 günü de karşılaştırıldı; fark en çok 2 dk.
const _diyanet = {
  ('İstanbul', '2026-12-27'): '06:49 08:21 13:10 15:28 17:49 19:16',
  ('İstanbul', '2027-06-21'): '03:24 05:25 13:11 17:11 20:47 22:38',
  ('Ankara', '2026-12-27'): '06:32 08:02 12:54 15:16 17:37 19:02',
  ('Ankara', '2027-06-21'): '03:17 05:13 12:55 16:53 20:28 22:15',
  ('Erzurum', '2026-12-27'): '05:58 07:28 12:21 14:43 17:03 18:28',
  ('Erzurum', '2027-06-21'): '02:44 04:40 12:22 16:19 19:54 21:41',
  ('Hatay', '2026-12-27'): '06:13 07:38 12:41 15:14 17:34 18:54',
  ('Hatay', '2027-06-21'): '03:28 05:11 12:42 16:31 20:03 21:39',
};

City _city(String name) => cities.firstWhere((c) => c.name == name);

/// Türkiye saatiyle (UTC+3) bir an; bilgisayarın saat diliminden bağımsız.
DateTime _tr(int y, int mo, int d, int h, [int mi = 0]) =>
    DateTime.utc(y, mo, d, h - 3, mi).toLocal();

void main() {
  test('vakitler Diyanet takviminden en çok 2 dakika ayrılır', () {
    for (final MapEntry(key: (name, date), :value) in _diyanet.entries) {
      final times = prayerDay(_city(name), DateTime.parse(date)).times;
      final expected = value.split(' ');
      for (final v in Vakit.values) {
        final [h, m] = expected[v.index].split(':').map(int.parse).toList();
        final want = DateTime.parse(
          '${date}T00:00:00Z',
        ).add(Duration(hours: h - 3, minutes: m));
        expect(
          times[v]!.toUtc().difference(want).inMinutes.abs(),
          lessThanOrEqualTo(2),
          reason: '$name $date ${v.label}: ${times[v]!.toUtc()}',
        );
      }
    }
  });

  group('gün dönümü', () {
    final ankara = _city('Ankara');

    test('yatsıdan sonra sıradaki vakit yarının imsakı', () {
      final now = _tr(2026, 12, 27, 23);
      expect(prayerDay(ankara, now).current(now), Vakit.yatsi);
      final next = nextVakit(ankara, now);
      expect(next.vakit, Vakit.imsak);
      expect(next.time.difference(now).inHours, 7);
    });

    test('imsaktan önce hâlâ yatsı, sıradaki bugünün imsakı', () {
      final now = _tr(2026, 12, 28, 4);
      expect(prayerDay(ankara, now).current(now), Vakit.yatsi);
      final next = nextVakit(ankara, now);
      expect(next.vakit, Vakit.imsak);
      expect(next.time.difference(now).inHours, 2);
    });

    test('vakit girdiği dakikada geçerli olur', () {
      final ogle = prayerDay(ankara, _tr(2026, 12, 27, 12)).times[Vakit.ogle]!;
      expect(prayerDay(ankara, ogle).current(ogle), Vakit.ogle);
      expect(nextVakit(ankara, ogle).vakit, Vakit.ikindi);
    });
  });

  group('hatırlatma', () {
    final ankara = _city('Ankara');
    final now = _tr(2026, 12, 27, 14);

    test('7 günü kurar, geçen vakti atlar, kimlikler tekildir', () {
      final plan = prayerAlertPlan(ankara, {Vakit.ogle, Vakit.aksam}, now);
      // Bugünün öğlesi geçti: 6 öğle, 7 akşam.
      expect(plan.where((a) => a.vakit == Vakit.ogle), hasLength(6));
      expect(plan.where((a) => a.vakit == Vakit.aksam), hasLength(7));
      expect(plan.every((a) => a.time.isAfter(now)), isTrue);
      expect(plan.map((a) => a.id).toSet(), hasLength(13));
      expect(plan.map((a) => a.id), everyElement(inInclusiveRange(7e6, 72e5)));
    });

    test('ertesi gün aynı vaktin kimliği değişmez', () {
      final today = prayerAlertPlan(ankara, {Vakit.aksam}, now);
      final tomorrow = prayerAlertPlan(ankara, {
        Vakit.aksam,
      }, now.add(const Duration(days: 1)));
      expect(tomorrow.first, today[1]);
    });

    test('şehir ya da seçim yoksa boş', () {
      expect(prayerAlertPlan(null, {Vakit.ogle}, now), isEmpty);
      expect(prayerAlertPlan(ankara, {}, now), isEmpty);
    });

    TestWidgetsFlutterBinding.ensureInitialized();

    test('kapatılan silinir, başkasının bildirimine dokunulmaz', () async {
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      // Yarının kimlikleri: bugünün vakti geçmiş olabilir.
      final now = DateTime.now();
      final tomorrow =
          DateTime.utc(
            now.year,
            now.month,
            now.day + 1,
          ).millisecondsSinceEpoch ~/
          Duration.millisecondsPerDay;
      final ikindi = 7100003 + tomorrow % 7 * 10;
      final aksam = ikindi + 1;
      final calls = <MethodCall>[];
      const channel = MethodChannel(
        'dexterous.com/flutter/local_notifications',
      );
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            ..setMockMethodCallHandler(channel, (call) async {
              calls.add(call);
              return call.method == 'pendingNotificationRequests'
                  ? [
                      for (final id in [5, ikindi, aksam])
                        {'id': id, 'title': '', 'body': '', 'payload': ''},
                    ]
                  : null;
            });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final container = ProviderContainer(
        overrides: [
          await prefsOverride({
            'city': 'Ankara',
            'prayer_alerts': ['aksam'],
          }),
          // Eklenti geçmişe kurmaz; o yüzden gerçek saat kullanılır.
        ],
      );
      addTearDown(container.dispose);

      await container.read(prayerAlertServiceProvider).sync();
      final cancelled = [
        for (final c in calls)
          if (c.method == 'cancel') (c.arguments as Map)['id'],
      ];
      // İkindi kapalı, akşam açık, 5 başka bildirim.
      expect(cancelled, [ikindi]);
      final scheduled = calls.where((c) => c.method == 'zonedSchedule');
      expect(scheduled.length, inInclusiveRange(6, 7));

      calls.clear();
      await container
          .read(prayerAlertsProvider.notifier)
          .toggle(Vakit.aksam, on: false);
      await container.read(prayerAlertServiceProvider).sync();
      expect(calls.where((c) => c.method == 'zonedSchedule'), isEmpty);
      expect(calls.where((c) => c.method == 'cancel'), hasLength(2));
    });
  });

  test('pusula oku kısa yoldan döner', () {
    expect(turnTo(359, 1), 361);
    expect(turnTo(1, 359), -1);
    expect(turnTo(-1, 180), closeTo(-180, 1e-9));
    expect(turnTo(725, 10), 730);
  });

  test('tesbih: tur biter, yenisi başlar, geri alma toplamı düşürür', () {
    var t = const Tesbih();
    for (var i = 0; i < 33; i++) {
      t = t.add();
    }
    expect((t.done, t.count, t.total), (true, 33, 33));
    t = t.add();
    expect((t.done, t.count, t.total), (false, 1, 34));
    t = t.undo().undo();
    expect((t.count, t.total), (0, 33));
    t = t.choose(phrase: 'Salavat', target: 0).add();
    expect((t.count, t.total, t.done), (1, 1, false));
    t = Tesbih.fromJson(t.toJson()).reset();
    expect(t.totals, {'Sübhanallah': 33, 'Salavat': 0});
  });

  test('kaza: hesap eklenir, kılınca eksilir, sıfırın altına inmez', () async {
    expect(kazaDays(years: 2, months: 3), 820);
    final settings = await prefsOverride();
    final container = ProviderContainer(
      overrides: [...pushOverrides(), settings],
    );
    addTearDown(container.dispose);
    final kaza = container.read(kazaProvider.notifier);
    await kaza.setCount(KazaVakit.sabah, 1);
    await kaza.prayed(KazaVakit.sabah);
    await kaza.prayed(KazaVakit.sabah);
    await kaza.addDays(30);
    container.invalidate(kazaProvider);
    final saved = container.read(kazaProvider);
    expect(saved.done, 1);
    expect(saved.left.values, everyElement(30));
  });

  test('dini günler: süren bayram görünür, biten düşer', () {
    expect(upcomingHolyDays(DateTime(2026, 12, 26)).first.start, '2027-01-04');
    expect(daysUntil(holyDays.first, DateTime(2026, 12, 26, 23)), 9);
    final last = upcomingHolyDays(DateTime(2027, 3, 11, 20)).first;
    expect(last.name, 'Ramazan Bayramı');
    expect(daysUntil(last, DateTime(2027, 3, 11, 20)), 0);
    expect(
      upcomingHolyDays(DateTime(2027, 3, 12)).first.name,
      'Kurban Bayramı arefesi',
    );
    expect(upcomingHolyDays(DateTime(2029)), isEmpty);
    final dates = [for (final h in holyDays) h.date];
    expect(dates, [...dates]..sort());
  });

  test('81 il tekil ve Türkiye sınırları içinde', () {
    expect({for (final c in cities) c.name}, hasLength(81));
    for (final c in cities) {
      expect(c.latitude, inInclusiveRange(35.8, 42.2), reason: c.name);
      expect(c.longitude, inInclusiveRange(25.6, 44.9), reason: c.name);
    }
  });

  test('99 isim ve dualar tekil', () {
    expect({for (final e in esma) e.name}, hasLength(99));
    expect({for (final e in esma) e.arabic}, hasLength(99));
    expect({for (final d in duas) d.id}, hasLength(duas.length));
  });

  test('arama Türkçe harf ayırmaz', () {
    expect(foldTr('ŞANLIURFA'), foldTr('sanliurfa'));
    expect(foldTr('İstanbul'), foldTr('ISTANBUL'));
    expect(foldTr('er-Rahmân'), 'errahman');
  });
}
