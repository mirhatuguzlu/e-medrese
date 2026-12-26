import 'dart:async';
import 'dart:math';

import 'package:e_medrese/core/constants/game_letters.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/domain/entities/game_logic.dart';
import 'package:e_medrese/presentation/features/games/game_frame.dart';
import 'package:e_medrese/presentation/widgets/celebration.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

String _key(LetterMode mode) => 'oyun.elifba.${mode.name}';

/// Elif-ba: 28 harfin her biri bir kez sorulur; rekor, art arda bilinen harf.
class ElifbaGamePage extends ConsumerStatefulWidget {
  /// Sayfa.
  const ElifbaGamePage({this.random, super.key});

  /// Harf sırası; testte sabitlenir.
  final Random? random;

  @override
  ConsumerState<ElifbaGamePage> createState() => _ElifbaGamePageState();
}

class _ElifbaGamePageState extends ConsumerState<ElifbaGamePage> {
  late final Random _random = widget.random ?? Random();
  GamePhase _phase = GamePhase.intro;
  LetterMode _mode = LetterMode.ad;
  List<LetterRound> _rounds = const [];
  int _index = 0;
  int _correct = 0;
  int _run = 0;
  int _bestRun = 0;
  bool _newRecord = false;
  ArabicLetter? _picked;

  LetterRound get _round => _rounds[_index];

  void _start() => setState(() {
    _rounds = pickLetters(_mode, _random);
    _index = _correct = _run = _bestRun = 0;
    _newRecord = false;
    _picked = null;
    _phase = GamePhase.play;
  });

  void _answer(ArabicLetter letter) {
    if (_picked != null) return;
    final right = letter == _round.letter;
    gameHaptic(right: right);
    setState(() {
      _picked = letter;
      _run = right ? _run + 1 : 0;
      if (right) _correct++;
      _bestRun = max(_bestRun, _run);
    });
    if (saveRecord(ref, _key(_mode), _run)) _newRecord = true;
  }

  void _next() {
    if (_index + 1 < _rounds.length) {
      return setState(() {
        _index++;
        _picked = null;
      });
    }
    setState(() => _phase = GamePhase.end);
    if (_newRecord) {
      unawaited(
        celebrate(
          context,
          title: 'Yeni rekor',
          message: 'Art arda $_bestRun harf bildin.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = watchRecord(ref, _key(_mode));
    final record = best == null ? null : 'En uzun dizin: art arda $best harf';
    return Scaffold(
      appBar: AppBar(title: const Text('Elif-ba')),
      body: switch (_phase) {
        GamePhase.intro => GameIntro(
          icon: Icons.translate,
          color: Cini.firuze,
          title: 'Kur’an harflerini tanı',
          text: '28 harfin her biri bir kez sorulur.',
          record: record,
          options: RadioGroup<LetterMode>(
            groupValue: _mode,
            onChanged: (m) => setState(() => _mode = m!),
            child: Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final m in LetterMode.values)
                    RadioListTile(
                      value: m,
                      title: Text(m.label),
                      subtitle: Text(m.info),
                    ),
                ],
              ),
            ),
          ),
          buttons: [
            FilledButton(onPressed: _start, child: const Text('Başla')),
          ],
        ),
        GamePhase.play => _play(context),
        GamePhase.end => GameEnd(
          title: _correct == _rounds.length
              ? 'Bütün harfleri bildin'
              : 'Elif’ten Ye’ye bir tur',
          text:
              '${_rounds.length} harfte $_correct doğru. Art arda en çok '
              '$_bestRun harf bildin.',
          record: record,
          buttons: [
            FilledButton(onPressed: _start, child: const Text('Tekrar oyna')),
            OutlinedButton(
              onPressed: () => setState(() => _phase = GamePhase.intro),
              child: const Text('Oyun türünü değiştir'),
            ),
          ],
        ),
      },
    );
  }

  Widget _play(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final r = _round;
    final byName = _mode == LetterMode.harf;
    final answered = _picked != null;
    final right = _picked == r.letter;
    return Column(
      children: [
        Expanded(
          child: ListView(
            key: ValueKey(_index),
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_index + 1}. harf, toplam ${_rounds.length}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: c.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (_run > 1)
                    Text(
                      'Art arda $_run',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: c.primary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                child: SizedBox(
                  height: 190,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: byName
                          ? Text(
                              r.letter.name,
                              style: theme.textTheme.displaySmall,
                            )
                          : _Glyph(r.glyph, size: 96),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                switch (r.place) {
                  final p? => '${p.label} böyle yazılan harf hangisi?',
                  null when byName => 'Bu harf hangisi?',
                  null => 'Bu harfin adı ne?',
                },
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              for (final pair in [
                r.options.sublist(0, 2),
                r.options.sublist(2),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, l) in pair.indexed) ...[
                          if (i > 0) const SizedBox(width: 10),
                          Expanded(
                            child: ChoiceTile(
                              onTap: answered ? null : () => _answer(l),
                              mark: !answered
                                  ? ChoiceMark.none
                                  : l == r.letter
                                  ? ChoiceMark.right
                                  : l == _picked
                                  ? ChoiceMark.wrong
                                  : ChoiceMark.none,
                              child: byName
                                  ? _Glyph(l.char, size: 36)
                                  : Text(l.name, textAlign: TextAlign.center),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (answered)
          GameFeedback(
            right: right,
            title: right ? 'Doğru' : 'Bu harf ${r.letter.name}',
            text: right
                ? '${r.letter.name} harfini tanıdın.'
                : byName
                ? 'Seçtiğin harfin adı ${_picked!.name}. İkisini yan yana '
                      'karşılaştır.'
                : 'Seçtiğin ${_picked!.name} harfi ayrı yazılır. Noktalarına '
                      've biçimine bir daha bak.',
            button: _index + 1 < _rounds.length
                ? 'Sıradaki harf'
                : 'Sonucu gör',
            onNext: _next,
          ),
      ],
    );
  }
}

/// Arapça harf; satır yüksekliği alttaki noktalar kesilmesin diye geniştir.
class _Glyph extends StatelessWidget {
  const _Glyph(this.text, {required this.size});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    textDirection: TextDirection.rtl,
    locale: const Locale('ar'),
    style: TextStyle(fontSize: size, height: 1.5),
  );
}
