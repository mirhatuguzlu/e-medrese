import 'dart:math';

import 'package:e_medrese/core/constants/game_hicret.dart';
import 'package:e_medrese/core/constants/game_letters.dart';
import 'package:e_medrese/core/constants/game_pairs.dart';
import 'package:e_medrese/core/constants/game_quiz.dart';
import 'package:e_medrese/core/constants/game_words.dart';
import 'package:e_medrese/core/utils/format.dart';
import 'package:e_medrese/domain/entities/game_logic.dart';

// ---------------------------------------------------------------- Günün kelimesi

/// Günün kelimesindeki harf sayısı.
const dailyLength = 5;

/// Günün kelimesinde tahmin hakkı.
const dailyTries = 6;

/// Günün kelimesi olabilecek kelimeler.
final List<(String, String)> dailyWords = [
  for (final w in gameWords)
    if (w.$1.length == dailyLength) w,
];

/// Takvim gününün sayısı; saat diliminden ve yaz saatinden etkilenmez.
int dayNumber(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

/// O gün herkese aynı çıkan kelime ve anlamı; liste bitmeden tekrar etmez.
(String, String) dailyWord(int day) {
  final n = dailyWords.length;
  var step = 17;
  while (step.gcd(n) != 1) {
    step++;
  }
  return dailyWords[day * step % n];
}

/// Tahmindeki harfin durumu.
enum LetterMark {
  /// Kelimede yok.
  absent('kelimede yok'),

  /// Kelimede var, yeri başka.
  present('başka yerde'),

  /// Yeri de doğru.
  right('doğru yerde');

  const LetterMark(this.label);

  /// Ekran okuyucunun söylediği durum.
  final String label;
}

/// [guess]'in harflerini [word] ile karşılaştırır. Aynı harf kelimede kaç kez
/// geçiyorsa en çok o kadar işaretlenir.
List<LetterMark> markGuess(String guess, String word) {
  final marks = List.filled(guess.length, LetterMark.absent);
  final rest = <String>[];
  for (var i = 0; i < word.length; i++) {
    if (guess[i] == word[i]) {
      marks[i] = LetterMark.right;
    } else {
      rest.add(word[i]);
    }
  }
  for (var i = 0; i < guess.length; i++) {
    if (marks[i] == LetterMark.absent && rest.remove(guess[i])) {
      marks[i] = LetterMark.present;
    }
  }
  return marks;
}

/// Günün kelimesini [day]'de bilince yeni seri; dün bilinmediyse 1'den başlar.
int nextDailyRun({required int? lastDay, required int run, required int day}) =>
    lastDay == day - 1 ? run + 1 : 1;

// -------------------------------------------------------------------- Kelime avı

/// Harf tablosunda saklı kelimeler. Kelimeler sağa, aşağı ya da sağ aşağı
/// çapraz yazılır.
class WordHunt {
  /// [count] kelimeyi [size] x [size] tabloya saklar.
  WordHunt(Random random, {this.size = 8, int count = 6}) {
    while (!_build(random, count)) {}
  }

  static const _filler = 'AAABCÇDEEEFGHIİİKLLMNNOPRRSŞTTUÜVYZ';

  /// Kenar uzunluğu.
  final int size;

  /// Saklı kelimeler (büyük harfle) ve anlamları.
  late List<(String, String)> words;

  /// Tablonun harfleri, satır satır.
  late List<String> cells;

  /// Bulunan kelimeler ve kareleri.
  final found = <String, List<int>>{};

  /// Hepsi bulundu mu.
  bool get done => found.length == words.length;

  bool _build(Random random, int count) {
    words = [];
    for (final (w, clue) in List.of(gameWords)..shuffle(random)) {
      final word = upperTr(w);
      if (words.length == count) break;
      if (word.length > size - 1) continue;
      // Biri ötekinin içinde geçen kelimeler bir arada olmasın.
      if (words.any((o) => o.$1.contains(word) || word.contains(o.$1))) {
        continue;
      }
      words.add((word, clue));
    }
    final grid = List<String?>.filled(size * size, null);
    for (final (word, _) in words) {
      var placed = false;
      for (var t = 0; t < 80 && !placed; t++) {
        final (dr, dc) = const [(0, 1), (1, 0), (1, 1)][random.nextInt(3)];
        final r = random.nextInt(size - dr * (word.length - 1));
        final c = random.nextInt(size - dc * (word.length - 1));
        final at = [
          for (var i = 0; i < word.length; i++)
            (r + dr * i) * size + c + dc * i,
        ];
        placed = at.indexed.every(
          (e) => grid[e.$2] == null || grid[e.$2] == word[e.$1],
        );
        if (placed) {
          for (final (i, cell) in at.indexed) {
            grid[cell] = word[i];
          }
        }
      }
      if (!placed) return false;
    }
    cells = [
      for (final g in grid) g ?? _filler[random.nextInt(_filler.length)],
    ];
    return true;
  }

  /// [from]'dan [to]'ya doğru giden kareler. Parmak tam düz gitmese de en
  /// yakın düz ya da çapraz yöne oturur, tablonun dışına taşmaz.
  List<int> line(int from, int to) {
    final r = from ~/ size;
    final c = from % size;
    final dr = to ~/ size - r;
    final dc = to % size - c;
    final length = max(dr.abs(), dc.abs());
    final sr = dr.abs() * 2 < length ? 0 : dr.sign;
    final sc = dc.abs() * 2 < length ? 0 : dc.sign;
    bool inside(int v) => v >= 0 && v < size;
    return [
      for (var i = 0; i <= length; i++)
        if (inside(r + sr * i) && inside(c + sc * i))
          (r + sr * i) * size + c + sc * i,
    ];
  }

  /// [selection] aranan bir kelimeyse işaretler ve döner. Tersten seçmek de
  /// sayılır.
  (String, String)? select(List<int> selection) {
    final text = selection.map((i) => cells[i]).join();
    final back = selection.reversed.map((i) => cells[i]).join();
    for (final w in words) {
      if (found.containsKey(w.$1) || (w.$1 != text && w.$1 != back)) continue;
      found[w.$1] = selection;
      return w;
    }
    return null;
  }
}

// --------------------------------------------------------------------- Hızlı tur

/// "Terim: anlam" cümlesi; doğru ya da başka bir terimin anlamıyla.
class SpeedCard {
  /// Kart.
  const SpeedCard(this.pair, this.shown);

  /// Terim ve gerçek anlamı.
  final (String, String) pair;

  /// Ekranda yazan anlam.
  final String shown;

  /// Yazan anlam doğru mu.
  bool get isTrue => shown == pair.$2;
}

/// Hızlı turun terimleri. Esmaül Hüsna alınmaz: Allah'ın bir ismine başka bir
/// isminin anlamı "yanlış" diye sorulmasın.
final List<(String, String)> speedPairs = memoryPairs
    .skipWhile((p) => p.$1 != 'Kıyam')
    .toList();

/// Başka terimin anlamıyla da doğru sayılabilecek ikililer; "yanlış" diye
/// sorulmaz. Kunutun sözlük anlamlarından biri ayakta durmaktır, kıraat bir
/// okuma ilminin de adıdır, teravih hadiste Ramazan kıyamı diye geçer.
const speedAmbiguous = {
  ('Kunut', 'Kıyam'),
  ('Kıraat', 'Tecvid'),
  ('Kıyam', 'Teravih'),
};

/// Karışık bir deste; her terim bir kez geçer.
List<SpeedCard> speedDeck(Random random) => [
  for (final p in List.of(speedPairs)..shuffle(random))
    SpeedCard(p, random.nextBool() ? p.$2 : _otherMeaning(p, random)),
];

String _otherMeaning((String, String) pair, Random random) {
  final others = [
    for (final o in speedPairs)
      if (o != pair && !speedAmbiguous.contains((pair.$1, o.$1))) o.$2,
  ];
  return others[random.nextInt(others.length)];
}

// -------------------------------------------------------------------- Hicret yolu

/// Bir durağa varmak için sorulan soru sayısı.
const hicretQuestions = 5;

/// Durağa varmak için gereken doğru.
const hicretNeeded = 4;

/// [stop] durağının soruları.
List<QuizRound> pickHicret(int stop, Random random) => [
  for (final q
      in (quizQuestions
              .where((q) => hicretStops[stop].levels.contains(q.level))
              .toList()
            ..shuffle(random))
          .take(hicretQuestions))
    QuizRound(q, random),
];

// ------------------------------------------------------------------- Kandil uçur

/// Gökyüzüne yükselen harfli kandil.
class SkyLantern {
  /// Kandil.
  SkyLantern(this.id, this.letter, this.lane);

  /// Kimliği.
  final int id;

  /// Üstündeki harf.
  final ArabicLetter letter;

  /// Yükseldiği sütun.
  final int lane;

  /// 0 yerde, 1 gökyüzünün üstünde.
  double y = 0;
}

/// Kandil uçur: istenen harfi taşıyan kandillere dokunulur. Yanlış kandil ya
/// da kaçan doğru kandil bir can götürür.
class LanternSky {
  /// Oyun.
  LanternSky(this._random) {
    _nextTarget();
  }

  /// Sütun sayısı.
  static const lanes = 4;

  /// Bir harften yakalanacak kandil; sonra harf değişir, hız artar.
  static const perTarget = 5;

  static const _gap = 0.17;
  final Random _random;
  final List<ArabicLetter> _queue = [];
  int _ids = 0;
  int _sinceTarget = 0;
  int _caught = 0;

  /// Gökteki kandiller.
  final sky = <SkyLantern>[];

  /// Aranan harf.
  late ArabicLetter target;

  /// Yeni harf gösterilirken kalan saniye; bu sırada gök durur.
  double announce = 0;

  /// Yakalanan kandil.
  int score = 0;

  /// Kalan can.
  int lives = 3;

  /// Geçilen harf sayısı.
  int level = 0;

  /// Oyun bitti mi.
  bool get over => lives <= 0;

  /// Saniyede alınan yol.
  double get speed => min(0.15 + 0.018 * level, 0.42);

  void _nextTarget() {
    if (_queue.isEmpty) _queue.addAll(List.of(arabicLetters)..shuffle(_random));
    target = _queue.removeLast();
    sky.clear();
    _caught = 0;
    _sinceTarget = 0;
    announce = 2;
  }

  void _spawn() {
    // En geç üç kandilde bir aranan harf gelir.
    final hit = _sinceTarget >= 2 || _random.nextInt(5) < 2;
    _sinceTarget = hit ? 0 : _sinceTarget + 1;
    final others = [
      for (final l in arabicLetters)
        if (l != target) l,
    ];
    final similar = [
      for (final l in others)
        if (l.shape == target.shape) l,
    ];
    final pool = similar.isNotEmpty && _random.nextBool() ? similar : others;
    var lane = _random.nextInt(lanes);
    if (sky.isNotEmpty && sky.last.lane == lane) lane = (lane + 1) % lanes;
    sky.add(
      SkyLantern(
        _ids++,
        hit ? target : pool[_random.nextInt(pool.length)],
        lane,
      ),
    );
  }

  /// [dt] saniye ilerletir; aranan bir kandil kaçtıysa `true`.
  bool tick(double dt) {
    if (over) return false;
    if (announce > 0) {
      announce -= dt;
      return false;
    }
    for (final l in sky) {
      l.y += speed * dt;
    }
    final gone = sky.where((l) => l.y >= 1).toList();
    sky.removeWhere((l) => l.y >= 1);
    final missed = gone.where((l) => l.letter == target).length;
    lives -= missed;
    if (!over && (sky.isEmpty || sky.last.y >= _gap)) _spawn();
    return missed > 0;
  }

  /// [lantern]'a dokunur; aranan harfse `true`.
  bool tap(SkyLantern lantern) {
    if (over || !sky.remove(lantern)) return false;
    if (lantern.letter != target) {
      lives--;
      return false;
    }
    score++;
    if (++_caught == perTarget) {
      level++;
      _nextTarget();
    }
    return true;
  }
}
