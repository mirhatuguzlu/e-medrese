import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/live_repository.dart';
import 'package:e_medrese/domain/entities/live_game.dart';
import 'package:e_medrese/presentation/features/games/game_frame.dart';
import 'package:e_medrese/presentation/features/live/live_controller.dart';
import 'package:e_medrese/presentation/features/live/live_game_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

const _long = 'Abdurrahman Muhammed Selahaddin Yıldırımoğlu';

const Map<String, Object?> _quiz = {
  'question': 'Kur’an’da kaç sure vardır?',
  'options': ['110', '114', '120', '99'],
  'my_choice': null,
  'my': {'score': 750, 'correct': 1, 'lights': 2, 'out': false},
};

const Map<String, Object?> _reveal = {
  ..._quiz,
  'answer': '114',
  'why': 'Kur’an 114 sureden oluşur.',
  'right_percent': 40,
  'support_given': false,
};

const Map<String, Object?> _top = {
  'top': [
    {'name': 'Ali', 'score': 1500, 'winner': false},
    {'name': 'Ayşe', 'score': 1200, 'winner': false},
    {'name': _long, 'score': 900, 'winner': false},
  ],
};

const Map<String, Object?> _manages = {
  'is_host': true,
  'plays': false,
  'my': null,
};

Map<String, dynamic> _player(
  String id,
  String name, {
  bool answered = false,
  bool? correct,
  int? ms,
}) => {
  'id': id,
  'name': name,
  'answered': answered,
  'correct': correct,
  'ms': ms,
  'score': 750,
  'lights': 2,
};

