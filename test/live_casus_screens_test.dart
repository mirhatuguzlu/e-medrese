import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/live_repository.dart';
import 'package:e_medrese/domain/entities/live_game.dart';
import 'package:e_medrese/presentation/features/games/game_frame.dart';
import 'package:e_medrese/presentation/features/live/live_casus.dart';
import 'package:e_medrese/presentation/features/live/live_controller.dart';
import 'package:e_medrese/presentation/features/live/live_game_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

const _long = 'Abdurrahman Muhammed Selahaddin Yıldırımoğlu';

const Map<String, Object?> _round = {
  'rounds': 3,
  'topic': 'Yemek',
  'word': 'Pilav',
  'i_am_spy': false,
  'speakers': [
    {'id': 'u1', 'name': 'Ben'},
    {'id': 'u2', 'name': 'Ali'},
    {'id': 'u3', 'name': 'Ayşe'},
  ],
  'class_wins': 2,
  'spy_wins': 1,
};

final Map<String, Object?> _spy = {..._round, 'word': null, 'i_am_spy': true};

final Map<String, Object?> _manages = {
  ..._round,
  'is_host': true,
  'plays': false,
  'spy_name': 'Ali',
  'votes': [
    {'voter': 'Ayşe', 'target': 'Ali'},
  ],
};

