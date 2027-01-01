import 'dart:math';

import 'package:e_medrese/core/constants/game_hicret.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/local_store.dart';
import 'package:e_medrese/domain/entities/game_play.dart';
import 'package:e_medrese/presentation/features/games/daily_word_page.dart';
import 'package:e_medrese/presentation/features/games/hicret_game_page.dart';
import 'package:e_medrese/presentation/features/games/lantern_game_page.dart';
import 'package:e_medrese/presentation/features/games/speed_game_page.dart';
import 'package:e_medrese/presentation/features/games/word_hunt_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  group('günün kelimesi', () {
    test('liste bitmeden tekrar etmez', () {
      final n = dailyWords.length;
      expect(n, greaterThanOrEqualTo(30));
      expect({
        for (var d = 20000; d < 20000 + n; d++) dailyWord(d).$1,
      }, hasLength(n));
    });

    test('gün sayısı gece yarısı değişir, saat farkından etkilenmez', () {
      final d = dayNumber(DateTime(2027, 3, 28));
      expect(dayNumber(DateTime(2027, 3, 28, 23, 59)), d);
      expect(dayNumber(DateTime(2027, 3, 29)), d + 1);
    });

    test('harfler: çift harf fazladan işaretlenmez', () {
      const a = LetterMark.absent;
      const p = LetterMark.present;
      const r = LetterMark.right;
      expect(markGuess('NAMAZ', 'NAMAZ'), [r, r, r, r, r]);
      expect(markGuess('SSSEE', 'SECDE'), [r, a, a, p, r]);
      expect(markGuess('AAAKK', 'KIBLA'), [p, a, a, p, a]);
    });

    test('seri: yalnız dün bilindiyse uzar', () {
      expect(nextDailyRun(lastDay: null, run: 0, day: 9), 1);
      expect(nextDailyRun(lastDay: 8, run: 3, day: 9), 4);
      expect(nextDailyRun(lastDay: 7, run: 3, day: 9), 1);
    });
  });

  test('kelime avı: her tabloda 6 kelime çizilerek bulunur', () {
    for (var seed = 0; seed < 200; seed++) {
      final h = WordHunt(Random(seed));
      expect(h.words.map((w) => w.$1).toSet(), hasLength(6));
      expect(h.cells, hasLength(64));
      for (final (word, _) in h.words) {
        final hit = [
          for (var a = 0; a < 64; a++)
            for (var b = 0; b < 64; b++)
              if (h.line(a, b).map((i) => h.cells[i]).join() == word)
                h.line(a, b),
        ];
        expect(hit, isNotEmpty, reason: '$seed $word');
        // Tersten çizmek de sayılır, ikinci kez sayılmaz.
        expect(h.select(hit.first.reversed.toList())?.$1, word);
        expect(h.select(hit.first), isNull);
      }
      expect(h.done, isTrue);
    }
  });

  test('kelime avı: eğri çizgi en yakın yöne oturur, taşmaz', () {
    final h = WordHunt(Random(1));
    expect(h.line(0, 4), [0, 1, 2, 3, 4]);
    expect(h.line(0, 8 + 4), [0, 1, 2, 3, 4]);
    expect(h.line(0, 4 * 8 + 3), [0, 9, 18, 27, 36]);
    expect(h.line(9, 9), [9]);
    expect(h.line(7 * 8, 6 * 8 + 1), [56, 49]);
    // Sağ kenarda çapraz uzayan çizgi tabloda kalır.
    expect(h.line(6, 5 * 8 + 7).every((i) => i >= 0 && i < 64), isTrue);
  });

  test('hızlı tur: kart doğruysa anlam kendisinin, Esmaül Hüsna yok', () {
    expect(speedPairs.map((p) => p.$1), isNot(contains('Hâlık')));
    expect(speedPairs.length, greaterThanOrEqualTo(30));
    var yes = 0;
    for (var seed = 0; seed < 50; seed++) {
      final deck = speedDeck(Random(seed));
      expect(deck.map((c) => c.pair).toSet(), hasLength(speedPairs.length));
      yes += deck.where((c) => c.isTrue).length;
    }
    for (var seed = 0; seed < 500; seed++) {
      for (final c in speedDeck(Random(seed))) {
        for (final (term, other) in speedAmbiguous) {
          final meaning = speedPairs.firstWhere((p) => p.$1 == other).$2;
          expect(c.pair.$1 == term && c.shown == meaning, isFalse);
        }
      }
    }
    final share = yes / (50 * speedPairs.length);
    expect(share, closeTo(0.5, 0.06));
  });

  test('hicret: her durak için 5 ayrı soru, istenen zorlukta', () {
    for (var s = 0; s < hicretStops.length; s++) {
      final rounds = pickHicret(s, Random(s));
      expect(rounds.map((r) => r.question).toSet(), hasLength(hicretQuestions));
      for (final r in rounds) {
        expect(hicretStops[s].levels, contains(r.question.level));
      }
    }
  });

  group('kandil uçur', () {
    SkyLantern first(LanternSky s, {required bool target}) {
      for (var i = 0; i < 5000; i++) {
        for (final l in s.sky) {
          if ((l.letter == s.target) == target) return l;
        }
        s.tick(0.02);
      }
      throw StateError('kandil gelmedi');
    }

    test('doğru yakalanır, beşte bir harf değişir ve hızlanır', () {
      final s = LanternSky(Random(2));
      final letter = s.target;
      final speed = s.speed;
      while (s.score < LanternSky.perTarget) {
        // Yanlış harfli kandil kaçınca can gitmez.
        expect(s.tap(first(s, target: true)), isTrue);
      }
      expect(s.lives, 3);
      expect(s.target, isNot(letter));
      expect(s.speed, greaterThan(speed));
      expect(s.sky, isEmpty);
      expect(s.announce, greaterThan(0));
    });

    test('yanlış dokunuş ve kaçan kandil can götürür, oyun biter', () {
      final s = LanternSky(Random(2));
      final wrong = first(s, target: false);
      expect(s.tap(wrong), isFalse);
      expect(s.lives, 2);
      expect(s.tap(wrong), isFalse); // aynı kandil ikinci kez sayılmaz
      expect(s.lives, 2);
      for (var i = 0; i < 20000 && !s.over; i++) {
        s.tick(0.02);
      }
      expect(s.over, isTrue);
      expect(s.score, 0);
    });
  });

  Future<void> open(
    WidgetTester tester,
    Widget page, [
    Map<String, Object> prefs = const {},
  ]) async {
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          ...pushOverrides(),
          await prefsOverride(prefs),
          sessionProvider.overrideWith((ref) => Stream.value(testSession)),
        ],
        // Uygulamadaki gibi oyun, oturum yüklendikten sonra açılır.
        child: MaterialApp(
          home: Consumer(
            builder: (_, ref, _) =>
                ref.watch(sessionProvider).hasValue ? page : const SizedBox(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('hicret: kaldığı duraktan açılır, sonda baştan başlar', (
    tester,
  ) async {
    await open(tester, const HicretGamePage(), {'local.u1.oyun.hicret': '2'});
    expect(find.text('Sıradaki durak: Cuhfe'), findsOneWidget);
    await open(tester, const HicretGamePage(), {'local.u1.oyun.hicret': '6'});
    await tester.tap(find.text('Yolu baştan yürü'));
    await tester.pump();
    // Başlayıp vazgeçen, bitirdiği yolu kaybetmez.
    final store = ProviderScope.containerOf(
      tester.element(find.byType(HicretGamePage)),
    ).read(localStoreProvider);
    expect(store.read('oyun.hicret'), 6);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('günün kelimesi: yarım kalan tahminler aynı gün durur', (
    tester,
  ) async {
    final today = DateTime(2027, 1, 5);
    final day = dayNumber(today);
    final saved = {'local.u1.oyun.gunun': '{"gun":$day,"tahmin":["JJJJJ"]}'};
    await open(tester, DailyWordPage(today: today), saved);
    expect(find.text('5 hakkın kaldı'), findsOneWidget);
    await open(
      tester,
      DailyWordPage(today: today.add(const Duration(days: 1))),
      saved,
    );
    expect(find.textContaining('hakkın kaldı'), findsNothing);
    // Seri sürerken kaybedince seri yazısı kalmaz.
    await open(tester, DailyWordPage(today: today), {
      'local.u1.oyun.gunun': '{"gun":$day,"tahmin":["J","J","J","J","J","J"]}'
          .replaceAll('"J"', '"JJJJJ"'),
      'local.u1.oyun.gunun.seri': '{"gun":${day - 1},"seri":3}',
    });
    expect(find.text('Bugünkü kelime buydu'), findsOneWidget);
    expect(find.textContaining('serin var'), findsNothing);
  });

  testWidgets('kelime avı: iki dokunuşla da sürükleyerek de bulunur', (
    tester,
  ) async {
    await open(tester, WordHuntPage(random: Random(3)));
    await tester.tap(find.text('Başla'));
    await tester.pump();
    final h = WordHunt(Random(3));
    final cells = find.byType(AnimatedContainer);
    for (final (i, (word, _)) in h.words.take(2).indexed) {
      late int from;
      late int to;
      for (var a = 0; a < 64; a++) {
        for (var b = 0; b < 64; b++) {
          final l = h.line(a, b);
          if (l.last == b && l.map((c) => h.cells[c]).join() == word) {
            (from, to) = (a, b);
          }
        }
      }
      if (i == 0) {
        await tester.tap(cells.at(from));
        await tester.pump();
        await tester.tap(cells.at(to));
      } else {
        final start = tester.getCenter(cells.at(from));
        await tester.dragFrom(start, tester.getCenter(cells.at(to)) - start);
      }
      await tester.pump();
      expect(find.textContaining('$word: '), findsOneWidget);
    }
    expect(find.byIcon(Icons.check), findsNWidgets(2));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('hızlı tur ve kandil: süre ve can bitince sonuç gelir', (
    tester,
  ) async {
    await open(tester, SpeedGamePage(random: Random(1)));
    await tester.tap(find.text('Başla'));
    await tester.pump();
    for (var i = 0; i < 61; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('0 doğru'), findsOneWidget);
    expect(find.text('Tekrar oyna'), findsOneWidget);

    await open(tester, LanternGamePage(random: Random(1)));
    await tester.tap(find.text('Başla'));
    await tester.pump();
    for (var i = 0; i < 3000; i++) {
      if (find.text('Tekrar oyna').evaluate().isNotEmpty) break;
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('0 kandil'), findsOneWidget);
    // Açık sayaç ya da ticker kalırsa test burada hata verir.
    await tester.pumpWidget(const SizedBox());
  });
}
