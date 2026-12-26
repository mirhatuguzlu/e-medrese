import 'dart:async';
import 'dart:math';

import 'package:e_medrese/core/constants/game_words.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/domain/entities/game_logic.dart';
import 'package:e_medrese/presentation/features/games/game_frame.dart';
import 'package:e_medrese/presentation/widgets/celebration.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _key = 'oyun.kelime';

/// Kelimeyi bul: ipucu okunur, karışık harflerden kelime kurulur. Pas geçince
/// tur biter.
class WordGamePage extends ConsumerStatefulWidget {
  /// Sayfa.
  const WordGamePage({this.random, super.key});

  /// Kelime seçimi; testte sabitlenir.
  final Random? random;

  @override
  ConsumerState<WordGamePage> createState() => _WordGamePageState();
}

class _WordGamePageState extends ConsumerState<WordGamePage> {
  late final Random _random = widget.random ?? Random();
  GamePhase _phase = GamePhase.intro;
  List<(String, String)> _pool = const [];
  late WordPuzzle _puzzle;

  /// Harf açtırmadan bulunan kelimeler.
  int _run = 0;
  bool _newRecord = false;

  void _start() {
    _pool = List.of(gameWords)..shuffle(_random);
    _run = 0;
    _newRecord = false;
    _phase = GamePhase.play;
    _ask();
  }

  void _ask() {
    final (word, clue) = _pool.removeLast();
    setState(() => _puzzle = WordPuzzle(word, clue, _random));
  }

  void _pick(int i) {
    setState(() => _puzzle.pick(i));
    _check();
  }

  void _hint() {
    setState(() => _puzzle.hint());
    _check();
  }

  void _check() {
    if (!_puzzle.full) return;
    gameHaptic(right: _puzzle.solved);
    if (!_puzzle.solved || _puzzle.hinted) return;
    setState(() => _run++);
    if (saveRecord(ref, _key, _run)) _newRecord = true;
  }

  void _end() {
    setState(() => _phase = GamePhase.end);
    if (_newRecord) {
      unawaited(
        celebrate(
          context,
          title: 'Yeni rekor',
          message: 'Harf açtırmadan $_run kelime buldun.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = watchRecord(ref, _key);
    final record = best == null ? null : 'En iyi turun: $best kelime';
    return Scaffold(
      appBar: AppBar(title: const Text('Kelimeyi bul')),
      body: switch (_phase) {
        GamePhase.intro => GameIntro(
          icon: Icons.abc,
          color: Cini.lacivert,
          title: 'Harfler karıştı',
          text:
              'İpucunu oku, harflere sırayla dokunup kelimeyi kur. '
              'Takılırsan bir harf açtırabilirsin; o kelime sayıya eklenmez. '
              'Pas geçince tur biter.',
          record: record,
          buttons: [
            FilledButton(onPressed: _start, child: const Text('Başla')),
          ],
        ),
        GamePhase.play => _play(context),
        GamePhase.end => GameEnd(
          title: _run == 0 ? 'Bir tur daha?' : '$_run kelime buldun',
          text: _puzzle.solved
              ? 'Bütün kelimeleri gördün, maşallah.'
              : 'Son kelime ${_puzzle.word} idi: ${_puzzle.clue}.',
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
    final p = _puzzle;
    final wrong = p.full && !p.solved;
    final (fill, ink, line) = p.solved
        ? (c.primaryContainer, c.onPrimaryContainer, c.primary)
        : wrong
        ? (c.errorContainer, c.onErrorContainer, c.error)
        : (c.surfaceContainerLow, c.onSurface, c.outline);
    return Column(
      children: [
        Expanded(
          child: ListView(
            key: ValueKey(p.word),
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Bu turda bulduğun: $_run',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: c.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Text(p.clue, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 28),
              Semantics(
                label: p.typed.isEmpty
                    ? '${p.word.length} harfli kelime'
                    : 'Yazılan: ${p.typed}',
                liveRegion: true,
                excludeSemantics: true,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < p.word.length; i++)
                      Flexible(
                        child: Container(
                          height: 52,
                          constraints: const BoxConstraints(maxWidth: 46),
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          padding: const EdgeInsets.all(4),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: fill,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: line,
                              width: i == p.picked.length ? 2 : 1,
                            ),
                          ),
                          child: FittedBox(
                            child: Text(
                              i < p.typed.length ? p.typed[i] : ' ',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (wrong)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    'Harfler tamam, sırası biraz farklı. Son harfi silip '
                    'yeniden dene.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
              if (!p.solved) ...[
                const SizedBox(height: 28),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final (i, letter) in p.tiles.indexed)
                      _LetterTile(
                        letter: letter,
                        used: p.picked.contains(i),
                        onTap: () => _pick(i),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _hint,
                        icon: const Icon(Icons.lightbulb_outline),
                        label: const Text('Harf aç'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: p.picked.isEmpty
                            ? null
                            : () => setState(p.undo),
                        icon: const Icon(Icons.backspace_outlined),
                        label: const Text('Harf sil'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
                  onPressed: _end,
                  child: const Text('Pas geç ve turu bitir'),
                ),
              ],
            ],
          ),
        ),
        if (p.solved)
          GameFeedback(
            right: true,
            title: p.hinted ? 'Kelime tamam' : 'Buldun',
            text: p.hinted
                ? 'Harf açtırdığın için sayıya eklenmedi, ama artık '
                      'biliyorsun.'
                : 'Harf açtırmadan bu turda $_run kelime.',
            button: _pool.isEmpty ? 'Sonucu gör' : 'Sıradaki kelime',
            onNext: _pool.isEmpty ? _end : _ask,
          ),
      ],
    );
  }
}

class _LetterTile extends StatelessWidget {
  const _LetterTile({
    required this.letter,
    required this.used,
    required this.onTap,
  });

  final String letter;
  final bool used;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 58,
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: Cini.lacivert,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.all(8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
        ),
      ),
      onPressed: used ? null : onTap,
      child: FittedBox(
        child: Text(
          letter,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
      ),
    ),
  );
}
