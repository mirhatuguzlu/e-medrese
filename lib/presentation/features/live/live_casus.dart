import 'dart:math';

import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/domain/entities/live_game.dart';
import 'package:e_medrese/presentation/features/games/game_frame.dart';
import 'package:e_medrese/presentation/features/live/live_controller.dart';
import 'package:e_medrese/presentation/features/live/live_lobby.dart';
import 'package:e_medrese/presentation/features/live/live_sky.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Casus'un gizli karttan sonuca adımları. Konuşma odada, yüz yüzedir.
class LiveCasus extends ConsumerWidget {
  /// Tur.
  const LiveCasus({required this.gameId, required this.view, super.key});

  /// Oyun.
  final String gameId;

  /// Görünüm.
  final LiveView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final manages = view.isHost && !view.plays;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Row(
            children: [
              Expanded(child: Text(_title, style: text.headlineSmall)),
              if (!view.held)
                LiveClock(
                  gameId: gameId,
                  builder: (_, left) =>
                      LiveTimer(remaining: left, total: view.phaseSeconds),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            children: [
              if (view.phase == LivePhase.result)
                _Result(view: view)
              else if (view.waiting)
                Text(
                  'Bu tur sen gelmeden başladı. Sonraki turda sen de varsın.',
                  style: text.bodyLarge,
                )
              else if (!manages)
                ..._play(context, ref),
              if (view.phase == LivePhase.clue) ...[
                const SizedBox(height: 20),
                _Speakers(view: view),
              ],
              if (manages) ...[
                if (view.phase != LivePhase.result) ...[
                  const SizedBox(height: 8),
                  Text('Casus: ${view.spyName}', style: text.titleLarge),
                  Text('Kelime: ${view.word}', style: text.titleLarge),
                ],
                if (view.votes.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text('Oylar', style: text.titleMedium),
                  for (final v in view.votes)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('${v.voter}: ${v.target}'),
                    ),
                ],
              ],
              if (view.players.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text('Oyuncular', style: text.titleMedium),
                for (final p in view.players)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (p.id != view.me)
                        KickButton(gameId: gameId, player: p),
                    ],
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  bool get _myTurn =>
      view.phase == LivePhase.clue &&
      view.speaker > 0 &&
      view.speakers[view.speaker - 1].id == view.me;

  String get _title => switch (view.phase) {
    LivePhase.secret => 'Gizli kart',
    LivePhase.clue =>
      _myTurn
          ? 'Sıra sende'
          : 'Konuşan: ${view.speakers[view.speaker - 1].name}',
    LivePhase.discuss => 'Casus kim?',
    LivePhase.vote => 'Oylama',
    LivePhase.guess => 'Son şans',
    _ => 'Turun sonucu',
  };

  List<Widget> _play(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final sending = ref.watch(liveControllerProvider(gameId)).sending;
    final picked = sending ?? view.myChoice;

    Widget choice(String value, String label) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        selected: value == picked,
        child: Opacity(
          opacity: picked != null && value != picked ? 0.45 : 1,
          child: ChoiceTile(
            onTap: picked != null
                ? null
                : () => liveAct(context, ref, gameId, (g) => g.answer(value)),
            child: Text(label),
          ),
        ),
      ),
    );

    return switch (view.phase) {
      LivePhase.secret || LivePhase.clue => [
        if (_myTurn) ...[
          Text(
            'Kelimeyi ele vermeden tek kelimelik bir ipucu söyle.',
            style: text.bodyLarge,
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => liveAct(context, ref, gameId, (g) => g.skip()),
            child: const Text('Söyledim'),
          ),
          const SizedBox(height: 16),
        ],
        SecretCard(view: view),
        const SizedBox(height: 16),
        Text(
          "Yalan yok. Sorulursa 'ipucum bu kadar' de.",
          textAlign: TextAlign.center,
          style: text.titleMedium,
        ),
        if (view.phase == LivePhase.secret &&
            view.speakers.every((s) => s.id != view.me))
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
              'Bu tur konuşmuyorsun. Dinle, sonra oyunu ver.',
              textAlign: TextAlign.center,
            ),
          ),
      ],
      LivePhase.discuss => [
        Text(
          'İpuçlarını konuşun. Kimin kelimeyi bilmediğini düşünüyorsunuz?',
          style: text.bodyLarge,
        ),
      ],
      LivePhase.vote => [
        Text('Sence casus kim?', style: text.bodyLarge),
        const SizedBox(height: 12),
        for (final s in view.speakers)
          if (s.id != view.me) choice(s.id, s.name),
        if (picked != null)
          Semantics(
            liveRegion: true,
            child: Text(
              view.myChoice == null ? 'Gönderiliyor…' : 'Oyun alındı',
              style: text.titleMedium,
            ),
          ),
      ],
      LivePhase.guess when view.iAmSpy => [
        Text(
          'Yakalandın! Kelimeyi bilirsen tur yine senin.',
          style: text.bodyLarge,
        ),
        const SizedBox(height: 12),
        for (final w in view.guessOptions) choice(w, w),
      ],
      _ => [
        Text(
          'Casus yakalandı. Kelimeyi bulmak için son şansını kullanıyor.',
          style: text.bodyLarge,
        ),
      ],
    };
  }
}