void main() {
  late FakeLiveRepository repo;

  LiveView view(LivePhase phase, Map<String, Object?> data) =>
      liveView(LiveKind.casus, phase, data);

  Future<void> pump(
    WidgetTester tester,
    LiveView v, {
    Size size = const Size(400, 1000),
    double scale = 1,
    bool still = false,
    bool reader = false,
  }) async {
    repo = FakeLiveRepository(v);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          liveRepositoryProvider.overrideWithValue(repo),
          liveClockProvider.overrideWithValue(
            () => DateTime.utc(2027, 1, 2, 10),
          ),
        ],
        child: MaterialApp(
          theme: appTheme(Brightness.light),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: still,
              accessibleNavigation: reader,
            ),
            child: child!,
          ),
          home: const LiveGamePage(gameId: 'g1'),
        ),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> shut(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  testWidgets('kart basılı tutunca açılır, bırakınca kapanır', (tester) async {
    await pump(tester, view(LivePhase.secret, _round));
    expect(find.text('Tur 1/3'), findsOneWidget);
    expect(find.text('Pilav'), findsNothing);
    final hand = await tester.startGesture(
      tester.getCenter(find.byType(SecretCard)),
    );
    await wait(tester);
    expect(find.text('Pilav'), findsOneWidget);
    await hand.up();
    await wait(tester);
    expect(find.text('Pilav'), findsNothing);
    expect(
      find.text("Yalan yok. Sorulursa 'ipucum bu kadar' de."),
      findsOneWidget,
    );
    await shut(tester);
  });

  testWidgets('casus konuyu ve casus olduğunu görür', (tester) async {
    await pump(tester, view(LivePhase.secret, _spy));
    final hand = await tester.startGesture(
      tester.getCenter(find.byType(SecretCard)),
    );
    await wait(tester);
    expect(find.text('Casus sensin'), findsOneWidget);
    expect(find.text('Konu: Yemek'), findsOneWidget);
    await hand.up();
    await shut(tester);
  });

  testWidgets('ekran okuyucuyla kart dokununca açılır, kapanır', (
    tester,
  ) async {
    await pump(tester, view(LivePhase.secret, _round), reader: true);
    await tester.tap(find.byType(SecretCard));
    await wait(tester);
    expect(find.text('Pilav'), findsOneWidget);
    await tester.tap(find.byType(SecretCard));
    await wait(tester);
    expect(find.text('Pilav'), findsNothing);
    await shut(tester);
  });

  testWidgets('sırası gelen "Söyledim" der', (tester) async {
    await pump(tester, view(LivePhase.clue, {..._round, 'speaker': 1}));
    expect(find.text('Sıra sende'), findsOneWidget);
    expect(find.byType(SecretCard), findsOneWidget);
    await tester.tap(find.text('Söyledim'));
    await wait(tester);
    expect(repo.calls, ['advance 1 clue 1']);
    await shut(tester);
  });

  testWidgets('başkasının sırasında düğme yok', (tester) async {
    await pump(tester, view(LivePhase.clue, {..._round, 'speaker': 2}));
    expect(find.text('Söz Ali’de'), findsNothing);
    expect(find.text('Konuşan: Ali'), findsOneWidget);
    expect(find.text('Söyledim'), findsNothing);
    await shut(tester);
  });

  testWidgets('oylamada kişi kendini görmez, bir kez oy verir', (tester) async {
    await pump(tester, view(LivePhase.vote, _round));
    expect(find.widgetWithText(ChoiceTile, 'Ben'), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceTile, 'Ali'));
    await tester.pump();
    await tester.tap(
      find.widgetWithText(ChoiceTile, 'Ayşe'),
      warnIfMissed: false,
    );
    await wait(tester);
    expect(repo.calls, ['answer 1 u2']);
    expect(find.text('Gönderiliyor…'), findsOneWidget);
    await pump(tester, view(LivePhase.vote, {..._round, 'my_choice': 'u2'}));
    expect(find.text('Oyun alındı'), findsOneWidget);
    await shut(tester);
  });

  testWidgets('son şansta yalnız casus kelimeleri görür', (tester) async {
    await pump(
      tester,
      view(LivePhase.guess, {
        ..._spy,
        'guess_options': ['Pilav', 'Mantı', 'Börek', 'Dolma', 'Köfte', 'Cacık'],
      }),
    );
    expect(find.byType(ChoiceTile), findsNWidgets(6));
    await tester.tap(find.text('Mantı'));
    await tester.pump();
    expect(repo.calls, ['answer 1 Mantı']);
    await pump(tester, view(LivePhase.guess, _round));
    expect(find.byType(ChoiceTile), findsNothing);
    expect(find.textContaining('son şansını'), findsOneWidget);
    await shut(tester);
  });

  testWidgets('sonuç: casus, kelime ve tur kimin', (tester) async {
    for (final (outcome, text) in [
      ('sinif', 'Tur sınıfın!'),
      ('casus', 'Tur casusun!'),
      ('iptal', 'Tur iptal, kimseye yazılmadı.'),
    ]) {
      await pump(
        tester,
        view(LivePhase.result, {
          ..._round,
          'spy_name': 'Ali',
          'outcome': outcome,
        }),
      );
      expect(find.text('Ali'), findsOneWidget);
      expect(find.text('Kelime: Pilav'), findsOneWidget);
      expect(find.text(text), findsOneWidget);
    }
    await shut(tester);
  });

  testWidgets('kürsüde kişi sıralaması yok', (tester) async {
    await pump(tester, view(LivePhase.podium, {..._round, 'spy_name': 'Ali'}));
    expect(find.text('Sınıf 2, casuslar 1'), findsOneWidget);
    expect(find.textContaining('1.'), findsNothing);
    await shut(tester);
  });

  testWidgets('yöneten hoca casusu ve oyları görür, oylamaya geçer', (
    tester,
  ) async {
    await pump(tester, view(LivePhase.discuss, _manages));
    expect(find.text('Casus: Ali'), findsOneWidget);
    expect(find.text('Kelime: Pilav'), findsOneWidget);
    expect(find.byType(SecretCard), findsNothing);
    await tester.tap(find.text('Oylamaya geç'));
    await wait(tester);
    expect(repo.calls, ['advance 1 discuss 0']);
    await pump(tester, view(LivePhase.vote, _manages));
    expect(find.text('Ayşe: Ali'), findsOneWidget);
    expect(find.byType(ChoiceTile), findsNothing);
    await shut(tester);
  });

  testWidgets('hoca tur sürerken birini çıkarır', (tester) async {
    await pump(
      tester,
      view(LivePhase.discuss, {
        ..._manages,
        'players': [
          {'id': 'u2', 'name': 'Ali'},
          {'id': 'u3', 'name': 'Ayşe'},
        ],
      }),
    );
    await tester.tap(find.byTooltip('Ayşe: oyundan çıkar'));
    await wait(tester);
    // Onay beklerken adım değişir; onay yine işe yarar.
    repo
      ..current = view(LivePhase.vote, _manages)
      ..events.add(null);
    await wait(tester);
    await tester.tap(find.text('Çıkar'));
    await wait(tester);
    expect(repo.calls, ['kick u3']);
    await shut(tester);
  });

  testWidgets('tur ortasında giren bekler', (tester) async {
    for (final phase in [LivePhase.secret, LivePhase.clue, LivePhase.vote]) {
      await pump(
        tester,
        view(phase, {
          'waiting': true,
          'speaker': phase == LivePhase.clue ? 2 : 0,
          'speakers': _round['speakers'],
        }),
      );
      expect(find.textContaining('Sonraki turda'), findsOneWidget);
      expect(find.byType(SecretCard), findsNothing);
      expect(find.byType(ChoiceTile), findsNothing);
    }
    await shut(tester);
  });

  const people = [
    {'id': 'u1', 'name': _long},
    {'id': 'u2', 'name': _long},
    {'id': 'u3', 'name': 'Ayşe'},
  ];
  for (final host in [false, true]) {
    for (final phase in [
      LivePhase.secret,
      LivePhase.clue,
      LivePhase.discuss,
      LivePhase.vote,
      LivePhase.guess,
      LivePhase.result,
      LivePhase.podium,
    ]) {
      testWidgets('320 genişlik, 2 kat yazı taşmaz: ${phase.name} hoca=$host', (
        tester,
      ) async {
        final v = view(phase, {
          ...(host ? _manages : _spy),
          'speakers': people,
          'spy_name': _long,
          'word': 'Mercimek çorbası',
          'speaker': phase == LivePhase.clue ? 1 : 0,
          'outcome': 'casus',
          if (!host && phase == LivePhase.guess)
            'guess_options': ['Mercimek çorbası', 'b', 'c', 'd', 'e', 'f'],
          if (host) 'players': people,
          if (host)
            'votes': [
              {'voter': _long, 'target': _long},
            ],
        });
        await pump(tester, v, size: const Size(320, 640), scale: 2);
        expect(tester.takeException(), isNull);
        await pump(tester, v, still: true);
        expect(tester.takeException(), isNull);
        await shut(tester);
      });
    }
  }
}