void main() {
  late FakeLiveRepository repo;

  Future<void> pump(
    WidgetTester tester,
    LiveView view, {
    Size size = const Size(400, 900),
    double scale = 1,
    bool still = false,
  }) async {
    repo = FakeLiveRepository(view);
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
            ),
            child: child!,
          ),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const LiveGamePage(gameId: 'g1'),
                ),
              ),
              child: const Text('Aç'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Aç'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  /// Sunucudan yeni hâl gelmiş gibi.
  Future<void> change(WidgetTester tester, LiveView view) async {
    repo
      ..current = view
      ..events.add(null);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  Future<void> shut(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  Future<void> tapAndWait(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.tap(f);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('lobi: öğrenci kodu ve adları görür', (tester) async {
    await pump(
      tester,
      liveView(LiveKind.yarisma, LivePhase.lobby, {
        'names': ['Ali', 'Ayşe'],
        'player_count': 2,
      }),
    );
    expect(find.text('K7RMP'), findsOneWidget);
    expect(find.text('Ali'), findsOneWidget);
    expect(find.text('2 kişi hazır'), findsOneWidget);
    expect(find.text('Başlat'), findsNothing);
    expect(find.byTooltip('Ali: oyundan çıkar'), findsNothing);
    await shut(tester);
  });

  testWidgets('lobi: hoca yeterli kişiyle başlatır, kişi çıkarır', (
    tester,
  ) async {
    LiveView lobby(int n) => liveView(LiveKind.sonKandil, LivePhase.lobby, {
      ..._manages,
      'names': [for (var i = 0; i < n; i++) 'Kişi $i'],
      'players': [
        for (var i = 0; i < n; i++) {'id': 'p$i', 'name': 'Kişi $i'},
      ],
      'player_count': n,
    });
    await pump(tester, lobby(2));
    final start = find.widgetWithText(FilledButton, 'Başlat');
    expect(tester.widget<FilledButton>(start).onPressed, isNull);
    expect(find.text('Başlamak için en az 3 kişi gerekir.'), findsOneWidget);
    await change(tester, lobby(3));
    await tapAndWait(tester, find.byTooltip('Kişi 1: oyundan çıkar'));
    await tapAndWait(tester, find.text('Çıkar'));
    await tapAndWait(tester, start);
    expect(repo.calls, ['kick p1', 'start']);
    await shut(tester);
  });

  testWidgets('soru: bir kez cevaplanır, şıklar kilitlenir', (tester) async {
    await pump(tester, liveView(LiveKind.yarisma, LivePhase.question, _quiz));
    expect(find.text('Soru 1/10'), findsOneWidget);
    await tester.tap(find.text('114'));
    await tester.pump();
    await tester.tap(find.text('110'), warnIfMissed: false);
    await tester.pump();
    expect(repo.calls, ['answer 1 114']);
    expect(find.text('Gönderiliyor…'), findsOneWidget);
    expect(find.text('Cevabın alındı'), findsNothing);
    expect(
      tester
          .widgetList<ChoiceTile>(find.byType(ChoiceTile))
          .map((c) => c.onTap),
      everyElement(isNull),
    );
    await shut(tester);
  });

  testWidgets('sunucuya ulaşan cevap "alındı" olur', (tester) async {
    await pump(
      tester,
      liveView(LiveKind.yarisma, LivePhase.question, {
        ..._quiz,
        'my_choice': '114',
      }),
    );
    expect(find.text('Cevabın alındı'), findsOneWidget);
    await shut(tester);
  });

  testWidgets('cevap gitmezse söylenir ve yeniden seçilir', (tester) async {
    await pump(tester, liveView(LiveKind.yarisma, LivePhase.question, _quiz));
    repo.error = const ConnectionFailure();
    await tapAndWait(tester, find.text('114'));
    expect(find.text('İnternet bağlantısı yok.'), findsOneWidget);
    repo.error = null;
    await tapAndWait(tester, find.text('110'));
    expect(repo.calls, ['answer 1 114', 'answer 1 110']);
    await shut(tester);
  });

  testWidgets('açıklama: doğru, yanlış, neden ve ilk üç', (tester) async {
    await pump(
      tester,
      liveView(LiveKind.yarisma, LivePhase.reveal, {
        ..._reveal,
        ..._top,
        'my_choice': '110',
      }),
    );
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.byIcon(Icons.cancel), findsOneWidget);
    expect(find.text('Kur’an 114 sureden oluşur.'), findsOneWidget);
    expect(find.text('Doğru bilen: %40'), findsOneWidget);
    expect(find.textContaining('Ayşe'), findsOneWidget);
    await shut(tester);
  });

  testWidgets('elenen destek yazısını görür ve cevaplayabilir', (tester) async {
    await pump(
      tester,
      liveView(LiveKind.sonKandil, LivePhase.question, {
        ..._quiz,
        'my': {'score': 0, 'correct': 1, 'lights': 0, 'out': true},
        'standing': 11,
      }),
    );
    expect(
      find.text('Kandillerin söndü. Doğru cevapların kalanlara destek oluyor.'),
      findsOneWidget,
    );
    expect(find.text('11 kişi ayakta'), findsOneWidget);
    await tester.tap(find.text('114'));
    await tester.pump();
    expect(repo.calls, ['answer 1 114']);
    await shut(tester);
  });

  testWidgets('destek kandil yakınca söylenir', (tester) async {
    await pump(
      tester,
      liveView(LiveKind.sonKandil, LivePhase.reveal, {
        ..._reveal,
        'standing': 4,
        'support_given': true,
      }),
    );
    expect(find.textContaining('yeniden yandı'), findsOneWidget);
    await shut(tester);
  });

  testWidgets('yöneten hoca oyuncuları izler, bekletir, geçer', (tester) async {
    final players = [
      _player('p1', 'Ali', answered: true, correct: true, ms: 3100),
      _player('p2', 'Ayşe'),
    ];
    await pump(
      tester,
      liveView(LiveKind.yarisma, LivePhase.question, {
        ..._quiz,
        ..._manages,
        'players': players,
      }),
    );
    expect(find.text('3,1 sn'), findsOneWidget);
    expect(find.text('1/2 cevap'), findsOneWidget);
    expect(find.text('Beklet'), findsNothing);
    expect(
      tester
          .widgetList<ChoiceTile>(find.byType(ChoiceTile))
          .map((c) => c.onTap),
      everyElement(isNull),
    );
    await change(
      tester,
      liveView(LiveKind.yarisma, LivePhase.reveal, {
        ..._reveal,
        ..._manages,
        'players': players,
      }),
    );
    await tapAndWait(tester, find.byTooltip('Ayşe: oyundan çıkar'));
    await tapAndWait(tester, find.text('Çıkar'));
    expect(repo.calls, ['kick p2']);
    repo.calls.clear();
    await tapAndWait(tester, find.text('Beklet'));
    await tapAndWait(tester, find.text('Devam'));
    expect(repo.calls, ['hold', 'advance 1 reveal 0']);
    await tapAndWait(tester, find.text('Bitir'));
    expect(repo.calls, hasLength(2), reason: 'önce onay');
    await tapAndWait(tester, find.text('Oyunu bitir'));
    expect(repo.calls.last, 'finish');
    await shut(tester);
  });

  testWidgets('oynayan hoca soru sırasında listeyi görmez', (tester) async {
    await pump(
      tester,
      liveView(LiveKind.yarisma, LivePhase.question, {
        ..._quiz,
        'is_host': true,
      }),
    );
    expect(find.textContaining('cevap'), findsNothing);
    await tester.tap(find.text('114'));
    await tester.pump();
    expect(repo.calls, ['answer 1 114']);
    await shut(tester);
  });

  testWidgets('kürsü: kapanınca da kalır', (tester) async {
    await pump(
      tester,
      liveView(LiveKind.yarisma, LivePhase.podium, {..._reveal, ..._top}),
    );
    expect(find.text('Ali'), findsOneWidget);
    expect(find.text('750 puan, 1 doğru'), findsOneWidget);
    repo
      ..viewError = const NotFoundFailure('yok')
      ..events.add(null);
    await tester.pump();
    await tester.pump();
    expect(find.text('Ali'), findsOneWidget);
    expect(find.text('Oyun kapandı'), findsNothing);
    await tapAndWait(tester, find.text('Meydan’a dön'));
    expect(find.byType(LiveGamePage), findsNothing);
  });

  testWidgets('Son kandil kürsüsü birlikte kazananları ayırır', (tester) async {
    await pump(
      tester,
      liveView(LiveKind.sonKandil, LivePhase.podium, {
        ..._reveal,
        'top': [
          for (var i = 0; i < 5; i++)
            {'name': 'Kazanan $i', 'score': 9, 'winner': true},
        ],
      }),
    );
    expect(find.text('Birlikte kazandılar'), findsOneWidget);
    expect(find.text('Kazanan 4'), findsOneWidget);
    await shut(tester);
  });

  testWidgets('hoca kürsüde zorlanılan soruyu görür ve kapatır', (
    tester,
  ) async {
    await pump(
      tester,
      liveView(LiveKind.yarisma, LivePhase.podium, {
        ..._reveal,
        ..._top,
        ..._manages,
        'players': [_player('p1', 'Zeyd')],
        'hardest': {'n': 2, 'text': 'Zor soru', 'right_percent': 10},
      }),
    );
    expect(find.textContaining('Zor soru'), findsOneWidget);
    expect(find.text('Zeyd'), findsOneWidget);
    await tapAndWait(tester, find.text('Kapat'));
    await tapAndWait(tester, find.text('Oyunu kapat'));
    expect(repo.calls, ['close']);
    expect(find.byType(LiveGamePage), findsNothing);
  });

  testWidgets('bağlantı yokken şerit, kapanınca haber', (tester) async {
    await pump(tester, liveView(LiveKind.yarisma, LivePhase.question, _quiz));
    repo
      ..viewError = const UnexpectedFailure('x')
      ..events.add(null);
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Bağlanıyor'), findsOneWidget);
    expect(find.text('114'), findsOneWidget);
    repo
      ..viewError = const NotFoundFailure('yok')
      ..events.add(null);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Oyun kapandı'), findsOneWidget);
    await tapAndWait(tester, find.text('Meydan’a dön'));
    expect(find.byType(LiveGamePage), findsNothing);
    expect(repo.calls, isEmpty);
  });

  testWidgets('öğrencide geri tuşu onay ister ve oyundan çıkarır', (
    tester,
  ) async {
    await pump(tester, liveView(LiveKind.sonKandil, LivePhase.question, _quiz));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('geri dönemezsin'), findsOneWidget);
    await tapAndWait(tester, find.text('Vazgeç'));
    expect(repo.calls, isEmpty);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    await tapAndWait(tester, find.text('Çık'));
    expect(repo.calls, ['leave']);
    expect(find.byType(LiveGamePage), findsNothing);
  });

  testWidgets('hocanın çıkması oyunu bitirmez', (tester) async {
    await pump(
      tester,
      liveView(LiveKind.yarisma, LivePhase.question, {..._quiz, ..._manages}),
    );
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    await tapAndWait(tester, find.text('Çık'));
    expect(repo.calls, isEmpty);
    expect(find.byType(LiveGamePage), findsNothing);
  });

  final steps = <String, LiveView>{
    for (final host in [false, true]) ...{
      'lobi hoca=$host': liveView(LiveKind.yarisma, LivePhase.lobby, {
        if (host) ..._manages,
        'names': [_long, 'Ali', _long],
        if (host) 'players': [_player('a', _long), _player('b', 'Ali')],
      }),
      'geri sayım hoca=$host': liveView(LiveKind.yarisma, LivePhase.countdown, {
        if (host) ..._manages,
        'ends_at': '2027-01-02T10:00:03Z',
      }),
      for (final kind in [LiveKind.yarisma, LiveKind.sonKandil])
        for (final (phase, data) in [
          (LivePhase.question, _quiz),
          (LivePhase.reveal, _reveal),
          (LivePhase.podium, _reveal),
        ])
          '${kind.id} ${phase.name} hoca=$host': liveView(kind, phase, {
            ...data,
            if (phase != LivePhase.question) ..._top,
            'my_choice': '110',
            'standing': 12,
            'held': true,
            'support_given': true,
            if (host) ...{
              ..._manages,
              'players': [
                _player('a', _long, answered: true, correct: false, ms: 19900),
                _player('b', 'Ali'),
              ],
              'hardest': {
                'n': 2,
                'text': 'Uzunca bir soru cümlesi burada yazar mı?',
                'right_percent': 5,
              },
            },
          }),
    },
  };
  for (final MapEntry(:key, :value) in steps.entries) {
    testWidgets('320 genişlik, 2 kat yazı taşmaz: $key', (tester) async {
      await pump(tester, value, size: const Size(320, 640), scale: 2);
      expect(tester.takeException(), isNull);
      await pump(tester, value, still: true);
      expect(tester.takeException(), isNull);
      await shut(tester);
    });
  }
}
