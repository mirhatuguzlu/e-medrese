import 'dart:async';
import 'dart:math';

import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/domain/entities/game_play.dart';
import 'package:e_medrese/presentation/features/games/game_frame.dart';
import 'package:e_medrese/presentation/widgets/celebration.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _key = 'oyun.kandil';

/// Kandil uçur: gökyüzüne yükselen kandillerden adı söylenen harfi taşıyanlar
/// yakalanır; harf değiştikçe hızlanır.
class LanternGamePage extends ConsumerStatefulWidget {
  /// Sayfa.
  const LanternGamePage({this.random, super.key});

  /// Kandillerin sırası; testte sabitlenir.
  final Random? random;

  @override
  ConsumerState<LanternGamePage> createState() => _LanternGamePageState();
}

class _LanternGamePageState extends ConsumerState<LanternGamePage>
    with SingleTickerProviderStateMixin {
  late final Random _random = widget.random ?? Random();
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  GamePhase _phase = GamePhase.intro;
  late LanternSky _sky;
  String _note = '';
  bool _newRecord = false;

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _start() {
    setState(() {
      _sky = LanternSky(_random);
      _note = '';
      _newRecord = false;
      _phase = GamePhase.play;
    });
    _last = Duration.zero;
    unawaited(_ticker.start());
  }

  void _tick(Duration now) {
    // Uygulama arkadan dönünce geçen süre bir anda işlemesin.
    final dt = min((now - _last).inMicroseconds / 1e6, 0.05);
    _last = now;
    final target = _sky.target.name;
    if (_sky.tick(dt)) {
      gameHaptic(right: false);
      _note = 'Bir $target kandili kaçtı.';
    }
    setState(() {});
    if (_sky.over) _finish();
  }

  void _tap(SkyLantern l) {
    if (_sky.over) return;
    final target = _sky.target;
    final right = _sky.tap(l);
    gameHaptic(right: right);
    setState(() {
      _note = right ? '' : 'O harf ${l.letter.name}, aranan ${target.name}.';
    });
    if (right && saveRecord(ref, _key, _sky.score)) _newRecord = true;
    if (_sky.over) _finish();
  }

  void _finish() {
    _ticker.stop();
    setState(() => _phase = GamePhase.end);
    if (_newRecord) {
      unawaited(
        celebrate(
          context,
          title: 'Yeni rekor',
          message: '${_sky.score} kandil yakaladın.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final best = watchRecord(ref, _key);
    final record = best == null ? null : 'En iyi turun: $best kandil';
    return Scaffold(
      appBar: AppBar(title: const Text('Kandil uçur')),
      body: switch (_phase) {
        GamePhase.intro => GameIntro(
          icon: Icons.light_mode,
          color: Cini.lacivert,
          title: 'Harfi kaçırmadan yakala',
          text:
              'Kandiller gökyüzüne yükselirken adı söylenen harfe dokun. '
              'Beş kandilde bir harf değişir ve hızlanır. Yanlış dokunuş ya '
              'da kaçan kandil bir can götürür, 3 canın var.',
          record: record,
          buttons: [
            FilledButton(onPressed: _start, child: const Text('Başla')),
          ],
        ),
        GamePhase.play => _play(context),
        GamePhase.end => GameEnd(
          title: '${_sky.score} kandil',
          text: [
            if (_note.isNotEmpty) _note,
            _sky.level == 0
                ? 'Bir dahaki tura ilk harfi geçebilirsin.'
                : '${_sky.level} harf geçtin.',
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
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Row(
              children: [
                Semantics(
                  label: '${_sky.lives} can',
                  child: Row(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Kandil(lit: i < _sky.lives, size: 22),
                    ],
                  ),
                ),
                Expanded(
                  child: Text(
                    _sky.target.name,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium,
                  ),
                ),
                Semantics(
                  label: '${_sky.score} kandil yakalandı',
                  excludeSemantics: true,
                  child: SizedBox(
                    width: 66,
                    child: Text(
                      '${_sky.score}',
                      textAlign: TextAlign.end,
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ClipRect(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF0A1530), Color(0xFF3A3F7A)],
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final lane = box.maxWidth / LanternSky.lanes;
                    final w = min(lane - 10, 84).toDouble();
                    final h = w * 1.2;
                    return Stack(
                      children: [
                        const Positioned.fill(
                          child: CustomPaint(painter: _Stars()),
                        ),
                        for (final l in _sky.sky)
                          Positioned(
                            key: ValueKey(l.id),
                            left: lane * l.lane + (lane - w) / 2,
                            top: box.maxHeight - l.y * (box.maxHeight + h),
                            width: w,
                            height: h,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapDown: (_) => _tap(l),
                              child: _Lantern(l.letter.char),
                            ),
                          ),
                        if (_sky.announce > 0)
                          Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 120,
                                  height: 144,
                                  child: _Lantern(_sky.target.char),
                                ),
                                const SizedBox(height: 16),
                                Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    '${_sky.target.name} harfini yakala',
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 12,
                          child: IgnorePointer(
                            child: Text(
                              _note,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: Cini.alev,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Üstünde harf yazan kâğıt kandil.
class _Lantern extends StatelessWidget {
  const _Lantern(this.letter);

  final String letter;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Cini.altin, Color(0xFFFFEDBE)],
      ),
      borderRadius: BorderRadius.vertical(
        top: Radius.elliptical(44, 36),
        bottom: Radius.circular(14),
      ),
      boxShadow: [BoxShadow(color: Color(0x80FFD77A), blurRadius: 18)],
    ),
    child: FittedBox(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
        child: Text(
          letter,
          textDirection: TextDirection.rtl,
          locale: const Locale('ar'),
          textScaler: TextScaler.noScaling,
          style: const TextStyle(
            fontSize: 44,
            height: 1.5,
            color: Color(0xFF3A2400),
          ),
        ),
      ),
    ),
  );
}

class _Stars extends CustomPainter {
  const _Stars();

  @override
  void paint(Canvas canvas, Size s) {
    // Sabit tohum: yıldızlar yerinde durur.
    final random = Random(7);
    final paint = Paint()..color = Colors.white54;
    for (var i = 0; i < 40; i++) {
      canvas.drawCircle(
        Offset(random.nextDouble() * s.width, random.nextDouble() * s.height),
        0.6 + random.nextDouble(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Stars old) => false;
}
