import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:e_medrese/presentation/features/tasks/student_tasks_section.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/presentation/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Biten bir dönemin puan sıralaması; dönem üstten seçilir.
class RankingPage extends ConsumerStatefulWidget {
  /// [medrese] sıralaması.
  const RankingPage({required this.medrese, super.key});

  /// Medrese.
  final Medrese medrese;

  @override
  ConsumerState<RankingPage> createState() => _RankingPageState();
}

class _RankingPageState extends ConsumerState<RankingPage> {
  /// Seçili dönem; `null` ise en yenisi.
  DateTime? _period;

  @override
  Widget build(BuildContext context) {
    final myId = ref.watch(sessionProvider).valueOrNull?.user.id;
    final scores = ref.watch(weeklyScoresProvider(widget.medrese.id));

    return Scaffold(
      appBar: AppBar(title: const Text('Haftalık sıralama')),
      body: switch (scores) {
        AsyncData(value: Ok(value: final all)) when all.isNotEmpty => () {
          // Sunucu en yeni dönem önce, dönem içinde puana göre sıralı verir.
          final periods = {for (final s in all) s.periodStart}.toList();
          final period = _period ?? periods.first;
          final ranked = all.where((s) => s.periodStart == period).toList();
          return Column(
            children: [
              SizedBox(
                height: 56,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    for (final p in periods)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(periodLabel(p)),
                          selected: p == period,
                          onSelected: (_) => setState(() => _period = p),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  children: [
                    _Podium(
                      medreseId: widget.medrese.id,
                      top: ranked.take(3).toList(),
                      myId: myId,
                    ),
                    const SizedBox(height: 16),
                    for (final (i, s) in ranked.indexed.skip(3))
                      _Row(
                        medreseId: widget.medrese.id,
                        place: i + 1,
                        score: s,
                        mine: s.studentId == myId,
                      ),
                  ],
                ),
              ),
            ],
          );
        }(),
        AsyncData(value: Ok()) => const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              'Henüz biten bir dönem yok. Sıralama ilk dönem bitince çıkar.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        AsyncData(value: Err(:final error)) => Center(
          child: Text(error.message),
        ),
        AsyncError(:final error) => Center(child: Text('$error')),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

String _name(WeeklyScore s, {required bool mine}) =>
    '${displayName(s.studentName)}${mine ? ' (sen)' : ''}';

/// İlk üç: ortada birinci, solda ikinci, sağda üçüncü. Bir ya da iki kişi
/// varsa yalnız onların kemeri çizilir.
class _Podium extends StatelessWidget {
  const _Podium({
    required this.medreseId,
    required this.top,
    required this.myId,
  });

  final String medreseId;
  final List<WeeklyScore> top;
  final String? myId;

  static const _medals = [
    Color(0xFFD9A441), // altın
    Color(0xFFA8A9AD), // gümüş
    Color(0xFFB87333), // bronz
  ];
  static const _heights = [104.0, 78.0, 60.0];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final i in [1, 0, 2])
          if (i < top.length)
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: MergeSemantics(
                  child: Semantics(
                    label: '${i + 1}. sıra',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Column(
                        children: [
                          MemberPhoto(
                            medreseId: medreseId,
                            userId: top[i].studentId,
                            name: top[i].studentName,
                            radius: i == 0 ? 36 : 28,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _name(top[i], mine: top[i].studentId == myId),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: top[i].studentId == myId
                                  ? colors.primary
                                  : null,
                            ),
                          ),
                          Text(
                            '${formatPoints(top[i].total)} puan',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            height: _heights[i],
                            width: double.infinity,
                            alignment: const Alignment(0, 0.3),
                            decoration: ShapeDecoration(
                              color: _medals[i],
                              shape: const ArchBorder(),
                            ),
                            child: ExcludeSemantics(
                              child: Text(
                                '${i + 1}',
                                textScaler: TextScaler.noScaling,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  color: const Color(0xFF2A1B00),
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
            ),
      ],
    );
  }
}

/// Dördüncüden sonrası; kendi satırı renkli.
class _Row extends StatelessWidget {
  const _Row({
    required this.medreseId,
    required this.place,
    required this.score,
    required this.mine,
  });

  final String medreseId;
  final int place;
  final WeeklyScore score;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: mine ? colors.primaryContainer : null,
      child: ListTile(
        textColor: mine ? colors.onPrimaryContainer : null,
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 32,
              child: Text('$place', style: theme.textTheme.titleMedium),
            ),
            MemberPhoto(
              medreseId: medreseId,
              userId: score.studentId,
              name: score.studentName,
            ),
          ],
        ),
        title: Text(_name(score, mine: mine)),
        trailing: Text(
          '${formatPoints(score.total)} puan',
          style: theme.textTheme.titleSmall,
        ),
      ),
    );
  }
}
