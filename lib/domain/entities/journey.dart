import 'dart:math';

import 'package:e_medrese/core/utils/format.dart';
import 'package:e_medrese/domain/entities/task.dart';

/// Öğrencinin bugüne kadarki yolculuğu: ışık serisi ve toplamlar.
final class Journey {
  /// [entries]'ten hesaplar; [today]'den sonraki günler sayılmaz.
  ///
  /// [weekly] görevler (cevşen) yapıldığı güne değil dönemin ilk gününe
  /// yazılır; seride olmayan bir günü yakmasın diye günlere katılmaz.
  factory Journey(
    List<TaskEntry> entries,
    DateTime today, {
    Set<String> weekly = const {},
  }) {
    // Aynı gün ve görevin ikinci kaydı başka medreseye yazılmıştır: aynı
    // okuma iki kez toplanmasın, büyük olan sayılır.
    final best = <(String, DateTime, int), num>{};
    for (final e in entries) {
      if (e.value <= 0 || e.day.isAfter(today)) continue;
      final key = (e.taskId, e.day, e.item);
      best[key] = max(best[key] ?? 0, e.value);
    }

    final lit = <DateTime>{};
    final totals = <String, num>{};
    final vakit = <DateTime, int>{};
    for (final MapEntry(key: (task, day, _), :value) in best.entries) {
      if (!weekly.contains(task)) lit.add(day);
      totals[task] = (totals[task] ?? 0) + value;
      if (task == 'namaz') vakit[day] = (vakit[day] ?? 0) + 1;
    }

    DateTime before(DateTime d) => d.subtract(const Duration(days: 1));
    int streakTo(DateTime last) {
      var n = 0;
      for (var d = last; lit.contains(d); d = before(d)) {
        n++;
      }
      return n;
    }

    var longest = 0;
    for (final d in lit) {
      // Yalnız serinin son gününden geriye sayılır.
      if (!lit.contains(d.add(const Duration(days: 1)))) {
        longest = max(longest, streakTo(d));
      }
    }
    return Journey._(
      litDays: lit,
      // Bugün henüz işaretlenmediyse seri dünden sürer.
      streak: streakTo(lit.contains(today) ? today : before(today)),
      longestStreak: longest,
      totals: totals,
      fullDays: vakit.values.where((n) => n >= 5).length,
    );
  }

  const Journey._({
    required this.litDays,
    required this.streak,
    required this.longestStreak,
    required this.totals,
    required this.fullDays,
  });

  /// En az bir işareti olan günler.
  final Set<DateTime> litDays;

  /// Süren seri (gün).
  final int streak;

  /// En uzun seri (gün).
  final int longestStreak;

  /// Görev kimliği -> toplam (vakit, sayfa, kez).
  final Map<String, num> totals;

  /// Beş vaktin tamam olduğu gün sayısı.
  final int fullDays;

  /// Görevin toplamı.
  num total(String taskId) => totals[taskId] ?? 0;

  /// En çok yaklaşılan, henüz kazanılmamış rozet; hepsi kazanıldıysa `null`.
  JourneyBadge? get next {
    JourneyBadge? best;
    for (final b in JourneyBadge.values) {
      if (b.earned(this)) continue;
      if (best == null || b.progress(this) > best.progress(this)) best = b;
    }
    return best;
  }
}

/// Rozetin saydığı şey.
enum BadgeMeasure {
  /// Toplam vakit.
  vakit('vakit'),

  /// Üst üste ışık yanan gün.
  streak('gün'),

  /// Beş vaktin tamam olduğu gün.
  fullDay('gün'),

  /// Kur'an sayfası.
  cuz('sayfa'),

  /// Risale sayfası.
  risale('sayfa'),

  /// Kitap sayfası.
  kitap('sayfa');

  const BadgeMeasure(this.unit);

  /// Birim.
  final String unit;
}

/// Yolculukta kazanılan rozetler.
enum JourneyBadge {
  /// İlk vakit.
  firstLamp('İlk kandil', 'İlk vaktini işaretle', .vakit, 1),

