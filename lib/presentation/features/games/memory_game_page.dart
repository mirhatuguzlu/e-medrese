import 'dart:async';
import 'dart:math';

import 'package:e_medrese/core/constants/game_pairs.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/domain/entities/game_logic.dart';
import 'package:e_medrese/presentation/features/games/game_frame.dart';
import 'package:e_medrese/presentation/widgets/celebration.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

String _key(int pairs) => 'oyun.esler.$pairs';

/// Eşini bul: terimi anlamıyla eşleştiren kart oyunu; önce 6, sonra 8 çift.
class MemoryGamePage extends ConsumerStatefulWidget {
  /// Sayfa.
  const MemoryGamePage({this.random, super.key});

  /// Kart seçimi; testte sabitlenir.
  final Random? random;

  @override
  ConsumerState<MemoryGamePage> createState() => _MemoryGamePageState();
}

class _MemoryGamePageState extends ConsumerState<MemoryGamePage> {
  late final Random _random = widget.random ?? Random();
  GamePhase _phase = GamePhase.intro;
  int _count = 6;
  List<(String, String)> _pairs = const [];
  late MemoryBoard _board;
  String _status = '';

  void _start(int count) => setState(() {
    _count = count;
    _pairs = (List.of(memoryPairs)..shuffle(_random)).take(count).toList();
    _board = MemoryBoard(_pairs, _random);
    _status = 'İki kart aç, terimi anlamıyla eşleştir.';
    _phase = GamePhase.play;
  });

  void _tap(int i) {
    final wasMiss = _board.miss;
    final match = _board.flip(i);
    if (match) {
      gameHaptic(right: true);
      final (term, meaning) = _pairs[_board.cards[i].$1];
      _status = '$term: $meaning';
    } else if (_board.miss) {
      gameHaptic(right: false);
      _status = 'Bunlar eş değil. Aklında tut, başka bir kart aç.';
    } else if (wasMiss) {
      _status = 'Eşi nerede olabilir?';
    }
    setState(() {});
    if (_board.done) _finish();
  }

  void _finish() {
    setState(() => _phase = GamePhase.end);
    if (saveRecord(ref, _key(_count), _board.moves, lower: true)) {
      unawaited(
        celebrate(
          context,
          title: 'Yeni rekor',
          message: '$_count çifti ${_board.moves} hamlede buldun.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final best6 = watchRecord(ref, _key(6));
    final best8 = watchRecord(ref, _key(8));
    final best = _count == 6 ? best6 : best8;
    return Scaffold(
      appBar: AppBar(title: const Text('Eşini bul')),
      body: switch (_phase) {
        GamePhase.intro => GameIntro(
          icon: Icons.grid_view_rounded,
          color: Cini.erguvan,
          title: 'Her ismin bir anlamı var',
          text:
              'Esmaül Hüsna, namaz terimleri ve dini kavramlar. Kartları '
              'ikişer ikişer aç, ismi anlamıyla eşleştir. Ne kadar az hamle, '
              'o kadar iyi.',
          record: best6 == null
              ? null
              : [
                  'En az hamlen: 6 çiftte $best6',
                  if (best8 != null) '8 çiftte $best8',
                ].join(', '),
          buttons: [
            FilledButton(
              onPressed: () => _start(6),
              child: const Text('Başla'),
            ),
            // 8 çift, 6 çifti bitirene açılır.
            if (best6 != null)
              OutlinedButton(
                onPressed: () => _start(8),
                child: const Text('8 çiftle başla'),
              ),
          ],
        ),
        GamePhase.play => _play(context),
        GamePhase.end => GameEnd(
          title: 'Bütün eşler bulundu',
          text: '$_count çifti ${_board.moves} hamlede eşleştirdin.',
          record: best == null ? null : 'En az hamlen: $best',
          buttons: [
            if (_count == 6)
              FilledButton(
                onPressed: () => _start(8),
                child: const Text('8 çiftle oyna'),
              ),
            if (_count == 6)
              OutlinedButton(
                onPressed: () => _start(6),
                child: const Text('Tekrar oyna'),
              )
            else
              FilledButton(
                onPressed: () => _start(8),
                child: const Text('Tekrar oyna'),
              ),
          ],
        ),
      },
    );
  }

  Widget _play(BuildContext context) {
    final theme = Theme.of(context);
    final columns = _count == 6 ? 3 : 4;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        child: Column(
          children: [
            KandilRow(
              lights: [
                for (var i = 0; i < _count; i++) i < _board.matched.length,
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  _status,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ),
            for (var r = 0; r < _board.cards.length ~/ columns; r++)
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var c = 0; c < columns; c++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: _MemoryCard(
                            text: _board.cards[r * columns + c].$2,
                            place: r * columns + c + 1,
                            faceUp: _board.isFaceUp(r * columns + c),
                            matched: _board.matched.contains(
                              _board.cards[r * columns + c].$1,
                            ),
                            miss: _board.miss,
                            onTap: () => _tap(r * columns + c),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Text('Hamle: ${_board.moves}', style: theme.textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}

class _MemoryCard extends StatelessWidget {
  const _MemoryCard({
    required this.text,
    required this.place,
    required this.faceUp,
    required this.matched,
    required this.miss,
    required this.onTap,
  });

  final String text;
  final int place;
  final bool faceUp;
  final bool matched;

  /// Açık iki kart eş değil.
  final bool miss;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final wrong = miss && faceUp && !matched;
    final (fill, ink, line) = !faceUp
        ? (Cini.erguvan, Colors.white, Cini.erguvan)
        : matched
        ? (c.primaryContainer, c.onPrimaryContainer, c.primary)
        : wrong
        ? (c.errorContainer, c.onErrorContainer, c.error)
        : (c.surfaceContainerLow, c.onSurface, Cini.erguvan);
    return Semantics(
      button: !matched,
      label: faceUp ? '$place. kart: $text' : '$place. kart, kapalı',
      excludeSemantics: true,
      onTap: matched ? null : onTap,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          side: BorderSide(color: line, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: matched ? null : onTap,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.all(6),
                child: faceUp
                    // Her kelime kendi satırında: dar kartta kelime bölünmez,
                    // sığmayan yazı küçülür.
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          text.replaceAll(' ', '\n'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: ink,
                            height: 1.2,
                          ),
                        ),
                      )
                    : Icon(Icons.mosque, color: ink, size: 28),
              ),
              if (matched || wrong)
                Positioned(
                  right: 4,
                  top: 4,
                  child: Icon(
                    matched ? Icons.check_circle : Icons.close,
                    size: 16,
                    color: ink,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
