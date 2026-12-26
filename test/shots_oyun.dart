// Oyunların ekran görüntüleri: flutter test test/shots_oyun.dart
import 'dart:io';
import 'dart:math';

import 'package:e_medrese/core/constants/game_orders.dart';
import 'package:e_medrese/core/constants/game_quiz.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/presentation/features/games/elifba_game_page.dart';
import 'package:e_medrese/presentation/features/games/game_frame.dart';
import 'package:e_medrese/presentation/features/games/memory_game_page.dart';
import 'package:e_medrese/presentation/features/games/order_game_page.dart';
import 'package:e_medrese/presentation/features/games/quiz_game_page.dart';
import 'package:e_medrese/presentation/features/games/word_game_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'shots.dart';

/// Arapça harfler kutu çıkmasın diye yedek yazı tipi.
class _WithArabic extends StatelessWidget {
  const _WithArabic(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamilyFallback: ['Arabic']),
      ),
      child: child,
    );
  }
}

void main() {
  testWidgets('oyunlar', (tester) async {
    await tester.runAsync(() async {
      final file = File('C:/Windows/Fonts/arial.ttf');
      if (file.existsSync()) {
        final bytes = ByteData.sublistView(file.readAsBytesSync());
        await (FontLoader('Arabic')..addFont(Future.value(bytes))).load();
      }
    });

    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pump(const Duration(milliseconds: 100));
    }

    Future<void> press(String text) => tap(find.text(text).last);

    /// Ekrandaki soruyu doğru ya da yanlış cevaplar.
    Future<void> answer({required bool right}) async {
      final q = quizQuestions.firstWhere(
        (q) => find.text(q.text).evaluate().isNotEmpty,
      );
      await press(right ? q.answer : q.wrong.first);
    }

    Future<void> orderAll() async {
      final set = orderSets.firstWhere(
        (s) => find.text(s.title).evaluate().isNotEmpty,
      );
      for (final s in set.steps) {
        await press(s);
      }
    }

    for (final (suffix, dark, size, scale) in const [
      ('', false, Size(392, 850), 1.0),
      ('_koyu', true, Size(392, 850), 1.0),
      ('_kucuk', false, Size(360, 740), 1.3),
    ]) {
      Future<void> go(
        String name,
        Widget page, [
        Future<void> Function()? before,
      ]) async => shot(
        tester,
        'oyun_$name$suffix',
        page,
        overrides: [
          ...pushOverrides(),
          await prefsOverride({
            'local.u1.oyun.bilgi': '7',
            'local.u1.oyun.esler.6': '11',
          }),
          sessionProvider.overrideWith((ref) => Stream.value(testSession)),
        ],
        dark: dark,
        size: size,
        textScale: scale,
        before: before,
      );

      await go('bilgi_basla', QuizGamePage(random: Random(4)));
      await go('bilgi_dogru', QuizGamePage(random: Random(4)), () async {
        await press('Başla');
        await answer(right: true);
      });
      await go('bilgi_yanlis', QuizGamePage(random: Random(4)), () async {
        await press('Başla');
        for (var i = 0; i < 8; i++) {
          await answer(right: i.isEven);
          await press('Sıradaki soru');
        }
        await answer(right: false);
      });
      await go('bilgi_son', QuizGamePage(random: Random(4)), () async {
        await press('Başla');
        for (var i = 0; i < 9; i++) {
          await answer(right: i < 6);
          await press('Sıradaki soru');
        }
        await answer(right: true);
        await press('Sonucu gör');
      });

      await go('esler_basla', MemoryGamePage(random: Random(2)));
      for (final (name, start) in const [
        ('esler6', 'Başla'),
        ('esler8', '8 çiftle başla'),
      ]) {
        await go(name, MemoryGamePage(random: Random(2)), () async {
          await press(start);
          // Kartları sırayla ikişer açar; bazıları eşleşir.
          final cards = find.byType(InkWell);
          final n = cards.evaluate().length;
          for (var a = 0; a < 3; a++) {
            for (var b = a + 1; b < n; b++) {
              await tester.tap(cards.at(a), warnIfMissed: false);
              await tester.pump();
              await tester.tap(cards.at(b), warnIfMissed: false);
              await tester.pump();
            }
          }
        });
      }

      await go('sira_oyun', OrderGamePage(random: Random(3)), () async {
        await press('Başla');
        final set = orderSets.firstWhere(
          (s) => find.text(s.title).evaluate().isNotEmpty,
        );
        await press(set.steps[0]);
        await press(set.steps[1]);
        await press(set.steps.last);
      });
      await go('sira_bitti', OrderGamePage(random: Random(3)), () async {
        await press('Başla');
        await orderAll();
      });

      await go('kelime_oyun', WordGamePage(random: Random(6)), () async {
        await press('Başla');
        await press('Harf aç');
        await press('Harf aç');
      });
      await go('kelime_bitti', WordGamePage(random: Random(6)), () async {
        await press('Başla');
        while (find.text('Harf aç').evaluate().isNotEmpty) {
          await press('Harf aç');
        }
      });

      await go('elifba_basla', _WithArabic(ElifbaGamePage(random: Random(5))));
      for (final (name, mode) in const [
        ('elifba_ad', 'Harfin adını bul'),
        ('elifba_harf', 'Adından harfi bul'),
        ('elifba_bicim', 'Kelime içinde tanı'),
      ]) {
        await go(
          name,
          _WithArabic(ElifbaGamePage(random: Random(5))),
          () async {
            await press(mode);
            await press('Başla');
            if (name == 'elifba_bicim') return;
            await tap(find.byType(ChoiceTile).first);
          },
        );
      }
    }
  });
}
