import 'dart:async';
import 'dart:math';

import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/domain/entities/game_logic.dart';
import 'package:e_medrese/presentation/features/games/game_frame.dart';
import 'package:e_medrese/presentation/widgets/celebration.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _key = 'oyun.bilgi';
const _seconds = 20;

/// Bilgi yarışması: 10 soru, dört şık. Süre istenirse kapatılır.
class QuizGamePage extends ConsumerStatefulWidget {
  /// Sayfa.
  const QuizGamePage({this.random, super.key});

  /// Soru seçimi; testte sabitlenir.
  final Random? random;

  @override
  ConsumerState<QuizGamePage> createState() => _QuizGamePageState();
}

class _QuizGamePageState extends ConsumerState<QuizGamePage> {
  late final Random _random = widget.random ?? Random();
  late final AppLifecycleListener _lifecycle;
  GamePhase _phase = GamePhase.intro;
  bool _timed = true;
  bool _newRecord = false;
  List<QuizRound> _rounds = const [];
  final _results = <bool>[];
  String? _picked;

  /// Bu turda şık eleme hakkı kullanıldı mı.
  bool _helped = false;
  Set<String> _removed = const {};
  Timer? _timer;
  int _left = _seconds;

  bool _answered = false;

  /// Cevap yazılınca sonuç eklenir; açıklama sürerken aynı soruda kalınır.
  int get _index => _results.length - (_answered ? 1 : 0);
  QuizRound get _round => _rounds[_index];
  int get _correct => _results.where((r) => r).length;

  @override
  void initState() {
    super.initState();
    // Uygulama arkadayken süre işlemez, dönünce kaldığı yerden sürer.
    _lifecycle = AppLifecycleListener(
      onHide: () => _timer?.cancel(),
      onShow: _runTimer,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _start() {
    setState(() {
      _rounds = pickQuiz(_random);
      _results.clear();
      _newRecord = false;
      _helped = false;
      _phase = GamePhase.play;
    });
    _ask();
  }

  void _ask() {
    setState(() {
      _answered = false;
      _picked = null;
      _removed = const {};
      _left = _seconds;
    });
    _runTimer();
  }

  /// Art arda bilinen soru.
  int get _run => _results.reversed.takeWhile((r) => r).length;

  void _help() => setState(() {
    _helped = true;
    _removed = (List.of(
      _round.question.wrong,
    )..shuffle(_random)).take(2).toSet();
  });

  void _runTimer() {
    _timer?.cancel();
    if (!_timed || _answered || _phase != GamePhase.play) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_left > 1) {
        setState(() => _left--);
      } else {
        _answer(null);
      }
    });
  }

  /// [option] `null` ise süre dolmuştur.
  void _answer(String? option) {
    // Aynı karede ikinci dokunuş sayılmasın.
    if (_answered) return;
    _timer?.cancel();
    final right = option == _round.question.answer;
    gameHaptic(right: right);
    setState(() {
      _picked = option;
      _results.add(right);
      _answered = true;
    });
    if (saveRecord(ref, _key, _correct)) _newRecord = true;
  }

  void _next() {
    if (_results.length < _rounds.length) return _ask();
    setState(() => _phase = GamePhase.end);
    if (_newRecord) {
      unawaited(
        celebrate(
          context,
          title: 'Yeni rekor',
          message: '10 soruda $_correct doğru.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = watchRecord(ref, _key);
    final record = best == null
        ? null
        : 'En iyi sonucun: 10 soruda $best doğru';
    return Scaffold(
      appBar: AppBar(title: const Text('Bilgi yarışması')),
      body: switch (_phase) {
        GamePhase.intro => GameIntro(
          icon: Icons.quiz,
          color: Cini.mercan,
          title: 'Bildiklerini yokla',
          text:
              'Kolaydan zora 10 soru. Her cevaptan sonra doğrusunu ve '
              'kısa açıklamasını okursun. Bir kez iki yanlış şıkkı '
              'eleyebilirsin.',
          record: record,
          options: Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile(
              value: _timed,
              onChanged: (v) => setState(() => _timed = v),
              title: const Text('Süreli oyna'),
              subtitle: Text(
                _timed
                    ? 'Her soru için $_seconds saniye'
                    : 'Acele yok, istediğin kadar düşün',
              ),
            ),
          ),
          buttons: [
            FilledButton(onPressed: _start, child: const Text('Başla')),
          ],
        ),
        GamePhase.play => _play(context),
        GamePhase.end => GameEnd(
          lights: _results,
          title: switch (_correct) {
            10 => 'Hepsini bildin',
            >= 7 => 'Çok güzel',
            >= 4 => 'Güzel bir tur oldu',
            _ => 'Her soru yeni bir bilgi',
          },
          text: _correct == 10
              ? '10 sorunun 10 kandili de yandı.'
              : '10 soruda $_correct doğru. Açıklamalar aklında kalırsa bir '
                    'dahaki tura daha çok kandil yanar.',
          record: record,
          buttons: [
            FilledButton(onPressed: _start, child: const Text('Tekrar oyna')),
          ],
        ),
      },
    );
  }

  Widget _play(BuildContext context) {
    final theme = Theme.of(context);
    final q = _round.question;
    final right = _answered && _results.last;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: KandilRow(
            lights: [
              for (var i = 0; i < _rounds.length; i++)
                i < _results.length && _results[i],
            ],
          ),
        ),
        Expanded(
          child: ListView(
            // Yeni soru baştan görünsün.
            key: ValueKey(q.text),
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_index + 1}. soru, '
                      '${q.topic.label}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (_timed)
                    Text('$_left sn', style: theme.textTheme.titleMedium),
                ],
              ),
              if (_timed) ...[
                const SizedBox(height: 8),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: _left / _seconds,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                    color: _left <= 5
                        ? theme.colorScheme.tertiary
                        : theme.colorScheme.primary,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Text(q.text, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 20),
              QuizOptions(
                round: _round,
                answered: _answered,
                picked: _picked,
                removed: _removed,
                onPick: _answer,
              ),
              if (!_answered && !_helped)
                OutlinedButton.icon(
                  onPressed: _help,
                  icon: const Icon(Icons.filter_2),
                  label: const Text('İki şıkkı ele'),
                ),
            ],
          ),
        ),
        if (_answered)
          GameFeedback(
            right: right,
            title: right
                ? _run > 2
                      ? 'Doğru, art arda $_run'
                      : 'Doğru'
                : _picked == null
                ? 'Süre doldu'
                : 'Doğrusu: ${q.answer}',
            text: _picked == null
                ? 'Doğru cevap: ${q.answer}. ${q.why}'
                : q.why,
            button: _results.length < _rounds.length
                ? 'Sıradaki soru'
                : 'Sonucu gör',
            onNext: _next,
          ),
      ],
    );
  }
}
