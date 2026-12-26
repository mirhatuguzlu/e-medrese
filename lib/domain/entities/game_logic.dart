import 'dart:math';

import 'package:e_medrese/core/constants/game_letters.dart';
import 'package:e_medrese/core/constants/game_orders.dart';
import 'package:e_medrese/core/constants/game_quiz.dart';
import 'package:e_medrese/core/utils/format.dart';

/// [value], eski rekor [old]'dan iyi mi; [lower] ise küçük olan iyidir.
bool isRecord(int? old, int value, {bool lower = false}) =>
    old == null ? lower || value > 0 : (lower ? value < old : value > old);

/// Şıkları karıştırılmış soru.
class QuizRound {
  /// [question]'ın şıklarını karıştırır.
  QuizRound(this.question, Random random)
    : options = [question.answer, ...question.wrong]..shuffle(random);

  /// Soru.
  final QuizQuestion question;

  /// Ekrandaki sırayla dört şık.
  final List<String> options;
}

/// Kolaydan zora 4 + 4 + 2 soru.
List<QuizRound> pickQuiz(Random random) => [
  for (final (level, count) in const [
    (QuizLevel.kolay, 4),
    (QuizLevel.orta, 4),
    (QuizLevel.zor, 2),
  ])
    for (final q
        in (quizQuestions.where((q) => q.level == level).toList()
              ..shuffle(random))
            .take(count))
      QuizRound(q, random),
];

/// Eşini bul tahtası. Eş olmayan iki kart, sıradaki karta dokunulana kadar
/// açık kalır; okumak için süre baskısı olmaz.
class MemoryBoard {
  /// [pairs]'in terim ve anlam kartlarını karıştırır.
  MemoryBoard(List<(String, String)> pairs, Random random)
    : cards = [
        for (final (i, p) in pairs.indexed) ...[(i, p.$1), (i, p.$2)],
      ]..shuffle(random);

  /// Kartlar: çiftin sayısı ve yazısı.
  final List<(int, String)> cards;

  /// Eşi bulunan çiftler.
  final matched = <int>{};

  /// Açık duran, eşi bulunmamış kartların yerleri.
  final open = <int>[];

  /// Açılan ikili sayısı.
  int moves = 0;

  /// Açık iki kart eş değil mi.
  bool get miss => open.length == 2;

  /// Bütün çiftler bulundu mu.
  bool get done => matched.length * 2 == cards.length;

  /// [i]'deki kartın yazısı görünüyor mu.
  bool isFaceUp(int i) => open.contains(i) || matched.contains(cards[i].$1);

  /// [i]'deki kartı açar; bir çift tamamlandıysa `true`.
  bool flip(int i) {
    if (miss) {
      // Açık karta dokunmak yalnız kartları kapatır.
      final reopened = open.contains(i);
      open.clear();
      if (reopened) return false;
    }
    if (isFaceUp(i)) return false;
    open.add(i);
    if (open.length < 2) return false;
    moves++;
    if (cards[open.first].$1 != cards[i].$1) return false;
    matched.add(cards[i].$1);
    open.clear();
    return true;
  }
}

/// Sıraya dizilen bir dizi.
class OrderRound {
  /// [set]'in adımlarını karıştırır; doğru sırada başlamaz.
  OrderRound(this.set, Random random) : left = List.of(set.steps) {
    do {
      left.shuffle(random);
    } while (left.first == set.steps.first);
  }

  /// Dizi.
  final OrderSet set;

  /// Henüz seçilmemiş adımlar.
  final List<String> left;

  /// Yanlış dokunuş sayısı.
  int mistakes = 0;

  /// Sıradaki adımda yapılan yanlış.
  int missesHere = 0;

  /// Yerine konan adımlar.
  List<String> get placed =>
      set.steps.sublist(0, set.steps.length - left.length);

  /// Sıradaki doğru adım; dizi bittiyse `null`.
  String? get next =>
      left.isEmpty ? null : set.steps[set.steps.length - left.length];

