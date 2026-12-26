/// Günün vakitleri, sırasıyla.
enum Vakit {
  /// İmsak (sabah namazının girişi).
  imsak('İmsak'),

  /// Güneşin doğuşu.
  gunes('Güneş'),

  /// Öğle.
  ogle('Öğle'),

  /// İkindi.
  ikindi('İkindi'),

  /// Akşam.
  aksam('Akşam'),

  /// Yatsı.
  yatsi('Yatsı');

  const Vakit(this.label);

  /// Ekranda görünen ad.
  final String label;
}

/// Bir şehir; vakit ve kıble hesabı için koordinatı.
final class City {
  /// Şehir.
  const City(this.name, this.latitude, this.longitude);

  /// Ad.
  final String name;

  /// Enlem.
  final double latitude;

  /// Boylam.
  final double longitude;
}

/// Bir günün vakitleri (telefonun saatiyle).
final class PrayerDay {
  /// Vakitler.
  const PrayerDay(this.times);

  /// Vakit -> saat.
  final Map<Vakit, DateTime> times;

  /// [now]'da içinde bulunulan vakit; imsaktan önce hâlâ yatsı.
  Vakit current(DateTime now) => Vakit.values.lastWhere(
    (v) => !times[v]!.isAfter(now),
    orElse: () => Vakit.yatsi,
  );

  /// [now]'dan sonra bugünkü ilk vakit; yatsıdan sonra `null`.
  Vakit? next(DateTime now) =>
      Vakit.values.where((v) => times[v]!.isAfter(now)).firstOrNull;
}

/// Şehir seçilmemişken saate göre yaklaşık vakit (yalnız görünüm için).
Vakit roughVakit(DateTime now) => switch (now.hour) {
  < 5 => Vakit.yatsi,
  < 7 => Vakit.imsak,
  < 12 => Vakit.gunes,
  < 15 => Vakit.ogle,
  < 18 => Vakit.ikindi,
  < 20 => Vakit.aksam,
  _ => Vakit.yatsi,
};
