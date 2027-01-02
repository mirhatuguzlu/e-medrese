import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/domain/entities/live_game.dart';
import 'package:e_medrese/presentation/features/games/game_frame.dart';
import 'package:e_medrese/presentation/features/live/live_controller.dart';
import 'package:e_medrese/presentation/features/live/live_lobby.dart';
import 'package:e_medrese/presentation/features/live/live_sky.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Canlı yarışma ve Son kandil'in soru ve açıklama adımı.
class LiveQuiz extends ConsumerWidget {
  /// Soru.
  const LiveQuiz({required this.gameId, required this.view, super.key});

  /// Oyun.
  final String gameId;

  /// Görünüm.
  final LiveView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(liveControllerProvider(gameId), (old, now) {
      final v = now.view;
      if (v != null &&
          v.plays &&
          old?.view?.phase == LivePhase.question &&
          v.phase == LivePhase.reveal) {
        gameHaptic(right: v.myChoice == v.answer);
      }
    });
    final text = Theme.of(context).textTheme;
    final open = view.phase == LivePhase.reveal;
    final picked =
        ref.watch(liveControllerProvider(gameId)).sending ?? view.myChoice;
    final right = open && picked == view.answer;

    Widget choice(String o) {
      final tile = ChoiceTile(
        onTap: open || picked != null || !view.plays
            ? null
            : () => liveAct(context, ref, gameId, (g) => g.answer(o)),
        mark: !open
            ? ChoiceMark.none
            : o == view.answer
            ? ChoiceMark.right
            : ChoiceMark.wrong,
        child: Text(o),
      );
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Semantics(
          selected: o == picked,
          child: open && o == view.answer && right
              ? LightBurst(child: tile)
              : Opacity(
                  opacity: !open && picked != null && o != picked ? 0.45 : 1,
                  child: tile,
                ),
        ),
      );
    }

    return Column(
      children: [
        _Header(gameId: gameId, view: view),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            children: [
              Text(view.question ?? '', style: text.headlineSmall),
              const SizedBox(height: 16),
              // Açıklamada yalnız doğru şık ile seçilen yanlış kalır.
              for (final o in view.options)
                if (!open || o == view.answer || o == picked) choice(o),
              if (!open && picked != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    view.myChoice == null ? 'Gönderiliyor…' : 'Cevabın alındı',
                    style: text.titleMedium,
                  ),
                ),
              if (open) _Answer(view: view, picked: picked, right: right),
              if (!open && (view.my?.out ?? false))
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Kandillerin söndü. Doğru cevapların kalanlara destek '
                    'oluyor.',
                  ),
                ),
              if (view.top.isNotEmpty) ...[
                const SizedBox(height: 16),
                for (final (i, t) in view.top.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${i + 1}. ${t.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleMedium,
                          ),
                        ),
                        Text('${t.score}', style: text.titleMedium),
                      ],
                    ),
                  ),
              ],
              if (view.players.isNotEmpty) ...[
                const SizedBox(height: 16),
                LivePlayerList(gameId: gameId, view: view),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Üst satır: kandiller ya da puan, ayakta kalan ve sayaç.
class _Header extends StatelessWidget {
  const _Header({required this.gameId, required this.view});

  final String gameId;
  final LiveView view;

  @override
  Widget build(BuildContext context) {
    final my = view.my;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (my != null && view.kind == LiveKind.sonKandil)
                  LiveLights(lights: my.lights)
                else if (my != null)
                  Text('${my.score} puan', style: text.titleLarge),
                if (view.standing != null)
                  Text('${view.standing} kişi ayakta', style: text.titleMedium),
                if (view.held) const Text('Hoca anlatıyor'),
              ],
            ),
          ),
          if (!view.held)
            LiveClock(
              gameId: gameId,
              builder: (_, left) =>
                  LiveTimer(remaining: left, total: view.phaseSeconds),
            ),
        ],
      ),
    );
  }
}

/// Üç kandil; biri sönünce üstünden duman çıkar.
class LiveLights extends StatefulWidget {
  /// Kandiller.
  const LiveLights({required this.lights, super.key});

  /// Yanan kandil sayısı.
  final int lights;