  /// Bir gün beş vakit.
  fullDay('Beş vakit günü', 'Bir günün beş vaktini kıl', .fullDay, 1),

  /// 7 günlük seri.
  sevenDays('Yedi gün ışık', 'Yedi gün üst üste işaretle', .streak, 7),

  /// 40 günlük seri.
  fortyDays('Kırk gün', 'Kırk gün üst üste işaretle', .streak, 40),

  /// 100 vakit.
  hundred('100 vakit', 'Toplam 100 vakit kıl', .vakit, 100),

  /// 1000 vakit.
  thousand('Bin vakit', 'Toplam 1000 vakit kıl', .vakit, 1000),

  /// 7 tam gün.
  sevenFull('Yedi tam gün', 'Yedi günün beş vaktini de kıl', .fullDay, 7),

  /// Bir cüz.
  juz('Bir cüz', "Kur'an-ı Kerim'den 20 sayfa oku", .cuz, 20),

  /// On cüz.
  tenJuz('On cüz', "Kur'an-ı Kerim'den 200 sayfa oku", .cuz, 200),

  /// Hatim.
  hatim('İlk hatim', "Kur'an-ı Kerim'in 604 sayfasını oku", .cuz, 604),

  /// 100 sayfa risale.
  risale('Nur yolcusu', "Risale-i Nur'dan 100 sayfa oku", .risale, 100),

  /// 300 sayfa kitap.
  kitap('Kitap dostu', '300 sayfa İslami kitap oku', .kitap, 300);

  const JourneyBadge(this.title, this.how, this.measure, this.goal);

  /// Ad.
  final String title;

  /// Nasıl kazanıldığı.
  final String how;

  /// Neyi saydığı.
  final BadgeMeasure measure;

  /// Gereken miktar.
  final int goal;

  /// Kazanıldı mı; seri sonradan bitse de rozet kalır.
  bool earned(Journey j) =>
      (measure == BadgeMeasure.streak ? j.longestStreak : _done(j)) >= goal;

  num _done(Journey j) => switch (measure) {
    BadgeMeasure.vakit => j.total('namaz'),
    BadgeMeasure.streak => j.streak,
    BadgeMeasure.fullDay => j.fullDays,
    BadgeMeasure.cuz => j.total('cuz'),
    BadgeMeasure.risale => j.total('risale'),
    BadgeMeasure.kitap => j.total('kitap'),
  };

  /// Kalan miktar; kazanıldıysa 0.
  num left(Journey j) => earned(j) ? 0 : goal - _done(j);

  /// 0–1 arası ilerleme.
  double progress(Journey j) => 1 - left(j) / goal;
}

/// Haftalık okumanın cümlesi: ne kadar okundu, hedefe ne kaldı, bu hızla ne
/// olur. [daysLeft] bugün dahil dönemin kalan günü (1–7).
String readingSentence({
  required num total,
  required num target,
  required int daysLeft,
}) {
  final left = target - total;
  if (left <= 0) {
    final done =
        'Bu hafta ${formatPoints(total)} sayfa okudun, haftalık hedefin tamam.';
    return left == 0
        ? done
        : '$done Hedefini ${formatPoints(-left)} sayfa geçtin.';
  }
  final perDay = (left / daysLeft).ceil();
  if (total <= 0) {
    return 'Haftalık hedef ${formatPoints(target)} sayfa. '
        '${daysLeft == 1 ? 'Bugün haftanın son günü; okuduğun her sayfa '
                  'kıymetli.' : 'Günde $perDay sayfa yeter.'}';
  }
  final now =
      'Bu hafta ${formatPoints(total)} sayfa okudun, haftalık hedefe '
      '${formatPoints(left)} sayfa kaldı.';
  if (daysLeft == 1) return '$now Bugün haftanın son günü.';
  // Bugün bitmediği için geçen gün sayısına dahil edilir; hız abartılmaz.
  final elapsed = 8 - daysLeft;
  return total / elapsed * 7 >= target
      ? '$now Bu hızla hafta bitmeden ulaşırsın.'
      : '$now Bugün dahil $daysLeft gün var; günde $perDay sayfa yeter.';
}
