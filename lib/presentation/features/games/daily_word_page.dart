import 'dart:async';

import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/core/utils/format.dart';
import 'package:e_medrese/data/repositories/local_store.dart';
import 'package:e_medrese/domain/entities/game_play.dart';
import 'package:e_medrese/presentation/features/games/game_frame.dart';
import 'package:e_medrese/presentation/widgets/celebration.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _key = 'oyun.gunun';
const _runKey = 'oyun.gunun.seri';
const _rows = ['ERTYUIOPĞÜ', 'ASDFGHJKLŞİ', 'ZCVBNMÖÇ'];

/// Günün kelimesi: o gün herkese aynı beş harfli kelime, 6 tahmin.
class DailyWordPage extends ConsumerStatefulWidget {
  /// Sayfa.
  const DailyWordPage({this.today, super.key});

  /// Gün; testte sabitlenir.
  final DateTime? today;

  @override
  ConsumerState<DailyWordPage> createState() => _DailyWordPageState();
}

class _DailyWordPageState extends ConsumerState<DailyWordPage> {
  late final AppLifecycleListener _lifecycle;
  late int _day;
  late String _word;
  late String _clue;
  final _guesses = <String>[];
  String _typed = '';

  LocalStore get _store => ref.read(localStoreProvider);
  bool get _won => _guesses.lastOrNull == _word;
  bool get _over => _won || _guesses.length == dailyTries;

  int get _today => dayNumber(widget.today ?? DateTime.now());