/// Basılı tutunca dönen gizli kart. Ekran okuyucu açıkken basılı tutmak zor
/// olduğu için dokununca açılıp kapanır.
class SecretCard extends StatefulWidget {
  /// Kart.
  const SecretCard({required this.view, super.key});

  /// Görünüm.
  final LiveView view;

  @override
  State<SecretCard> createState() => _SecretCardState();
}

class _SecretCardState extends State<SecretCard> {
  bool _shown = false;

  void _show({required bool on}) => setState(() => _shown = on);

  @override
  Widget build(BuildContext context) {
    final card = TweenAnimationBuilder<double>(
      tween: Tween(end: _shown ? 1 : 0),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 260),
      builder: (context, t, _) {
        final face = t > 0.5;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(pi * (face ? t - 1 : t)),
          child: _CardBody(
            color: face ? Cini.altin : Cini.lacivert,
            children: face ? _front(context) : _back(context),
          ),
        );
      },
    );
    if (MediaQuery.accessibleNavigationOf(context)) {
      return Semantics(
        button: true,
        child: GestureDetector(
          onTap: () => _show(on: !_shown),
          child: card,
        ),
      );
    }
    return Listener(
      onPointerDown: (_) => _show(on: true),
      onPointerUp: (_) => _show(on: false),
      onPointerCancel: (_) => _show(on: false),
      child: card,
    );
  }

  List<Widget> _back(BuildContext context) => [
    const Icon(Icons.fingerprint, size: 48, color: Colors.white),
    const SizedBox(height: 8),
    Text(
      MediaQuery.accessibleNavigationOf(context)
          ? 'Kartı açmak için dokun'
          : 'Görmek için basılı tut',
      textAlign: TextAlign.center,
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
    ),
  ];

  List<Widget> _front(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return [
      Text(
        widget.view.iAmSpy ? 'Casus sensin' : widget.view.word ?? '',
        textAlign: TextAlign.center,
        style: text.headlineMedium?.copyWith(color: Colors.black87),
      ),
      const SizedBox(height: 6),
      Text(
        'Konu: ${widget.view.topic}',
        textAlign: TextAlign.center,
        style: text.titleMedium?.copyWith(color: Colors.black87),
      ),
    ];
  }
}

class _CardBody extends StatelessWidget {
  const _CardBody({required this.color, required this.children});

  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 180),
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(AppRadius.panel),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: children,
    ),
  );
}

/// Konuşma sırası; konuşan vurgulanır, konuşmuş olan işaretlenir.
class _Speakers extends StatelessWidget {
  const _Speakers({required this.view});

  final LiveView view;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, s) in view.speakers.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                if (i + 1 == view.speaker)
                  const Icon(
                    Icons.campaign,
                    color: Cini.alev,
                    semanticLabel: 'Konuşuyor',
                  )
                else
                  Icon(
                    i + 1 < view.speaker ? Icons.check : Icons.more_horiz,
                    semanticLabel: i + 1 < view.speaker
                        ? 'Söyledi'
                        : 'Bekliyor',
                  ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: i + 1 == view.speaker ? text.titleMedium : null,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.view});

  final LiveView view;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final card = _CardBody(
      color: Cini.altin,
      children: [
        const Text('Casus', style: TextStyle(color: Colors.black87)),
        Text(
          view.spyName ?? '',
          textAlign: TextAlign.center,
          style: text.headlineMedium?.copyWith(color: Colors.black87),
        ),
        const SizedBox(height: 6),
        Text(
          'Kelime: ${view.word}',
          textAlign: TextAlign.center,
          style: text.titleMedium?.copyWith(color: Colors.black87),
        ),
      ],
    );
    return Column(
      children: [
        if (MediaQuery.disableAnimationsOf(context))
          card
        else
          card.animate().flipH(
            delay: 300.ms,
            duration: 600.ms,
            curve: Curves.easeOutBack,
          ),
        const SizedBox(height: 20),
        Semantics(
          liveRegion: true,
          child: Text(
            switch (view.outcome) {
              'sinif' => 'Tur sınıfın!',
              'casus' => 'Tur casusun!',
              _ => 'Tur iptal, kimseye yazılmadı.',
            },
            textAlign: TextAlign.center,
            style: text.headlineSmall?.copyWith(color: Cini.alev),
          ),
        ),
        const SizedBox(height: 8),
        SpyScore(view: view),
      ],
    );
  }
}

/// Sınıfın ve casusların kazandığı turlar.
class SpyScore extends StatelessWidget {
  /// Skor.
  const SpyScore({required this.view, super.key});

  /// Görünüm.
  final LiveView view;

  @override
  Widget build(BuildContext context) => Text(
    'Sınıf ${view.classWins}, casuslar ${view.spyWins}',
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.titleLarge,
  );
}
