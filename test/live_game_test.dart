import 'dart:math';

import 'package:e_medrese/core/constants/game_quiz.dart';
import 'package:e_medrese/core/constants/game_spies.dart';
import 'package:e_medrese/domain/entities/live_game.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Casus kelimeleri: 10 konu, 12 kelime, hiç tekrar yok', () {
    expect(spyWords, hasLength(10));
    for (final words in spyWords.values) {
      expect(words.toSet(), hasLength(12));
    }
    expect(spyWords.values.expand((w) => w).toSet(), hasLength(120));
  });

  test('her konuda 20 farklı soru, kolaydan zora', () {
    for (final t in QuizTopic.values) {
      final content = quizContent({t}, 20, Random(1));
      expect(content.map((q) => q['text']).toSet(), hasLength(20));
      final levels = [
        for (final c in content)
          quizQuestions.firstWhere((q) => q.text == c['text']).level.index,
      ];
      expect(levels, [...levels]..sort(), reason: t.label);
    }
  });

  test('sunucu sınırı: metinler en çok 300 karakter, şıklar farklı', () {
    for (final q in quizQuestions) {
      final options = [q.answer, ...q.wrong];
      expect(options.toSet(), hasLength(4), reason: q.text);
      for (final s in [q.text, q.why, ...options]) {
        expect(s.trim(), isNotEmpty);
        expect(s.length, lessThanOrEqualTo(300), reason: s);
      }
    }
  });

  test('Casus içeriği: farklı konular, yanlışlar aynı konudan', () {
    final content = spyContent(5, Random(1));
    expect(content.map((c) => c['topic']).toSet(), hasLength(5));
    for (final c in content) {
      final decoys = c['decoys']! as List<String>;
      expect(decoys.toSet(), hasLength(5));
      expect(decoys, isNot(contains(c['word'])));
      expect(spyWords[c['topic']], containsAll([...decoys, c['word']]));
    }
  });

  final common = {
    'id': 'g1',
    'code': 'K7RMP',
    'round': 4,
    'rounds': 10,
    'speaker': 0,
    'seconds': 20,
    'held': false,
    'ends_at': '2027-01-02T10:00:12.5+00:00',
    'now': '2027-01-02T10:00:00+00:00',
    'me': 'u1',
    'is_host': false,
    'plays': true,
    'player_count': 25,
  };

  test('öğrencinin yarışma görünümü', () {
    final v = LiveView.fromJson({
      ...common,
      'kind': 'yarisma',
      'phase': 'question',
      'question': 'Soru?',
      'options': ['a', 'b', 'c', 'd'],
      'my_choice': null,
      'my': {'score': 750, 'correct': 1, 'lights': 3, 'out': false},
    });
    expect(v.kind, LiveKind.yarisma);
    expect(v.phase, LivePhase.question);
    expect(v.options, hasLength(4));
    expect(v.my!.score, 750);
    expect(v.answer, isNull);
    expect(v.players, isEmpty);
    expect(v.endsAt!.difference(v.now), const Duration(milliseconds: 12500));
  });

  test('hocanın Son kandil kürsüsü', () {
    final v = LiveView.fromJson({
      ...common,
      'kind': 'son_kandil',
      'phase': 'podium',
      'ends_at': null,
      'is_host': true,
      'standing': 2,
      'support_given': true,
      'right_percent': 50,
      'top': [
        {'name': 'Ali', 'score': 9, 'winner': true},
      ],
      'players': [
        {
          'id': 'u2',
          'name': 'Ali',
          'answered': true,
          'correct': true,
          'ms': 3100,
          'score': 0,
          'lights': 2,
        },
        {
          'id': 'u3',
          'name': 'Ayşe',
          'answered': false,
          'correct': null,
          'ms': null,
          'score': 0,
          'lights': 0,
        },
      ],
      'hardest': {'n': 2, 'text': 'Zor soru', 'right_percent': 10},
    });
    expect(v.endsAt, isNull);
    expect(v.top.single.winner, isTrue);
    expect(v.players.first.ms, 3100);
    expect(v.players.last.correct, isNull);
    expect(v.hardest!.text, 'Zor soru');
    expect(v.supportGiven, isTrue);
  });

  test('casusun ve hocanın Casus görünümü', () {
    final spy = LiveView.fromJson({
      ...common,
      'kind': 'casus',
      'phase': 'guess',
      'topic': 'Yemek',
      'i_am_spy': true,
      'speakers': [
        {'id': 'u1', 'name': 'Ali'},
      ],
      'guess_options': ['a', 'b', 'c', 'd', 'e', 'f'],
      'class_wins': 1,
      'spy_wins': 2,
    });
    expect(spy.iAmSpy, isTrue);
    expect(spy.word, isNull);
    expect(spy.guessOptions, hasLength(6));
    expect(spy.speakers.single.name, 'Ali');

    final host = LiveView.fromJson({
      ...common,
      'kind': 'casus',
      'phase': 'result',
      'word': 'pilav',
      'spy_name': 'Ali',
      'outcome': 'sinif',
      'votes': [
        {'voter': 'Ayşe', 'target': 'Ali'},
      ],
    });
    expect(host.outcome, 'sinif');
    expect(host.votes.single, (voter: 'Ayşe', target: 'Ali'));
  });

  test('bilinmeyen oyun türü çökertmez, hata verir', () {
    expect(
      () => LiveView.fromJson({...common, 'kind': 'yeni', 'phase': 'lobby'}),
      throwsFormatException,
    );
  });
}
