import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/domain/entities/live_game.dart';
import 'package:e_medrese/presentation/features/live/live_casus.dart';
import 'package:e_medrese/presentation/features/live/live_quiz.dart';
import 'package:e_medrese/presentation/features/live/live_sky.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Oyunun sonu. Sonuncunun adı hiçbir öğrenciye yazmaz; listeyi sunucu keser.
class LivePodium extends ConsumerWidget {
  /// Kürsü.
  const LivePodium({required this.gameId, required this.view, super.key});

  /// Oyun.
  final String gameId;

  /// Görünüm.
  final LiveView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final my = view.my;
    final hardest = view.hardest;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Text(
          'Oyun bitti',
          textAlign: TextAlign.center,
          style: text.headlineMedium,
        ),
        const SizedBox(height: 20),
        if (view.kind == LiveKind.casus)
          SpyScore(view: view)
        else if (view.kind == LiveKind.sonKandil)
          _Survivors(top: view.top)
        else if (view.top.isNotEmpty)
          _Steps(top: view.top),
        if (my != null) ...[
          const SizedBox(height: 24),
          Text('Senin sonucun', style: text.titleMedium),
          Text(
            view.kind == LiveKind.sonKandil
                ? '${my.correct} doğru'
                : '${my.score} puan, ${my.correct} doğru',
            style: text.titleLarge?.copyWith(color: Cini.alev),
          ),
        ],
        if (hardest != null) ...[
          const SizedBox(height: 24),
          Text('En çok zorlanılan', style: text.titleMedium),
          Text(
            'Soru ${hardest.n}: ${hardest.text} Doğru bilen: '
            '%${hardest.rightPercent}',
          ),
        ],
        if (view.players.isNotEmpty) ...[
          const SizedBox(height: 24),
          LivePlayerList(gameId: gameId, view: view),
        ],
      ],
    );
  }
}

/// Yarışma kürsüsü: önce üçüncü, en son birinci yükselir.
class _Steps extends StatelessWidget {
  const _Steps({required this.top});

  final List<LiveTop> top;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final i in const [1, 0, 2])
          if (i < top.length)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Rise(
                  delay: Duration(milliseconds: 200 + (2 - i) * 700),
                  child: MergeSemantics(
                    child: Column(
                      children: [
                        Kandil(lit: true, size: i == 0 ? 52 : 36),
                        const SizedBox(height: 6),
                        Text(
                          top[i].name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: text.titleMedium,
                        ),
                        FittedBox(child: Text('${top[i].score} puan')),
                        const SizedBox(height: 6),
                        Container(
                          height: const [130.0, 92.0, 64.0][i],
                          alignment: Alignment.topCenter,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const [
                              Cini.altin,
                              Cini.firuze,
                              Cini.mercan,
                            ][i],
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(AppRadius.field),
                            ),
                          ),
                          child: FittedBox(
                            child: Text(
                              '${i + 1}',
                              style: text.headlineMedium?.copyWith(
                                color: i == 0 ? Colors.black87 : Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

/// Son kandil: kazananlar yan yana, ardından en son elenenler.
class _Survivors extends StatelessWidget {
  const _Survivors({required this.top});

  final List<LiveTop> top;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final winners = top.where((t) => t.winner).toList();
    final others = top.where((t) => !t.winner).toList();
    return Column(
      children: [
        Text(
          winners.length > 1 ? 'Birlikte kazandılar' : 'Kandili sönmeyen',
          style: text.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 16,
          runSpacing: 16,
          children: [
            for (final (i, w) in winners.indexed)
              Rise(
                delay: Duration(milliseconds: 300 + i * 250),
                child: SizedBox(
                  width: 110,
                  child: Column(
                    children: [
                      const Kandil(lit: true, size: 56),
                      const SizedBox(height: 6),
                      Text(
                        w.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: text.titleMedium,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text('Ardından', style: text.titleMedium),
          for (final o in others)
            Text(o.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ],
    );
  }
}
