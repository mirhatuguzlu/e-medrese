// Yeni oyunların ekran görüntüleri: flutter test test/shots_oyun2.dart
import 'dart:io';
import 'dart:math';

import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/domain/entities/game_play.dart';
import 'package:e_medrese/presentation/features/games/daily_word_page.dart';
import 'package:e_medrese/presentation/features/games/games_page.dart';
import 'package:e_medrese/presentation/features/games/hicret_game_page.dart';
import 'package:e_medrese/presentation/features/games/lantern_game_page.dart';
import 'package:e_medrese/presentation/features/games/speed_game_page.dart';
import 'package:e_medrese/presentation/features/games/word_hunt_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'shots.dart';

void main() {
  testWidgets('yeni oyunlar', (tester) async {
    await tester.runAsync(() async {
      final file = File('C:/Windows/Fonts/arial.ttf');
      if (file.existsSync()) {
        final bytes = ByteData.sublistView(file.readAsBytesSync());
        await (FontLoader('Arabic')..addFont(Future.value(bytes))).load();
      }
    });
    final today = DateTime(2027, 1, 5);
    Future<void> press(String t) async {
      await tester.tap(find.text(t).last);
      await tester.pump(const Duration(milliseconds: 100));
    }

    for (final (suffix, dark, size, scale) in const [
      ('', false, Size(392, 850), 1.0),
      ('_koyu', true, Size(392, 850), 1.0),
      ('_kucuk', false, Size(360, 640), 1.3),
    ]) {
      Future<void> go(
        String name,
        Widget page, [
        Future<void> Function()? before,
      ]) async => shot(
        tester,
        'yeni_$name$suffix',
        Consumer(
          builder: (context, ref, _) => ref.watch(sessionProvider).hasValue
              ? DefaultTextStyle.merge(
                  style: const TextStyle(fontFamilyFallback: ['Arabic']),
                  child: page,
                )
              : const SizedBox(),
        ),
        overrides: [
          ...pushOverrides(),
          await prefsOverride({
            'local.u1.oyun.hicret': '2',
            'local.u1.oyun.gunun':
                '{"gun":${dayNumber(today)},"tahmin":["NAMAZ","SECDE","KIBLE"]}',
          }),
          sessionProvider.overrideWith((ref) => Stream.value(testSession)),
        ],
        dark: dark,
        size: size,
        textScale: scale,
        before: before,
        settle: name != 'kandil',
      );
      await go('liste', const GamesPage());
      await go('gunun', DailyWordPage(today: today));
      await go('av', WordHuntPage(random: Random(3)), () async {
        await press('Başla');
        final h = WordHunt(Random(3));
        outer:
        for (var a = 0; a < 64; a++) {
          for (var b = 0; b < 64; b++) {
            if (h.select(h.line(a, b)) == null) continue;
            final cells = find.byType(AnimatedContainer);
            await tester.tap(cells.at(a));
            await tester.pump();
            await tester.tap(cells.at(b));
            await tester.pump();
            if (h.found.length == 2) break outer;
          }
        }
      });
      await go('hizli', SpeedGamePage(random: Random(3)), () async {
        await press('Başla');
        await press('Doğru');
        await press('Doğru');
        await press('Doğru');
      });
      await go('hicret', const HicretGamePage());
      await go('kandil_ilk', LanternGamePage(random: Random(3)));
      await go('kandil', LanternGamePage(random: Random(3)), () async {
        await press('Başla');
        for (var i = 0; i < 85; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      });
    }
  });
}
