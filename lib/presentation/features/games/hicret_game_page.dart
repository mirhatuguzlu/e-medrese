import 'dart:async';
import 'dart:math';

import 'package:e_medrese/core/constants/game_hicret.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/local_store.dart';
import 'package:e_medrese/domain/entities/game_logic.dart';
import 'package:e_medrese/domain/entities/game_play.dart';
import 'package:e_medrese/presentation/features/games/game_frame.dart';
import 'package:e_medrese/presentation/widgets/celebration.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _key = 'oyun.hicret';

/// Hicret yolu: her durak için 5 soru; 4 doğruda kandili yanar. Yol telefonda
/// kalır, istenen gün kaldığı yerden sürer.
class HicretGamePage extends ConsumerStatefulWidget {
  /// Sayfa.
  const HicretGamePage({this.random, super.key});

  /// Soru seçimi; testte sabitlenir.
  final Random? random;

  @override
  ConsumerState<HicretGamePage> createState() => _HicretGamePageState();
}

class _HicretGamePageState extends ConsumerState<HicretGamePage> {
  late final Random _random = widget.random ?? Random();
  List<QuizRound> _rounds = const [];
  final _results = <bool>[];
  String? _picked;

  /// Varılan durak sayısı.
  late int _reached = ref.read(localStoreProvider).read(_key) as int? ?? 0;

  /// Son denemede durağa varılamadıysa kısa not.
  String? _note;

  bool get _playing => _rounds.isNotEmpty;
  bool get _home => _reached >= hicretStops.length;
  int get _index => _results.length - (_picked == null ? 0 : 1);
  int get _correct => _results.where((r) => r).length;

  void _save(int reached) {
    _reached = reached;
    unawaited(ref.read(localStoreProvider).write(_key, reached));
  }

  void _start() => setState(() {
    // Yeni yürüyüş ilk durağa varınca yazılır; vazgeçen eski yolu kaybetmez.
    if (_home) _reached = 0;
    _rounds = pickHicret(_reached, _random);
    _results.clear();
    _picked = null;
  });

  void _answer(String option) {
    if (_picked != null) return;
    final right = option == _rounds[_index].question.answer;
    gameHaptic(right: right);
    setState(() {
      _results.add(right);
      _picked = option;
    });
  }

  void _next() {
    // Aynı karede ikinci dokunuş iki durak geçirmesin.
    if (_picked == null) return;
    if (_results.length < _rounds.length) {
      return setState(() => _picked = null);
    }
    final arrived = _correct >= hicretNeeded;
    setState(() {
      _rounds = const [];
      _picked = null;
      _note = arrived
          ? null
          : '5 soruda $_correct doğru. Durağa varmak için $hicretNeeded '
                'doğru gerekiyor, sorular değişti, yeniden dene.';
      if (arrived) _save(_reached + 1);
    });
    if (!arrived) return;
    final stop = hicretStops[_reached - 1];
    unawaited(
      celebrate(
        context,
        title: _home ? 'Medine’ye vardın' : '${stop.name} kandili yandı',
        message: stop.info,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Hicret yolu')),
    body: _playing ? _play(context) : _road(context),
  );

  Widget _road(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  _home
                      ? 'Bütün yol aydınlandı'
                      : 'Bildikçe yolun kandilleri yanar',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  _note ??
                      'Peygamberimizin Mekke’den Medine’ye gittiği yolu '
                          'öğren. Her durak için 5 soru, $hicretNeeded doğru.',
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 24),
                const _Stop(
                  name: 'Mekke',
                  info: 'Yolun başladığı şehir.',
                  lit: true,
                ),
                for (final (i, s) in hicretStops.indexed)
                  _Stop(
                    name: s.name,
                    info: i < _reached
                        ? s.info
                        : i == _reached
                        ? 'Sıradaki durak'
                        : null,
                    lit: i < _reached,
                    last: i == hicretStops.length - 1,
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: FilledButton(
              onPressed: _start,
              child: Text(
                _home
                    ? 'Yolu baştan yürü'
                    : 'Sıradaki durak: ${hicretStops[_reached].name}',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _play(BuildContext context) {
    final theme = Theme.of(context);
    final round = _rounds[_index];
    final answered = _picked != null;
    final right = answered && _results.last;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: KandilRow(
            size: 26,
            lights: [
              for (var i = 0; i < _rounds.length; i++)
                i < _results.length && _results[i],
            ],
          ),
        ),
        Expanded(
          child: ListView(
            // Yeni soru baştan görünsün.
            key: ValueKey(round.question.text),
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                '${hicretStops[_reached].name} yolunda ${_index + 1}. soru',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Text(round.question.text, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 20),
              QuizOptions(
                round: round,
                answered: answered,
                picked: _picked,
                onPick: _answer,
              ),
            ],
          ),
        ),
        if (answered)
          GameFeedback(
            right: right,
            title: right ? 'Doğru' : 'Doğrusu: ${round.question.answer}',
            text: round.question.why,
            button: _results.length < _rounds.length
                ? 'Sıradaki soru'
                : 'Yola dön',
            onNext: _next,
          ),
      ],
    );
  }
}

/// Yoldaki durak: kandili ve sonraki durağa uzanan yol çizgisi.
class _Stop extends StatelessWidget {
  const _Stop({
    required this.name,
    required this.info,
    required this.lit,
    this.last = false,
  });

  final String name;
  final String? info;
  final bool lit;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 48,
            child: Column(
              children: [
                Kandil(lit: lit, size: 34),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 4,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: lit ? Cini.altin : c.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: lit ? null : c.onSurfaceVariant,
                    ),
                  ),
                  if (info != null) ...[
                    const SizedBox(height: 4),
                    Text(info!, style: theme.textTheme.bodyLarge),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