  @override
  void initState() {
    super.initState();
    _load();
    // Yarım kelime gece yarısı geçse de biter; biten kelimenin yerine
    // ertesi gün yenisi gelir.
    _lifecycle = AppLifecycleListener(
      onShow: () {
        if (_over && _today != _day) setState(_load);
      },
    );
    // Tahminler ve klavye yan dönmüş ekrana sığmaz.
    unawaited(
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(SystemChrome.setPreferredOrientations([]));
    super.dispose();
  }

  void _load() {
    _day = _today;
    final (word, clue) = dailyWord(_day);
    _word = upperTr(word);
    _clue = clue;
    _typed = '';
    _guesses.clear();
    if (_store.read(_key) case {
      'gun': final int day,
      'tahmin': final List<dynamic> g,
    } when day == _day) {
      _guesses.addAll(g.cast<String>());
    }
  }

  /// Süren seri: son bilinen gün ve art arda gün sayısı.
  (int?, int) get _run => switch (_store.read(_runKey)) {
    {'gun': final int day, 'seri': final int run} => (day, run),
    _ => (null, 0),
  };

  void _type(String letter) {
    if (_typed.length < dailyLength) setState(() => _typed += letter);
  }

  void _guess() {
    // Aynı karede ikinci dokunuş boş tahmin yazmasın.
    if (_over || _typed.length != dailyLength) return;
    final (lastDay, run) = _run;
    setState(() {
      _guesses.add(_typed);
      _typed = '';
    });
    unawaited(_store.write(_key, {'gun': _day, 'tahmin': _guesses}));
    gameHaptic(right: _won);
    if (!_won) return;
    final next = nextDailyRun(lastDay: lastDay, run: run, day: _day);
    unawaited(_store.write(_runKey, {'gun': _day, 'seri': next}));
    unawaited(
      celebrate(
        context,
        title: 'Kelimeyi buldun',
        message: next > 1
            ? '$next gündür günün kelimesini biliyorsun.'
            : '${_guesses.length}. tahminde bildin. Yarın yenisi geliyor.',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (lastDay, run) = _run;
    final alive = lastDay != null && lastDay >= _day - 1;
    // Harfin o ana kadarki en iyi durumu klavyede görünür.
    final keys = <String, LetterMark>{};
    for (final g in _guesses) {
      for (final (i, m) in markGuess(g, _word).indexed) {
        final old = keys[g[i]];
        if (old == null || m.index > old.index) keys[g[i]] = m;
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Günün kelimesi')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Text(
                _over && !_won
                    ? 'Bugünkü kelime buydu'
                    : _guesses.length >= 3 && !_over
                    ? 'İpucu: $_clue'
                    : alive
                    ? '$run günlük serin var'
                    : _guesses.isEmpty
                    ? 'Beş harfli bir kelime tahmin et. Yeşil harf yerinde, '
                          'sarı harf başka yerde.'
                    : '${dailyTries - _guesses.length} hakkın kaldı',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ),
            Expanded(
              child: FittedBox(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      for (var r = 0; r < dailyTries; r++)
                        _GuessRow(
                          text: r < _guesses.length
                              ? _guesses[r]
                              : r == _guesses.length
                              ? _typed
                              : '',
                          marks: r < _guesses.length
                              ? markGuess(_guesses[r], _word)
                              : null,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (_over)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Semantics(
                  liveRegion: true,
                  child: Column(
                    children: [
                      Text(_word, style: theme.textTheme.headlineMedium),
                      const SizedBox(height: 6),
                      Text(
                        _clue,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _won
                            ? 'Yarın yeni bir kelime var.'
                            : 'Bu kelimeyi artık biliyorsun. Yarın yenisi var.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 6, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final row in _rows)
                      Row(
                        children: [
                          for (final l in row.split(''))
                            Expanded(
                              child: _Key(
                                mark: keys[l],
                                label: keys[l] == null
                                    ? l
                                    : '$l, ${keys[l]!.label}',
                                onTap: () => _type(l),
                                child: Text(l),
                              ),
                            ),
                          if (row == _rows.last)
                            Expanded(
                              flex: 2,
                              child: _Key(
                                label: 'Son harfi sil',
                                onTap: () => setState(() {
                                  if (_typed.isEmpty) return;
                                  _typed = _typed.substring(
                                    0,
                                    _typed.length - 1,
                                  );
                                }),
                                child: const Icon(Icons.backspace_outlined),
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: FilledButton(
                        onPressed: _typed.length == dailyLength ? _guess : null,
                        child: const Text('Tahmin et'),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

(Color, Color) _colors(ColorScheme c, LetterMark? mark) => switch (mark) {
  LetterMark.right => (Cini.zumrut, Colors.white),
  LetterMark.present => (Cini.altin, Colors.black),
  LetterMark.absent => (c.surfaceContainerHighest, c.onSurfaceVariant),
  null => (c.surfaceContainerLow, c.onSurface),
};

class _GuessRow extends StatelessWidget {
  const _GuessRow({required this.text, required this.marks});

  final String text;
  final List<LetterMark>? marks;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: marks == null
          ? (text.isEmpty ? 'Boş satır' : 'Yazılan: $text')
          : [
              for (final (i, m) in marks!.indexed) '${text[i]} ${m.label}',
            ].join(', '),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < dailyLength; i++)
            AnimatedContainer(
              // Harfler soldan sağa sırayla renklenir.
              duration: still
                  ? Duration.zero
                  : Duration(milliseconds: marks == null ? 0 : 200 + 180 * i),
              width: 52,
              height: 52,
              margin: const EdgeInsets.all(3),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _colors(c, marks?[i]).$1,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: marks == null && i < text.length
                      ? c.primary
                      : c.outlineVariant,
                  width: marks == null && i < text.length ? 2 : 1,
                ),
              ),
              child: Text(
                i < text.length ? text[i] : '',
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: _colors(c, marks?[i]).$2,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    required this.label,
    required this.onTap,
    required this.child,
    this.mark,
  });

  final String label;
  final VoidCallback onTap;
  final Widget child;
  final LetterMark? mark;

  @override
  Widget build(BuildContext context) {
    final (fill, ink) = _colors(Theme.of(context).colorScheme, mark);
    return Semantics(
      label: label,
      button: true,
      excludeSemantics: true,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: fill,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onTap,
            child: SizedBox(
              height: 50,
              child: Center(
                child: IconTheme(
                  data: IconThemeData(color: ink),
                  child: DefaultTextStyle.merge(
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: ink,
                      // Silik harf renk dışında da ayrılsın.
                      decoration: mark == LetterMark.absent
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                    child: FittedBox(child: child),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
