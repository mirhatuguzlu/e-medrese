import 'dart:math';

import 'package:e_medrese/core/constants/game_letters.dart';
import 'package:e_medrese/core/constants/game_orders.dart';
import 'package:e_medrese/core/constants/game_pairs.dart';
import 'package:e_medrese/core/constants/game_quiz.dart';
import 'package:e_medrese/core/constants/game_words.dart';
import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/domain/entities/game_logic.dart';
import 'package:e_medrese/presentation/features/games/quiz_game_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  group('içerik', () {
    test('sorular: yeterli, tekrarsız, şıklar farklı', () {
      expect(quizQuestions.length, greaterThanOrEqualTo(120));
      expect(quizQuestions.map((q) => q.text).toSet(), hasLength(177));
      for (final q in quizQuestions) {
        expect(q.wrong, hasLength(3), reason: q.text);
        expect({q.answer, ...q.wrong}, hasLength(4), reason: q.text);
        expect(q.why, endsWith('.'), reason: q.text);
      }
      for (final t in QuizTopic.values) {
        for (final l in QuizLevel.values) {
          expect(
            quizQuestions.where((q) => q.topic == t && q.level == l),
            isNotEmpty,
            reason: '$t $l',
          );
        }
      }
    });

    test('çiftler: terim ve anlam bir kez geçer, kelimeler karta sığar', () {
      final texts = [
        for (final (a, b) in memoryPairs) ...[a, b],
      ];
      expect(texts.toSet(), hasLength(texts.length));
      for (final word in texts.expand((t) => t.split(' '))) {
        expect(word.length, lessThanOrEqualTo(11), reason: word);
      }
    });

    test('diziler: en az 10, adımlar farklı', () {
      expect(orderSets.length, greaterThanOrEqualTo(10));
      expect(orderSets.map((s) => s.title).toSet(), hasLength(19));
      for (final s in orderSets) {
        expect(s.steps.toSet(), hasLength(s.steps.length), reason: s.title);
        expect(s.steps.length, greaterThanOrEqualTo(4));
      }
    });

    test('kelimeler: en az 80, yalnız Türkçe harf, tekrarsız', () {
      expect(gameWords.length, greaterThanOrEqualTo(80));
      expect(gameWords.map((w) => w.$1).toSet(), hasLength(gameWords.length));
      for (final (word, clue) in gameWords) {
        expect(
          word,
          matches(RegExp(r'^[abcçdefgğhıijklmnoöprsştuüvyz]{4,9}$')),
        );
        // İpucu cevabı söylemez.
        expect(upperTr(clue), isNot(contains(upperTr(word))), reason: word);
      }
    });

    test('harfler: 28 ayrı harf ve ad', () {
      expect(arabicLetters.map((l) => l.char).toSet(), hasLength(28));
      expect(arabicLetters.map((l) => l.name).toSet(), hasLength(28));
      // Kendinden sonrakine bitişmeyen altı harf.
      expect(
        arabicLetters.where((l) => !l.joins).map((l) => l.char).join(),
        'ادذرزو',
      );
    });
  });

  test('rekor: çoğu ya da azı iyi olan', () {
    expect(isRecord(null, 0), isFalse);
    expect(isRecord(null, 1), isTrue);
    expect(isRecord(5, 5), isFalse);
    expect(isRecord(5, 6), isTrue);
    expect(isRecord(null, 9, lower: true), isTrue);
    expect(isRecord(9, 8, lower: true), isTrue);
    expect(isRecord(9, 9, lower: true), isFalse);
  });

  test('yarışma: kolaydan zora 10 farklı soru, tek doğru şık', () {
    for (var seed = 0; seed < 50; seed++) {
      final rounds = pickQuiz(Random(seed));
      expect(rounds.map((r) => r.question).toSet(), hasLength(10));
      final levels = [for (final r in rounds) r.question.level.index];
      expect(levels, [0, 0, 0, 0, 1, 1, 1, 1, 2, 2]);
      for (final r in rounds) {
        expect(r.options.where((o) => o == r.question.answer), hasLength(1));
        expect(r.options.toSet(), hasLength(4));
      }
    }
  });

  test('eşini bul: eş kalır, eş olmayan sıradaki dokunuşta kapanır', () {
    final board = MemoryBoard(const [('A', 'a'), ('B', 'b')], Random(1));
    int at(String text) => board.cards.indexWhere((c) => c.$2 == text);

    board.flip(at('A'));
    expect(board.flip(at('A')), isFalse); // aynı kart eş sayılmaz
    expect(board.moves, 0);
    expect(board.flip(at('b')), isFalse);
    expect(board.miss, isTrue);
    expect(board.moves, 1);

    board.flip(at('B')); // öncekiler kapanır, bu açılır
    expect(board.isFaceUp(at('A')), isFalse);
    expect(board.flip(at('b')), isTrue);
    expect(board.flip(at('b')), isFalse); // bulunan karta dokunmak boş
    expect(board.moves, 2);
    expect(board.done, isFalse);

    board.flip(at('a'));
    expect(board.flip(at('A')), isTrue);
    expect(board.done, isTrue);
    expect(board.moves, 3);
  });

  test('sıraya diz: yalnız sıradaki adım yerleşir', () {
    for (final set in orderSets) {
      final round = OrderRound(set, Random(3));
      expect(round.left, isNot(set.steps));
      expect(round.tap(set.steps.last), isFalse);
      expect(round.placed, isEmpty);
      for (final s in set.steps) {
        expect(round.tap(s), isTrue);
      }
      expect(round.placed, set.steps);
      expect(round.next, isNull);
      expect(round.mistakes, 1);
    }
  });

  test('kelime: karışık başlar, ipucuyla her durumdan çözülür', () {
    for (final (word, clue) in gameWords) {
      final p = WordPuzzle(word, clue, Random(5));
      expect(p.tiles.join(), isNot(p.word));
      // Harfler ters sırada seçilse de ipucu yanlışı geri alıp ilerler.
      for (var i = p.tiles.length - 1; i >= 0; i--) {
        p.pick(i);
      }
      for (var i = 0; i < p.word.length && !p.solved; i++) {
        p.hint();
      }
      expect(p.typed, p.word);
      expect(p.picked.toSet(), hasLength(p.word.length));
    }
    expect(WordPuzzle('incil', '', Random(1)).word, 'İNCİL');
    expect(WordPuzzle('kıble', '', Random(1)).word, 'KIBLE');
  });

  test('elif-ba: her harf bir kez, dört farklı şık, geçerli biçim', () {
    for (final mode in LetterMode.values) {
      for (var seed = 0; seed < 20; seed++) {
        final rounds = pickLetters(mode, Random(seed));
        expect(rounds.map((r) => r.letter).toSet(), hasLength(28));
        for (final r in rounds) {
          expect(r.options.toSet(), hasLength(4));
          expect(r.options, contains(r.letter));
          expect(r.place == null, mode != LetterMode.bicim);
          if (r.place != null && !r.letter.joins) {
            expect(r.place, LetterPlace.son);
          }
        }
      }
    }
  });

  testWidgets('yarışma: süre dolar, arkada durur, sayfa kapanınca biter', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...pushOverrides(),
          await prefsOverride(),
          sessionProvider.overrideWith((ref) => Stream.value(testSession)),
        ],
        child: MaterialApp(home: QuizGamePage(random: Random(1))),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Başla'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('15 sn'), findsOneWidget);

    const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pump(const Duration(minutes: 5));
    const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pump();
    expect(find.text('15 sn'), findsOneWidget);

    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();
    expect(find.text('Süre doldu'), findsOneWidget);

    await tester.tap(find.text('Sıradaki soru'));
    await tester.pump();
    expect(find.text('20 sn'), findsOneWidget);
    // Açık sayaç kalırsa test burada hata verir.
    await tester.pumpWidget(const SizedBox());
  });
}
