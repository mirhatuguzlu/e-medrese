import 'dart:async';
import 'dart:math';

import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/domain/entities/game_play.dart';
import 'package:e_medrese/presentation/features/games/game_frame.dart';
import 'package:e_medrese/presentation/widgets/celebration.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _key = 'oyun.hizli';
const _seconds = 60;

/// Art arda bu kadar doğruda süre eklenir.
const _combo = 5;
const _bonus = 5;
const _penalty = 3;

/// Hızlı tur: terimle yazan anlam uyuyor mu. Seri süre kazandırır, yanlış
/// süre götürür.
class SpeedGamePage extends ConsumerStatefulWidget {
  /// Sayfa.
  const SpeedGamePage({this.random, super.key});

  /// Kart sırası; testte sabitlenir.
  final Random? random;

  @override
  ConsumerState<SpeedGamePage> createState() => _SpeedGamePageState();
}

class _SpeedGamePageState extends ConsumerState<SpeedGamePage> {
  late final Random _random = widget.random ?? Random();
  late final AppLifecycleListener _lifecycle;
  GamePhase _phase = GamePhase.intro;
  List<SpeedCard> _deck = [];
  final _missed = <(String, String)>{};
  Timer? _timer;
  int _left = _seconds;
  int _score = 0;
  int _run = 0;
  int _turn = 0;
  bool _newRecord = false;
  bool? _lastRight;
  String _note = '';

  @override
  void initState() {
    super.initState();
    // Uygulama arkadayken süre işlemez.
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
      _deck = speedDeck(_random);
      _missed.clear();
      _left = _seconds;
      _score = _run = _turn = 0;
      _newRecord = false;
      _lastRight = null;
      _note = 'Art arda $_combo doğru, $_bonus saniye kazandırır.';
      _phase = GamePhase.play;
    });
    _runTimer();
  }

  void _runTimer() {
    _timer?.cancel();
    if (_phase != GamePhase.play) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _spend(1));
  }

  void _spend(int seconds) {
    setState(() => _left = max(0, _left - seconds));
    if (_left > 0) return;
    _timer?.cancel();
    setState(() => _phase = GamePhase.end);
    if (_newRecord) {
      unawaited(
        celebrate(
          context,
          title: 'Yeni rekor',
          message: 'Bir turda $_score doğru.',
        ),
      );
    }
  }

  void _answer({required bool yes}) {
    if (_phase != GamePhase.play) return;
    final card = _deck.last;
    final (term, meaning) = card.pair;
    final right = yes == card.isTrue;
    gameHaptic(right: right);
    setState(() {
      _deck.removeLast();
      if (_deck.isEmpty) _deck = speedDeck(_random);
      _turn++;
      _lastRight = right;
      if (right) {
        _score++;
        _run++;
        final bonus = _run % _combo == 0;
        if (bonus) _left += _bonus;
        _note = bonus
            ? 'Art arda $_run. $_bonus saniye kazandın.'
            : _run > 1
            ? 'Art arda $_run'
            : 'Doğru';
      } else {
        _run = 0;
        _missed.add(card.pair);
        _note = '$term: $meaning';
      }
    });
    if (saveRecord(ref, _key, _score)) _newRecord = true;
    if (!right) _spend(_penalty);
  }

  @override
  Widget build(BuildContext context) {
    final best = watchRecord(ref, _key);
    final record = best == null ? null : 'En iyi turun: $best doğru';
    return Scaffold(
      appBar: AppBar(title: const Text('Hızlı tur')),
      body: switch (_phase) {
        GamePhase.intro => GameIntro(
          icon: Icons.bolt,
          color: Cini.mercan,
          title: 'Doğru mu, yanlış mı?',
          text:
              '$_seconds saniyen var. Anlam kelimeye uyuyorsa Doğru, '
              'uymuyorsa Yanlış de. Seri yaptıkça süren uzar.',
          record: record,
          buttons: [
            FilledButton(onPressed: _start, child: const Text('Başla')),
          ],
        ),
        GamePhase.play => _play(context),
        GamePhase.end => GameEnd(
          title: '$_score doğru',
          text: _missed.isEmpty
              ? 'Hiç yanlışın yok, maşallah.'
              : [
                  'Bunlara bir daha bak:',
                  for (final (t, m) in _missed.take(5)) '$t: $m',
                ].join('\n'),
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
    final c = theme.colorScheme;
    final card = _deck.last;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$_score doğru',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                Text('$_left sn', style: theme.textTheme.titleLarge),
              ],
            ),
            const SizedBox(height: 8),
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: min(1, _left / _seconds),
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
                color: _left <= 10 ? c.tertiary : c.primary,
                backgroundColor: c.surfaceContainerHighest,
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    child: Card(
                      key: ValueKey(_turn),
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 36,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: Semantics(
                            liveRegion: true,
                            child: Column(
                              children: [
                                Text(
                                  card.pair.$1,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.displaySmall,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  card.shown,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    color: c.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // İki satırlık yer ayrılır; düğmeler yerinden oynamaz.
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_lastRight != null) ...[
                    Icon(
                      _lastRight! ? Icons.check_circle : Icons.lightbulb,
                      color: _lastRight! ? c.primary : c.tertiary,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(_note, style: theme.textTheme.titleMedium),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final yes in const [false, true]) ...[
                  if (yes) const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(72),
                        backgroundColor: yes ? Cini.zumrut : Cini.mercan,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => _answer(yes: yes),
                      icon: Icon(yes ? Icons.check : Icons.close),
                      label: Text(yes ? 'Doğru' : 'Yanlış'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
