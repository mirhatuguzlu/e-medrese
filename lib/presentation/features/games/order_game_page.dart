import 'dart:async';
import 'dart:math';

import 'package:e_medrese/core/constants/game_orders.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/domain/entities/game_logic.dart';
import 'package:e_medrese/presentation/features/games/game_frame.dart';
import 'package:e_medrese/presentation/widgets/celebration.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _key = 'oyun.sira';
const _setCount = 5;

/// Sıraya diz: karışık adımlara doğru sırayla dokunulur.
class OrderGamePage extends ConsumerStatefulWidget {
  /// Sayfa.
  const OrderGamePage({this.random, super.key});

  /// Dizi seçimi; testte sabitlenir.
  final Random? random;

  @override
  ConsumerState<OrderGamePage> createState() => _OrderGamePageState();
}

class _OrderGamePageState extends ConsumerState<OrderGamePage> {
  late final Random _random = widget.random ?? Random();
  GamePhase _phase = GamePhase.intro;
  List<OrderSet> _sets = const [];
  late OrderRound _round;

  /// Biten dizilerin hatasız olup olmadığı.
  final _results = <bool>[];
  bool _newRecord = false;
  String? _wrong;

  int get _clean => _results.where((r) => r).length;

  void _start() => setState(() {
    _sets = (List.of(orderSets)..shuffle(_random)).take(_setCount).toList();
    _results.clear();
    _newRecord = false;
    _round = OrderRound(_sets.first, _random);
    _wrong = null;
    _phase = GamePhase.play;
  });

  void _tap(String step) {
    // Aynı karede ikinci dokunuş yanlış sayılmasın.
    if (!_round.left.contains(step)) return;
    final right = _round.tap(step);
    gameHaptic(right: right);
    setState(() {
      _wrong = right ? null : step;
      if (_round.next == null) _results.add(_round.mistakes == 0);
    });
    if (_round.next == null && saveRecord(ref, _key, _clean)) {
      _newRecord = true;
    }
  }

  void _next() {
    if (_results.length < _setCount) {
      return setState(
        () => _round = OrderRound(_sets[_results.length], _random),
      );
    }
    setState(() => _phase = GamePhase.end);
    if (_newRecord) {
      unawaited(
        celebrate(
          context,
          title: 'Yeni rekor',
          message: '$_setCount diziden $_clean tanesi hatasız.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = watchRecord(ref, _key);
    final record = best == null
        ? null
        : 'En iyi sonucun: $_setCount dizide $best hatasız';
    return Scaffold(
      appBar: AppBar(title: const Text('Sıraya diz')),
      body: switch (_phase) {
        GamePhase.intro => GameIntro(
          icon: Icons.swap_vert,
          color: Cini.zeytin,
          title: 'Önce hangisi gelir?',
          text:
              'Abdest, namaz, hac ve siyerden $_setCount dizi. Karışık '
              'adımlara doğru sırayla dokun. Hatasız biten her dizide bir '
              'kandil yanar.',
          record: record,
          buttons: [
            FilledButton(onPressed: _start, child: const Text('Başla')),
          ],
        ),
        GamePhase.play => _play(context),
        GamePhase.end => GameEnd(
          lights: _results,
          title: switch (_clean) {
            _setCount => 'Hepsi yerli yerinde',
            >= 3 => 'Çok güzel dizdin',
            _ => 'Sıralar yerine oturuyor',
          },
          text:
              '$_setCount diziyi de tamamladın, $_clean tanesini hatasız '
              'dizdin.',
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
    final done = _round.next == null;
    // İkinci yanlıştan sonra doğru adım söylenir, kimse takılıp kalmaz.
    final help = _wrong == null
        ? null
        : _round.missesHere < 2
        ? '“$_wrong” biraz daha sonra geliyor. Listeye bir daha bak.'
        : 'Sıradaki adım: ${_round.next}';
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: KandilRow(
            lights: [
              for (var i = 0; i < _setCount; i++)
                i < _results.length && _results[i],
            ],
          ),
        ),
        Expanded(
          child: ListView(
            key: ValueKey(_round.set.title),
            padding: const EdgeInsets.all(20),
            children: [
              Text(_round.set.title, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 12),
              for (final (i, step) in _round.placed.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: c.primary,
                        foregroundColor: c.onPrimary,
                        child: Text(
                          '${i + 1}',
                          textScaler: TextScaler.noScaling,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(step, style: theme.textTheme.titleMedium),
                      ),
                    ],
                  ),
                ),
              if (!done) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      help ??
                          (_round.placed.isEmpty
                              ? 'İlk sırada hangisi var?'
                              : 'Peki sonra?'),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: c.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                for (final step in _round.left)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ChoiceTile(
                      mark: step == _wrong ? ChoiceMark.wrong : ChoiceMark.none,
                      onTap: () => _tap(step),
                      child: Text(step),
                    ),
                  ),
              ],
            ],
          ),
        ),
        if (done)
          GameFeedback(
            right: true,
            title: _round.mistakes == 0 ? 'Hatasız dizdin' : 'Dizi tamam',
            text: _round.set.note,
            button: _results.length < _setCount
                ? 'Sıradaki dizi'
                : 'Sonucu gör',
            onNext: _next,
          ),
      ],
    );
  }
}
