import 'package:e_medrese/core/constants/duas.dart';
import 'package:e_medrese/core/constants/esma.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/prayer_repository.dart';
import 'package:e_medrese/presentation/features/worship/city_page.dart';
import 'package:e_medrese/presentation/features/worship/dua_page.dart';
import 'package:e_medrese/presentation/features/worship/duas_page.dart';
import 'package:e_medrese/presentation/features/worship/esma_name_page.dart';
import 'package:e_medrese/presentation/features/worship/esma_page.dart';
import 'package:e_medrese/presentation/features/worship/holy_days_page.dart';
import 'package:e_medrese/presentation/features/worship/kaza_help_page.dart';
import 'package:e_medrese/presentation/features/worship/kaza_page.dart';
import 'package:e_medrese/presentation/features/worship/prayer_alerts_page.dart';
import 'package:e_medrese/presentation/features/worship/prayer_times_page.dart';
import 'package:e_medrese/presentation/features/worship/qibla_page.dart';
import 'package:e_medrese/presentation/features/worship/tesbih_page.dart';
import 'package:e_medrese/services/compass_service.dart';
import 'package:e_medrese/services/prayer_alert_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'shots.dart';

void main() {
  Future<List<Override>> overrides({
    bool city = true,
    Stream<double>? compass,
  }) async => [
    ...pushOverrides(),
    await prefsOverride({
      if (city) 'city': 'Ankara',
      'prayer_alerts': ['imsak', 'aksam'],
      'local.u1.tesbih':
          '{"phrase":"Elhamdülillah","target":33,"count":12,'
          '"totals":{"Elhamdülillah":342}}',
      'local.u1.kaza':
          '{"sabah":365,"ogle":364,"ikindi":0,"aksam":12,"yatsi":30,'
          '"vitir":365,"done":27}',
      'local.u1.memorised_duas': '["subhaneke","fatiha","ihlas"]',
    }),
    sessionProvider.overrideWith((ref) => Stream.value(testSession)),
    clockProvider.overrideWithValue(() => DateTime(2026, 12, 27, 14, 20)),
    notificationAllowedProvider.overrideWith((ref) => false),
    compassProvider.overrideWith((ref) => compass ?? Stream.value(118)),
  ];

  final pages = <String, Widget>{
    'vakitler': const PrayerTimesPage(),
    'hatirlatma': const PrayerAlertsPage(),
    'sehir': const CityPage(),
    'kible': const QiblaPage(),
    'tesbih': const TesbihPage(),
    'dualar': const DuasPage(),
    'dua': DuaPage(dua: duas[1]),
    'esma': const EsmaPage(),
    'esma_isim': EsmaNamePage(number: 85, name: esma[84]),
    'kaza': const KazaPage(),
    'kaza_hesap': const KazaHelpPage(),
    'dini_gunler': const HolyDaysPage(),
  };

  for (final MapEntry(key: name, value: page) in pages.entries) {
    testWidgets(name, (tester) async {
      final o = await overrides();
      await shot(tester, 'ibadet_$name', page, overrides: o);
      await shot(tester, 'ibadet_${name}_koyu', page, overrides: o, dark: true);
      await shot(
        tester,
        'ibadet_${name}_kucuk',
        page,
        overrides: o,
        size: const Size(360, 740),
        textScale: 1.3,
      );
    });
  }

  testWidgets('özel durumlar', (tester) async {
    await shot(
      tester,
      'ibadet_sehirsiz',
      const PrayerTimesPage(),
      overrides: await overrides(city: false),
    );
    await shot(
      tester,
      'ibadet_kible_hizali',
      const QiblaPage(),
      overrides: await overrides(compass: Stream.value(160)),
    );
    await shot(
      tester,
      'ibadet_kible_sensorsuz',
      const QiblaPage(),
      overrides: await overrides(compass: Stream.error(StateError('yok'))),
    );
    await shot(
      tester,
      'ibadet_vakitler_alt',
      const PrayerTimesPage(),
      overrides: await overrides(),
      size: const Size(360, 740),
      textScale: 1.3,
      before: () => tester.drag(find.byType(ListView), const Offset(0, -1200)),
    );
  });
}