  /// [step] sıradaki adımsa yerine koyar.
  bool tap(String step) {
    if (step == next) {
      left.remove(step);
      missesHere = 0;
      return true;
    }
    mistakes++;
    missesHere++;
    return false;
  }
}

/// Harfleri karışık kelime.
class WordPuzzle {
  /// [word]'ün harflerini karıştırır; harfler kelimenin kendisini yazmaz.
  WordPuzzle(String word, this.clue, Random random) : word = upperTr(word) {
    tiles = this.word.split('');
    do {
      tiles.shuffle(random);
    } while (tiles.join() == this.word);
  }

  /// Büyük harfle kelime.
  final String word;

  /// İpucu cümlesi.
  final String clue;

  /// Karışık harfler.
  late final List<String> tiles;

  /// Seçilen harflerin [tiles] içindeki yerleri. Aynı harf iki kez
  /// geçebildiği için harf değil yer tutulur.
  final picked = <int>[];

  /// Harf açtırıldı mı.
  bool hinted = false;

  /// Yazılan kısım.
  String get typed => picked.map((i) => tiles[i]).join();

  /// Bütün harfler dizildi mi.
  bool get full => picked.length == tiles.length;

  /// Kelime bulundu mu.
  bool get solved => typed == word;

  /// [i]'deki harfi ekler.
  void pick(int i) {
    if (!picked.contains(i)) picked.add(i);
  }

  /// Son harfi geri alır.
  void undo() {
    if (picked.isNotEmpty) picked.removeLast();
  }

  /// İlk yanlış harften sonrasını geri alıp doğru harfi koyar.
  void hint() {
    if (solved) return;
    hinted = true;
    while (!word.startsWith(typed)) {
      picked.removeLast();
    }
    final letter = word[picked.length];
    picked.add(
      List.generate(
        tiles.length,
        (i) => i,
      ).firstWhere((i) => tiles[i] == letter && !picked.contains(i)),
    );
  }
}

/// Elif-ba oyununun türü.
enum LetterMode {
  /// Harfi görüp adını seçmek.
  ad('Harfin adını bul', 'Harfi görürsün, adını seçersin.'),

  /// Adı okuyup harfi seçmek.
  harf('Adından harfi bul', 'Adını okursun, harfi seçersin.'),

  /// Kelime içindeki biçiminden tanımak.
  bicim(
    'Kelime içinde tanı',
    'Harfin başta, ortada ve sonda aldığı biçimi görürsün.',
  );

  const LetterMode(this.label, this.info);

  /// Ekranda görünen ad.
  final String label;

  /// Kısa açıklama.
  final String info;
}

/// Bir harf sorusu.
class LetterRound {
  /// [letter] için dört şık hazırlar; yanlışların en çok ikisi benzer
  /// yazılan harflerdendir.
  LetterRound(this.letter, LetterMode mode, Random random)
    : place = mode == LetterMode.bicim
          ? letter.places[random.nextInt(letter.places.length)]
          : null {
    final others = arabicLetters.where((l) => l != letter).toList()
      ..shuffle(random);
    final similar = others.where((l) => l.shape == letter.shape).take(2);
    options = [
      letter,
      ...{...similar, ...others}.take(3),
    ]..shuffle(random);
  }

  /// Sorulan harf.
  final ArabicLetter letter;

  /// Kelimedeki yeri; yalnız [LetterMode.bicim]'de dolu.
  final LetterPlace? place;

  /// Dört şık.
  late final List<ArabicLetter> options;

  /// Harfin ekrandaki yazılışı.
  String get glyph => switch (place) {
    final p? => letter.at(p),
    null => letter.char,
  };
}

/// Her harf bir kez sorulur.
List<LetterRound> pickLetters(LetterMode mode, Random random) => [
  for (final l in List.of(arabicLetters)..shuffle(random))
    LetterRound(l, mode, random),
];
