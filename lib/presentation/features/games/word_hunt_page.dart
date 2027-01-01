import 'dart:async';
import 'dart:math';

import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/domain/entities/game_play.dart';
import 'package:e_medrese/presentation/features/games/game_frame.dart';
import 'package:e_medrese/presentation/widgets/celebration.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _key = 'oyun.av';

String _time(int s) => s < 60 ? '$s sn' : '${s ~/ 60} dk ${s % 60} sn';

/// Kelime avı: harf tablosunda saklı kelimeler parmakla çizilerek bulunur.
/// İlk ve son harfe dokunmak da yeter.
class WordHuntPage extends ConsumerStatefulWidget {
  /// Sayfa.
  const WordHuntPage({this.random, super.key});

  /// Tablo; testte sabitlenir.
  final Random? random;

  @override
  ConsumerState<WordHuntPage> createState() => _WordHuntPageState();
}

class _WordHuntPageState extends ConsumerState<WordHuntPage> {
  late final Random _random = widget.random ?? Random();
  late final AppLifecycleListener _lifecycle;
  final _watch = Stopwatch();
  GamePhase _phase = GamePhase.intro;
  late WordHunt _hunt;
  int? _from;
  List<int> _selection = const [];
  String _status = '';
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    // Uygulama arkadayken süre işlemez.
    _lifecycle = AppLifecycleListener(
      onHide: _watch.stop,
      onShow: () {
        if (_phase == GamePhase.play) _watch.start();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _start() {
    _watch
      ..reset()
      ..start();
    setState(() {
      _hunt = WordHunt(_random);
      _from = null;
      _selection = const [];
      _status = 'Kelimenin üstünden parmağını geçir.';
      _phase = GamePhase.play;
    });
  }

  int _cell(Offset p, double side) {
    final n = _hunt.size;
    final step = side / n;
    return (p.dy ~/ step).clamp(0, n - 1) * n + (p.dx ~/ step).clamp(0, n - 1);
  }

  void _drag(int cell) => setState(() => _selection = _hunt.line(_from!, cell));

  /// İlk dokunuş başlangıcı, ikincisi sonu seçer.
  void _tap(int cell) {
    if (_from == null) {
      setState(() {
        _from = cell;
        _selection = [cell];
        _status = 'Şimdi kelimenin son harfine dokun.';
      });
      return;
    }
    _drag(cell);
    _check();
  }

  void _check() {
    final tried = _selection.length > 1;
    final hit = _hunt.select(_selection);
    if (tried) gameHaptic(right: hit != null);
    setState(() {
      _from = null;
      _selection = const [];
      if (hit != null) {
        _status = '${hit.$1}: ${hit.$2}';
      } else if (tried) {
        _status = 'Burada aranan kelime yok, bakmaya devam.';
      }
    });
    if (_hunt.done) _finish();
  }

  void _finish() {
    _watch.stop();
    setState(() {
      _seconds = max(1, _watch.elapsed.inSeconds);
      _phase = GamePhase.end;
    });
    if (saveRecord(ref, _key, _seconds, lower: true)) {
      unawaited(
        celebrate(
          context,
          title: 'Yeni rekor',
          message: '6 kelimeyi ${_time(_seconds)} içinde buldun.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = watchRecord(ref, _key);
    final record = best == null ? null : 'En hızlı turun: ${_time(best)}';
    return Scaffold(
      appBar: AppBar(title: const Text('Kelime avı')),
      body: switch (_phase) {
        GamePhase.intro => GameIntro(
          icon: Icons.search,
          color: Cini.erguvan,
          title: '6 kelime saklandı',
          text:
              'Kelimeler sağa, aşağı ya da çapraz yazılı. Parmağını üstünden '
              'geçir; buldukça anlamını okursun.',
          record: record,
          buttons: [
            FilledButton(onPressed: _start, child: const Text('Başla')),
          ],
        ),
        GamePhase.play => _play(context),
        GamePhase.end => GameEnd(
          title: 'Hepsini buldun',
          text: ['6 kelime, ${_time(_seconds)}.', _status].join('\n\n'),
          record: record,
          buttons: [
            FilledButton(onPressed: _start, child: const Text('Yeni tablo')),
          ],
        ),
      },
    );
  }

  Widget _play(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final n = _hunt.size;
    final found = _hunt.found.values.expand((l) => l).toSet();
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, box) {
          final side = min(box.maxWidth - 24, box.maxHeight * 0.62);
          return Column(
            children: [
              const SizedBox(height: 4),
              Center(
                child: GestureDetector(
                  // Sürükleme, parmağın ilk değdiği kareden başlasın.
                  dragStartBehavior: DragStartBehavior.down,
                  onTapUp: (d) => _tap(_cell(d.localPosition, side)),
                  onPanStart: (d) {
                    _from = _cell(d.localPosition, side);
                    _drag(_from!);
                  },
                  onPanUpdate: (d) => _drag(_cell(d.localPosition, side)),
                  onPanEnd: (_) => _check(),
                  child: SizedBox.square(
                    dimension: side,
                    child: Column(
                      children: [
                        for (var r = 0; r < n; r++)
                          Expanded(
                            child: Row(
                              children: [
                                for (var i = r * n; i < (r + 1) * n; i++)
                                  Expanded(
                                    child: _Cell(
                                      letter: _hunt.cells[i],
                                      picked: _selection.contains(i),
                                      found: found.contains(i),
                                      onTap: () => _tap(i),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final (w, _) in _hunt.words)
                          Chip(
                            avatar: _hunt.found.containsKey(w)
                                ? Icon(
                                    Icons.check,
                                    color: c.onPrimaryContainer,
                                    semanticLabel: 'Bulundu',
                                  )
                                : null,
                            backgroundColor: _hunt.found.containsKey(w)
                                ? c.primaryContainer
                                : null,
                            label: Text(w),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _status,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.letter,
    required this.picked,
    required this.found,
    required this.onTap,
  });

  final String letter;
  final bool picked;
  final bool found;

  /// Ekran okuyucuyla dokunma; parmak hareketini tablo dinler.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final (fill, ink) = picked
        ? (Cini.altin, Colors.black)
        : found
        ? (c.primaryContainer, c.onPrimaryContainer)
        : (c.surfaceContainerLow, c.onSurface);
    return Semantics(
      button: true,
      label: letter,
      selected: picked,
      onTap: onTap,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        margin: const EdgeInsets.all(1.5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          letter,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
        ),
      ),
    );
  }
}