  @override
  State<LiveLights> createState() => _LiveLightsState();
}

class _LiveLightsState extends State<LiveLights> {
  /// Az önce sönen kandil.
  int? _smoking;

  @override
  void didUpdateWidget(LiveLights old) {
    super.didUpdateWidget(old);
    if (widget.lights < old.lights) _smoking = widget.lights;
    if (widget.lights > old.lights) _smoking = null;
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: '3 kandilden ${widget.lights} yanık',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.only(right: 10, top: 12),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Kandil(lit: i < widget.lights, size: 30, color: Colors.white54),
                if (i == _smoking && !MediaQuery.disableAnimationsOf(context))
                  Positioned.fill(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 1800),
                      builder: (_, t, _) => CustomPaint(painter: _Smoke(t)),
                    ),
                  ),
              ],
            ),
          ),
      ],
    ),
  );
}

class _Smoke extends CustomPainter {
  _Smoke(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 5; i++) {
      final age = (t * 1.6 - i * 0.14).clamp(0.0, 1.0);
      if (age == 0 || age == 1) continue;
      final sway = (i.isEven ? 1 : -1) * 6 * age;
      canvas.drawCircle(
        Offset(size.width / 2 + sway, size.height * 0.5 - 38 * age),
        3 + 7 * age,
        Paint()..color = Colors.white.withValues(alpha: 0.35 * (1 - age)),
      );
    }
  }

  @override
  bool shouldRepaint(_Smoke old) => old.t != t;
}

/// Sonuç, neden ve sınıfın durumu.
class _Answer extends StatelessWidget {
  const _Answer({
    required this.view,
    required this.picked,
    required this.right,
  });

  final LiveView view;
  final String? picked;
  final bool right;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (view.plays)
          Semantics(
            liveRegion: true,
            child: Text(
              right
                  ? 'Bildin!'
                  : picked == null
                  ? 'Süre doldu'
                  : 'Bu sefer olmadı',
              style: text.titleLarge?.copyWith(color: Cini.alev),
            ),
          ),
        const SizedBox(height: 4),
        Text(view.why ?? '', style: text.bodyLarge),
        const SizedBox(height: 8),
        Text('Doğru bilen: %${view.rightPercent ?? 0}'),
        if (view.supportGiven)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Elenenlerin desteğiyle tek kandili kalanların bir kandili '
              'yeniden yandı.',
            ),
          ),
      ],
    );
  }
}

/// Hocanın gördüğü liste: kim cevapladı, doğru mu, kaç saniyede.
class LivePlayerList extends StatelessWidget {
  /// Liste.
  const LivePlayerList({required this.gameId, required this.view, super.key});

  /// Oyun.
  final String gameId;

  /// Hocanın görünümü.
  final LiveView view;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final answered = view.players.where((p) => p.answered).length;
    final done = view.phase == LivePhase.podium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          done ? 'Bütün oyuncular' : '$answered/${view.players.length} cevap',
          style: text.titleMedium,
        ),
        const SizedBox(height: 8),
        for (final p in view.players)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                if (!done) ...[
                  switch (p.correct) {
                    true => const Icon(
                      Icons.check_circle,
                      color: Color(0xFF85D6B4),
                      semanticLabel: 'Doğru',
                    ),
                    false => const Icon(
                      Icons.cancel,
                      color: Color(0xFFF2A593),
                      semanticLabel: 'Yanlış',
                    ),
                    null => const Icon(
                      Icons.more_horiz,
                      semanticLabel: 'Cevap yok',
                    ),
                  },
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (!done && p.ms != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    '${(p.ms! / 1000).toStringAsFixed(1).replaceAll('.', ',')}'
                    ' sn',
                  ),
                ],
                const SizedBox(width: 12),
                if (view.kind == LiveKind.sonKandil) ...[
                  const Icon(
                    Icons.local_fire_department,
                    size: 18,
                    color: Cini.alev,
                    semanticLabel: 'Kandil',
                  ),
                  Text('${p.lights}'),
                ] else
                  Text('${p.score}', style: text.titleSmall),
                if (!done && p.id != view.me)
                  KickButton(gameId: gameId, player: p),
              ],
            ),
          ),
      ],
    );
  }
}
