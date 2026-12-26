import 'package:e_medrese/domain/entities/journey.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:flutter_test/flutter_test.dart';

final _today = DateTime.utc(2026, 10, 28);
DateTime _ago(int days) => _today.subtract(Duration(days: days));

TaskEntry _e(String task, int daysAgo, {int item = 0, num value = 1}) =>
    TaskEntry(
      studentId: 'u1',
      taskId: task,
      day: _ago(daysAgo),
      item: item,
      value: value,
    );

void main() {
  test('girdi yoksa her şey sıfır, sıradaki rozet ilk kandil', () {
    final j = Journey(const [], _today);
    expect((j.streak, j.longestStreak, j.fullDays), (0, 0, 0));
    expect(j.next, JourneyBadge.firstLamp);
    expect(JourneyBadge.values.where((b) => b.earned(j)), isEmpty);
  });

  test('bugün işaretsizse seri dünden sürer, dün de boşsa biter', () {
    expect(Journey([_e('namaz', 1), _e('kitap', 2)], _today).streak, 2);
    expect(
      Journey([_e('namaz', 0), _e('namaz', 1), _e('kitap', 2)], _today).streak,
      3,
    );
    expect(Journey([_e('namaz', 2), _e('namaz', 3)], _today).streak, 0);
  });

  test('boş gün seriyi böler, en uzun seri kalır', () {
    final j = Journey([
      _e('namaz', 0),
      for (var i = 2; i < 9; i++) _e('namaz', i),
    ], _today);
    expect(j.streak, 1);
    expect(j.longestStreak, 7);
    // Seri bitse de rozet geri alınmaz.
    expect(JourneyBadge.sevenDays.earned(j), isTrue);
    expect(JourneyBadge.fortyDays.left(j), 39);
  });

  test('yaz saati bitişi seriyi bölmez', () {
    final j = Journey([for (var i = 0; i < 40; i++) _e('namaz', i)], _today);
    expect(j.streak, 40);
  });

  test('iki medreseye yazılan aynı gün bir kez, büyük olan sayılır', () {
    final j = Journey([
      for (var m = 0; m < 2; m++)
        for (var i = 0; i < 5; i++) _e('namaz', 0, item: i),
      _e('cuz', 0, value: 20),
      _e('cuz', 0, value: 8),
      _e('cuz', 1, value: 4),
    ], _today);
    expect(j.total('namaz'), 5);
    expect(j.fullDays, 1);
    expect(j.total('cuz'), 24);
  });

  test('gelecek gün, sıfır değer ve haftalık görev günü yakmaz', () {
    final j = Journey(
      [_e('namaz', -1), _e('kitap', 0, value: 0), _e('cevsen', 1, value: 2)],
      _today,
      weekly: {'cevsen'},
    );
    expect(j.litDays, isEmpty);
    expect(j.streak, 0);
    expect(j.total('namaz'), 0);
    expect(j.total('cevsen'), 2);
  });

  test('hatim 604 sayfada; sıradaki rozet en yakın olan', () {
    final j = Journey([
      for (var i = 0; i < 30; i++) _e('cuz', i, value: 20),
    ], _today);
    expect(JourneyBadge.tenJuz.earned(j), isTrue);
    expect(JourneyBadge.hatim.earned(j), isFalse);
    expect(j.next, JourneyBadge.hatim);
    expect(j.next!.left(j), 4);
  });

  test('okuma cümlesi', () {
    String s(num total, int daysLeft) =>
        readingSentence(total: total, target: 70, daysLeft: daysLeft);
    expect(s(0, 7), contains('Günde 10 sayfa yeter.'));
    expect(
      s(34, 4),
      'Bu hafta 34 sayfa okudun, haftalık hedefe 36 sayfa kaldı. '
      'Bugün dahil 4 gün var; günde 9 sayfa yeter.',
    );
    // 4 günde 40: günde 10, 7 günde 70.
    expect(s(40, 4), contains('Bu hızla hafta bitmeden ulaşırsın.'));
    expect(s(60, 1), endsWith('Bugün haftanın son günü.'));
    expect(s(70, 3), endsWith('haftalık hedefin tamam.'));
    expect(s(82, 3), contains('Hedefini 12 sayfa geçtin.'));
  });
}
