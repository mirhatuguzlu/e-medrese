/// Günün hangi diliminde uygulamaya girildiği.
enum VisitSlot {
  /// 03–06.
  seher,

  /// 06–11.
  sabah,

  /// 11–15.
  ogle,

  /// 15–18.
  ikindi,

  /// 18–22.
  aksam,

  /// 22–03.
  gece,
}

/// Bir görevin son 14 gündeki ve önceki 14 gündeki toplamı.
typedef TaskTrend = ({num now, num prev, int days});

/// Öğrencinin son haftalardaki alışkanlık özeti (`student_insight`).
///
/// Hoca bu sayıları görmez; cümlelere çevrilir. Süren dönemin puanı yoktur.
final class StudentInsight {
  /// Özet.
  const StudentInsight({
    required this.daysKnown,
    required this.visitDays,
    required this.weekendDays,
    required this.lastVisit,
    required this.slots,
    required this.possible,
    required this.possiblePrev,
    required this.marked,
    required this.markedPrev,
    required this.lastMark,
    required this.namaz,
    required this.tasks,
    required this.homeworkGiven,
    required this.homeworkDone,
    required this.homeworkLate,
  });

  /// RPC'nin döndürdüğü özetten oluşturur.
  factory StudentInsight.fromJson(Map<String, dynamic> json) {
    final slots = json['slots'] as Map<String, dynamic>;
    final tasks = json['tasks'] as Map<String, dynamic>;
    final homework = json['homework'] as Map<String, dynamic>;
    return StudentInsight(
      daysKnown: json['days_known'] as int,
      visitDays: json['visit_days'] as int,
      weekendDays: json['weekend_days'] as int,
      lastVisit: json['last_visit'] as int?,
      slots: {for (final s in VisitSlot.values) s: slots[s.name] as int},
      // Aktif program yoksa null gelir.
      possible: json['possible'] as int? ?? 0,
      possiblePrev: json['possible_prev'] as int? ?? 0,
      marked: json['marked'] as int,
      markedPrev: json['marked_prev'] as int,
      lastMark: json['last_mark'] as int?,
      namaz: (json['namaz'] as List<dynamic>).cast<int>(),
      tasks: {
        for (final e in tasks.entries)
          e.key: (
            now: (e.value as Map<String, dynamic>)['now'] as num,
            prev: (e.value as Map<String, dynamic>)['prev'] as num,
            days: (e.value as Map<String, dynamic>)['days'] as int,
          ),
      },
      homeworkGiven: homework['given'] as int,
      homeworkDone: homework['done'] as int,
      homeworkLate: homework['late'] as int,
    );
  }

  /// Analiz rızası kaç gün önce verildi.
  final int daysKnown;

  /// Son 28 günde uygulamaya girdiği gün sayısı.
  final int visitDays;

  /// Bunların hafta sonuna denk gelenleri.
  final int weekendDays;

  /// Son giriş kaç gün önce; hiç yoksa `null`.
  final int? lastVisit;

  /// Dilim -> o dilimde girdiği gün sayısı (son 28 gün).
  final Map<VisitSlot, int> slots;

  /// Son 14 günde görev işaretlenebilecek gün (program yoksa 0).
  final int possible;

  /// Ondan önceki 14 günde işaretlenebilecek gün.
  final int possiblePrev;

  /// Son 14 günde en az bir görev işaretlediği gün.
  final int marked;

  /// Ondan önceki 14 günde işaretlediği gün.
  final int markedPrev;

  /// Son işaret kaç gün önce; hiç yoksa `null`.
  final int? lastMark;

  /// Son 14 günde vakit vakit kılınan namaz (sabah, öğle, ikindi, akşam,
  /// yatsı).
  final List<int> namaz;

  /// Görev kimliği -> eğilim.
  final Map<String, TaskTrend> tasks;

  /// Son 60 günde verilen ödev.
  final int homeworkGiven;

  /// Yapılan ödev.
  final int homeworkDone;

  /// Geç yapılan ya da günü geçen ödev.
  final int homeworkLate;
}
