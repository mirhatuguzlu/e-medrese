import 'package:e_medrese/domain/entities/prayer.dart';
import 'package:intl/intl.dart';

const _folds = {
  'İ': 'i', 'I': 'i', 'ı': 'i', 'î': 'i', 'Î': 'i', //
  'ş': 's', 'Ş': 's', 'ç': 'c', 'Ç': 'c', 'ğ': 'g', 'Ğ': 'g',
  'ö': 'o', 'Ö': 'o', 'ü': 'u', 'Ü': 'u', 'û': 'u', 'Û': 'u',
  'â': 'a', 'Â': 'a',
};

/// Arama için sadeleştirir: "Şanlıurfa" ve "sanliurfa" aynı olur; tire,
/// kesme işareti ve boşluk sayılmaz.
String foldTr(String s) => s
    .split('')
    .map((c) => _folds[c] ?? c)
    .join()
    .toLowerCase()
    .replaceAll(RegExp('[^a-z0-9]'), '');

const _months = [
  'Ocak',
  'Şubat',
  'Mart',
  'Nisan',
  'Mayıs',
  'Haziran',
  'Temmuz',
  'Ağustos',
  'Eylül',
  'Ekim',
  'Kasım',
  'Aralık',
];

const _weekdays = [
  'Pazartesi',
  'Salı',
  'Çarşamba',
  'Perşembe',
  'Cuma',
  'Cumartesi',
  'Pazar',
];

/// "9 Mart Salı".
String dayName(DateTime d) =>
    '${d.day} ${_months[d.month - 1]} ${_weekdays[d.weekday - 1]}';

/// "05:41".
String clockText(DateTime t) => DateFormat('HH:mm').format(t);

/// "2 saat 14 dakika"; yukarı yuvarlanır, vakit girmeden "0" demez.
String durationWords(Duration d) {
  final minutes = (d.inSeconds / 60).ceil();
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return [if (h > 0) '$h saat', if (m > 0 || h == 0) '$m dakika'].join(' ');
}

/// "Öğleye", "İkindiye": kalan süreyi söylerken.
String vakitDative(Vakit v) => switch (v) {
  Vakit.imsak => 'İmsaka',
  Vakit.gunes => 'Güneşin doğmasına',
  Vakit.ogle => 'Öğleye',
  Vakit.ikindi => 'İkindiye',
  Vakit.aksam => 'Akşama',
  Vakit.yatsi => 'Yatsıya',
};
