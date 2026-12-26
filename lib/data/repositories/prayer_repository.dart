import 'package:adhan_dart/adhan_dart.dart';
import 'package:e_medrese/core/constants/cities.dart';
import 'package:e_medrese/data/repositories/settings_repository.dart';
import 'package:e_medrese/domain/entities/prayer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Şimdiki zaman; testlerde sabitlenir.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Vakitler için seçilen şehir; konum izni istenmez, listeden seçilir.
final cityProvider = NotifierProvider<CityNotifier, City?>(CityNotifier.new);

/// Seçilen şehri telefonda tutar.
class CityNotifier extends Notifier<City?> {
  static const _key = 'city';

  @override
  City? build() {
    final name = ref.watch(sharedPreferencesProvider).getString(_key);
    return cities.where((c) => c.name == name).firstOrNull;
  }

  /// Seçimi siler.
  Future<void> clear() async {
    state = null;
    await ref.read(sharedPreferencesProvider).remove(_key);
  }

  /// Şehri değiştirir.
  Future<void> select(City city) async {
    state = city;
    await ref.read(sharedPreferencesProvider).setString(_key, city.name);
  }
}

/// [day] gününün vakitleri; internet kullanmaz, Diyanet ölçüleriyle hesaplar.
PrayerDay prayerDay(City city, DateTime day) {
  final t = PrayerTimes(
    // Yerel gece yarısı UTC'ye çevrilince önceki güne düşmesin.
    date: DateTime.utc(day.year, day.month, day.day),
    coordinates: Coordinates(city.latitude, city.longitude),
    calculationParameters: CalculationMethodParameters.turkiye(),
  );
  return PrayerDay({
    Vakit.imsak: t.fajr.toLocal(),
    Vakit.gunes: t.sunrise.toLocal(),
    Vakit.ogle: t.dhuhr.toLocal(),
    Vakit.ikindi: t.asr.toLocal(),
    Vakit.aksam: t.maghrib.toLocal(),
    Vakit.yatsi: t.isha.toLocal(),
  });
}

/// [now]'dan sonraki ilk vakit ve saati; yatsıdan sonra yarının imsakı.
({Vakit vakit, DateTime time}) nextVakit(City city, DateTime now) {
  final today = prayerDay(city, now);
  if (today.next(now) case final v?) return (vakit: v, time: today.times[v]!);
  final tomorrow = prayerDay(city, DateTime(now.year, now.month, now.day + 1));
  return (vakit: Vakit.imsak, time: tomorrow.times[Vakit.imsak]!);
}
