/// Dini günler, 2027 ve 2028.
///
/// Kaynak: Diyanet İşleri Başkanlığı, Vakit Hesaplama, dini günler listesi
/// (vakithesaplama.diyanet.gov.tr/icerik.php?icerik=154 ve 185).
// shortcut: liste 2028 sonunda biter; Diyanet 2029'u yayımlayınca eklenir.
library;

/// Bir dini gün.
final class HolyDay {
  /// Dini gün; [days] günden uzunsa ilk günü [start].
  const HolyDay(this.name, this.start, {this.days = 1, this.night = false});

  /// Ad.
  final String name;

  /// İlk gün, `yyyy-aa-gg`.
  final String start;

  /// Kaç gün sürer.
  final int days;

  /// Kandil: o günün akşamı başlayan gece.
  final bool night;

  /// İlk gün.
  DateTime get date => DateTime.parse(start);

  /// Son gün.
  DateTime get last => DateTime(date.year, date.month, date.day + days - 1);
}

/// Tarih sırasıyla dini günler.
const holyDays = [
  HolyDay('Miraç Kandili', '2027-01-04', night: true),
  HolyDay('Berat Kandili', '2027-01-22', night: true),
  HolyDay('Ramazan başlangıcı', '2027-02-08'),
  HolyDay('Kadir Gecesi', '2027-03-05', night: true),
  HolyDay('Ramazan Bayramı arefesi', '2027-03-08'),
  HolyDay('Ramazan Bayramı', '2027-03-09', days: 3),
  HolyDay('Kurban Bayramı arefesi', '2027-05-15'),
  HolyDay('Kurban Bayramı', '2027-05-16', days: 4),
  HolyDay('Hicri yılbaşı', '2027-06-06'),
  HolyDay('Aşure Günü', '2027-06-15'),
  HolyDay('Mevlid Kandili', '2027-08-13', night: true),
  HolyDay('Üç ayların başlangıcı', '2027-11-29'),
  HolyDay('Regaib Kandili', '2027-12-02', night: true),
  HolyDay('Miraç Kandili', '2027-12-24', night: true),
  HolyDay('Berat Kandili', '2028-01-11', night: true),
  HolyDay('Ramazan başlangıcı', '2028-01-28'),
  HolyDay('Kadir Gecesi', '2028-02-22', night: true),
  HolyDay('Ramazan Bayramı arefesi', '2028-02-25'),
  HolyDay('Ramazan Bayramı', '2028-02-26', days: 3),
  HolyDay('Kurban Bayramı arefesi', '2028-05-04'),
  HolyDay('Kurban Bayramı', '2028-05-05', days: 4),
  HolyDay('Hicri yılbaşı', '2028-05-25'),
  HolyDay('Aşure Günü', '2028-06-03'),
  HolyDay('Mevlid Kandili', '2028-08-02', night: true),
  HolyDay('Üç ayların başlangıcı', '2028-11-18'),
  HolyDay('Regaib Kandili', '2028-11-23', night: true),
  HolyDay('Miraç Kandili', '2028-12-13', night: true),
  HolyDay('Berat Kandili', '2028-12-30', night: true),
];

/// [today] itibarıyla süren ve gelecek günler; ilki sıradaki.
List<HolyDay> upcomingHolyDays(DateTime today) {
  final day = DateTime(today.year, today.month, today.day);
  return holyDays.where((h) => !h.last.isBefore(day)).toList();
}

/// [day]'e kalan gün; başladıysa 0.
int daysUntil(HolyDay day, DateTime today) {
  // UTC: yaz saatine geçen telefonlarda gün 23 saat sürebilir.
  final from = DateTime.utc(today.year, today.month, today.day);
  final d = day.date;
  final n = DateTime.utc(d.year, d.month, d.day).difference(from).inDays;
  return n < 0 ? 0 : n;
}
