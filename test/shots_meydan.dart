// Meydan'ın ekran görüntüleri: flutter test test/shots_meydan.dart
import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/live_repository.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/domain/entities/live_game.dart';
import 'package:e_medrese/presentation/features/live/live_controller.dart';
import 'package:e_medrese/presentation/features/live/live_game_page.dart';
import 'package:e_medrese/presentation/features/live/live_join_page.dart';
import 'package:e_medrese/presentation/features/live/live_setup_page.dart';
import 'package:e_medrese/presentation/features/live/meydan_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'shots.dart';

const Map<String, Object?> _quiz = {
  'round': 4,
  'question': 'Peygamberimiz hicrette hangi mağarada saklandı?',
  'options': ['Hira', 'Sevr', 'Ashab-ı Kehf', 'Uhud'],
  'answer': 'Sevr',
  'why': 'Hz. Ebu Bekir ile üç gün Sevr mağarasında kaldılar.',
  'right_percent': 64,
  'standing': 11,
  'my': {'score': 2150, 'correct': 3, 'lights': 2, 'out': false},
};

const Map<String, Object?> _top = {
  'top': [
    {'name': 'Ömer Faruk', 'score': 3240, 'winner': true},
    {'name': 'Ayşe Nur', 'score': 2980, 'winner': true},
    {'name': 'Bilal', 'score': 2150, 'winner': false},
  ],
};

const Map<String, Object?> _host = {
  'is_host': true,
  'plays': false,
  'my': null,
  'players': [
    {
      'id': 'a',
      'name': 'Ali',
      'answered': true,
      'correct': true,
      'ms': 3100,
      'score': 2100,
      'lights': 3,
    },
    {
      'id': 'b',
      'name': 'Ayşe Nur',
      'answered': true,
      'correct': false,
      'ms': 5000,
      'score': 1800,
      'lights': 1,
    },
    {'id': 'c', 'name': 'Ömer Faruk', 'score': 900, 'lights': 2},
  ],
  'hardest': {'n': 2, 'text': 'İlk vahiy nerede geldi?', 'right_percent': 20},
};

const List<String> _names = [
  'Ali',
  'Ayşe Nur',
  'Ömer Faruk',
  'Bilal',
  'Zeynep',
  'Yusuf',
  'Hatice',
];

void main() {
  testWidgets('meydan', (tester) async {
    Future<void> page(String name, Widget home, {bool dark = false}) => shot(
      tester,
      name,
      home,
      dark: dark,
      overrides: [
        ...pushOverrides(),
        sessionProvider.overrideWith((ref) => Stream.value(testSession)),
        liveRepositoryProvider.overrideWithValue(
          FakeLiveRepository()..myGame = 'g1',
        ),
        myMedresesProvider.overrideWith((ref) => const Ok([testMedrese])),
      ],
    );

    await page('meydan', const MeydanPage());
    await page('meydan_koyu', const MeydanPage(), dark: true);
    await page('meydan_katil', const LiveJoinPage());
    await page('meydan_kur', const LiveSetupPage(kind: LiveKind.yarisma));

    Future<void> game(
      String name,
      LiveKind kind,
      LivePhase phase,
      Map<String, dynamic> data, {
      int ms = 2600,
    }) => shot(
      tester,
      'meydan_$name',
      const LiveGamePage(gameId: 'g1'),
      overrides: [
        liveRepositoryProvider.overrideWithValue(
          FakeLiveRepository(liveView(kind, phase, data)),
        ),
        liveClockProvider.overrideWithValue(() => DateTime.utc(2027, 1, 2, 10)),
      ],
      settle: false,
      before: () async {
        for (var i = 0; i < ms; i += 100) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      },
    );

    const y = LiveKind.yarisma;
    const s = LiveKind.sonKandil;
    await game('lobi', y, LivePhase.lobby, {
      'names': _names,
      'player_count': 7,
    });
    await game('lobi_hoca', s, LivePhase.lobby, {
      ..._host,
      'players': [
        for (final n in _names) {'id': n, 'name': n},
      ],
      'player_count': 7,
    });
    await game('sayim', y, LivePhase.countdown, {
      'round': 0,
      'ends_at': '2027-01-02T10:00:03Z',
    });
    await game('soru', y, LivePhase.question, {
      ..._quiz,
      'standing': null,
      'ends_at': '2027-01-02T10:00:04Z',
    });
    await game('aciklama', y, LivePhase.reveal, {
      ..._quiz,
      ..._top,
      'standing': null,
      'my_choice': 'Sevr',
    }, ms: 700);
    await game('kandil', s, LivePhase.reveal, {
      ..._quiz,
      'my_choice': 'Hira',
      'support_given': true,
    });
    await game('hoca', y, LivePhase.question, {
      ..._quiz,
      ..._host,
      'standing': null,
    });
    await game('kursu', y, LivePhase.podium, {..._quiz, ..._top});
    await game('kursu_kandil', s, LivePhase.podium, {..._quiz, ..._top});
    await game('kursu_hoca', y, LivePhase.podium, {
      ..._quiz,
      ..._top,
      ..._host,
    });

    const c = LiveKind.casus;
    const round = {
      'round': 2,
      'rounds': 3,
      'topic': 'Yemek',
      'word': 'Mercimek çorbası',
      'speakers': [
        {'id': 'u1', 'name': 'Ali'},
        {'id': 'u2', 'name': 'Ayşe Nur'},
        {'id': 'u3', 'name': 'Ömer Faruk'},
        {'id': 'u4', 'name': 'Bilal'},
      ],
      'class_wins': 2,
      'spy_wins': 1,
      'spy_name': 'Ayşe Nur',
      'outcome': 'sinif',
    };
    await game('casus_kart', c, LivePhase.secret, round);
    await game('casus_ipucu', c, LivePhase.clue, {...round, 'speaker': 1});
    await game('casus_oy', c, LivePhase.vote, {...round, 'my_choice': 'u2'});
    await game('casus_hoca', c, LivePhase.vote, {
      ...round,
      'is_host': true,
      'plays': false,
      'votes': [
        {'voter': 'Ali', 'target': 'Ayşe Nur'},
        {'voter': 'Bilal', 'target': 'Ömer Faruk'},
      ],
    });
    await game('casus_sonuc', c, LivePhase.result, round);
    await game('casus_kursu', c, LivePhase.podium, round);
    await tester.pumpWidget(const SizedBox());
  });
}
