import 'package:e_medrese/domain/entities/insight_report.dart';
import 'package:e_medrese/domain/entities/student_insight.dart';
import 'package:flutter_test/flutter_test.dart';

StudentInsight _insight({
  int daysKnown = 60,
  int visitDays = 25,
  int weekendDays = 7,
  int? lastVisit = 0,
  Map<VisitSlot, int> slots = const {},
  int possible = 14,
  int possiblePrev = 14,
  int marked = 12,
  int markedPrev = 12,
  int? lastMark = 1,
  List<int> namaz = const [0, 0, 0, 0, 0],
  Map<String, TaskTrend> tasks = const {},
  (int, int, int) homework = (0, 0, 0),
}) => StudentInsight(
  daysKnown: daysKnown,
  visitDays: visitDays,
  weekendDays: weekendDays,
  lastVisit: lastVisit,
  slots: {for (final s in VisitSlot.values) s: slots[s] ?? 0},
  possible: possible,
  possiblePrev: possiblePrev,
  marked: marked,
  markedPrev: markedPrev,
  lastMark: lastMark,
  namaz: namaz,
  tasks: tasks,
  homeworkGiven: homework.$1,
  homeworkDone: homework.$2,
  homeworkLate: homework.$3,
);

String _story(InsightReport r) => r.paragraphs.join('\n');

void main() {
  test('istikrarlı sabah insanı', () {
    final r = describeStudent(
      _insight(
        slots: {VisitSlot.seher: 20, VisitSlot.aksam: 8},
        marked: 14,
        markedPrev: 13,
        namaz: [13, 14, 14, 14, 13],
        tasks: {'risale': (now: 60, prev: 30, days: 12)},
        homework: (4, 4, 0),
      ),
      'Ali Veli',
    );
    expect(r.headline, 'İstikrarlı bir sabah insanı.');
    expect(r.attention, isFalse);
    expect(r.paragraphs, hasLength(5));
    expect(_story(r), contains('neredeyse her gün, çoğu zaman seher vaktinde'));
    expect(_story(r), contains('Beş vakti de düzenli'));
    expect(_story(r), contains('Risale-i Nur okuması büyüyor'));
    expect(_story(r), contains('gününde getiriyor'));
    expect(r.draft, startsWith('Selamün aleyküm Ali, '));
  });

  test('yeni rıza veren hakkında huy uydurulmaz', () {
    final r = describeStudent(
      _insight(daysKnown: 2, visitDays: 2, slots: {VisitSlot.gece: 2}),
      'Ayşe',
    );
    expect(r.headline, contains('yeterince tanımıyoruz'));
    expect(r.attention, isFalse);
    expect(_story(r), isNot(contains('gece')));
  });

  test('bomboş kayıt sıfıra bölmez', () {
    final r = describeStudent(
      _insight(
        daysKnown: 0,
        visitDays: 0,
        weekendDays: 0,
        lastVisit: null,
        possible: 0,
        possiblePrev: 0,
        marked: 0,
        markedPrev: 0,
        lastMark: null,
      ),
      '',
    );
    expect(r.headline, contains('yeterince tanımıyoruz'));
    expect(r.draft, startsWith('Selamün aleyküm, '));
  });

  test('az iz bırakan ama kaybolmayan da tanınmıyor sayılır', () {
    final r = describeStudent(
      _insight(visitDays: 2, marked: 1, markedPrev: 0, lastVisit: 3),
      'Can',
    );
    expect(r.headline, contains('yeterince tanımıyoruz'));
  });

  test('28 gündür girişi olmayan yeni sayılmaz, hâli sorulur', () {
    final r = describeStudent(
      _insight(
        visitDays: 0,
        weekendDays: 0,
        lastVisit: null,
        marked: 0,
        markedPrev: 10,
        lastMark: 25,
      ),
      'Ömer',
    );
    expect(r.attention, isTrue);
    expect(_story(r), contains('Haftalardır'));
    expect(_story(r), contains('düzenli işaretliyordu'));
    // Mesaj talebeye gider; gözlemi ele vermez.
    expect(r.draft, isNot(contains('görünm')));
  });

  test('temposu düşen', () {
    final r = describeStudent(
      _insight(marked: 5, markedPrev: 13, lastMark: 2),
      'Zeynep',
    );
    expect(r.headline, contains('Temposu düştü'));
    expect(r.attention, isTrue);
    expect(_story(r), contains('yavaşlamış'));
  });

  test('yükselişte', () {
    final r = describeStudent(_insight(marked: 11, markedPrev: 4), 'Hasan');
    expect(r.headline, contains('Yükselişte'));
    expect(r.attention, isFalse);
  });

  test('sık uğrayıp işaretlemeyen', () {
    final r = describeStudent(
      _insight(marked: 0, markedPrev: 0, lastMark: null),
      'Elif',
    );
    expect(r.headline, contains('Sık uğruyor'));
    expect(r.attention, isTrue);
    expect(_story(r), isNot(contains('Namaz')));
  });

  test('görevde düzenli, ödevde günü geçen', () {
    final r = describeStudent(_insight(homework: (5, 1, 4)), 'Yusuf');
    expect(r.headline, 'Görevlerinde düzenli ama ödevleri birikiyor.');
    expect(r.attention, isTrue);
  });

  test('henüz günü gelmemiş ödev ihmal sayılmaz', () {
    final r = describeStudent(_insight(homework: (3, 0, 0)), 'Yusuf');
    expect(r.attention, isFalse);
    expect(_story(r), contains('henüz bekliyor'));
  });

  test('hafta sonu toparlayan', () {
    final r = describeStudent(
      _insight(visitDays: 8, weekendDays: 6, marked: 6, markedPrev: 6),
      'Fatma',
    );
    expect(r.headline, contains('hafta sonu toparlıyor'));
  });

  test('en düzenli ve en boş vakit, yargılamadan', () {
    final r = describeStudent(
      _insight(marked: 10, markedPrev: 10, namaz: [2, 7, 8, 9, 12]),
      'Emre',
    );
    expect(
      _story(r),
      allOf(
        contains('en düzenli yeri yatsı tutuyor, sabah daha çok boş'),
        contains('kılmadığı anlamına gelmez'),
      ),
    );
  });

  test('program yokken görev, trend ve namaz cümlesi kurulmaz', () {
    final r = describeStudent(
      _insight(possible: 0, possiblePrev: 0, namaz: [5, 5, 5, 5, 5]),
      'Mert',
    );
    expect(r.headline, 'Uygulamaya neredeyse her gün uğruyor.');
    expect(_story(r), isNot(contains('Namaz')));
    expect(_story(r), isNot(contains('Önceki')));
    expect(r.paragraphs, hasLength(3));
  });

  test('yeni izin verenin sıklığı izinden beri geçen güne göre', () {
    final r = describeStudent(
      _insight(daysKnown: 8, visitDays: 9, possible: 0, possiblePrev: 0),
      'Mert',
    );
    expect(r.headline, contains('neredeyse her gün'));
  });

  test('her durumda 3–5 paragraf; rakam, yüzde ve puan yok', () {
    for (final known in [0, 8, 60]) {
      for (final visits in [0, 2, 5, 15, 28]) {
        for (final possible in [0, 2, 3, 14]) {
          for (final marked in [0, 2, 5, 9, 14]) {
            for (final prev in [0, 7, 14]) {
              for (final hw in [(0, 0, 0), (4, 3, 1), (4, 0, 1), (4, 1, 3)]) {
                final r = describeStudent(
                  _insight(
                    daysKnown: known,
                    visitDays: visits,
                    weekendDays: visits ~/ 3,
                    lastVisit: visits == 0 ? null : 1,
                    slots: {VisitSlot.ogle: visits ~/ 2},
                    possible: possible,
                    possiblePrev: prev,
                    marked: marked,
                    markedPrev: prev,
                    lastMark: marked == 0 ? null : 1,
                    namaz: [marked, marked, marked ~/ 2, marked, 0],
                    tasks: {
                      'cuz': (now: marked, prev: prev, days: marked),
                      'kitap': (now: marked, prev: 0, days: marked),
                    },
                    homework: hw,
                  ),
                  'Ali',
                );
                expect(r.paragraphs.length, inInclusiveRange(3, 5));
                expect(
                  [r.headline, ...r.paragraphs, r.suggestion, r.draft].join(),
                  isNot(matches(RegExp('[0-9%]|puan|NaN|Infinity'))),
                );
              }
            }
          }
        }
      }
    }
  });
}
