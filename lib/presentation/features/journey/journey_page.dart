import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/journey_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/journey.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Öğrencinin yolculuğu: ışık serisi, sıradaki rozet, toplamlar ve rozetler.
class JourneyPage extends ConsumerWidget {
  /// Sayfa.
  const JourneyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = (
      ref.watch(myEntriesProvider),
      ref.watch(taskDefinitionsProvider),
    );
    Future<void> refresh() {
      ref.invalidate(taskDefinitionsProvider);
      return ref.refresh(myEntriesProvider.future);
    }

    Widget failed(String message) => Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: refresh,
              child: const Text('Tekrar dene'),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Yolculuğun')),
      body: switch (data) {
        (
          AsyncData(value: Ok(value: final entries)),
          AsyncData(value: Ok(value: final tasks)),
        ) =>
          RefreshIndicator(
            onRefresh: refresh,
            child: _Body(
              journey: Journey(
                entries,
                ref.watch(todayProvider),
                weekly: {
                  for (final t in tasks)
                    if (t.kind == TaskKind.weekly) t.id,
                },
              ),
              today: ref.watch(todayProvider),
              reading: [
                for (final t in tasks)
                  if (t.kind == TaskKind.pages) t,
              ],
            ),
          ),
        (AsyncData(value: Err(:final error)), _) ||
        (_, AsyncData(value: Err(:final error))) => failed(error.message),
        (AsyncError(:final error), _) ||
        (_, AsyncError(:final error)) => failed('$error'),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

Color _color(BadgeMeasure m) => switch (m) {
  BadgeMeasure.vakit => Cini.zumrut,
  BadgeMeasure.streak => Cini.mercan,
  BadgeMeasure.fullDay => Cini.lacivert,
  BadgeMeasure.cuz => Cini.firuze,
  BadgeMeasure.risale => Cini.zeytin,
  BadgeMeasure.kitap => Cini.erguvan,
};

IconData _icon(BadgeMeasure m) => switch (m) {
  BadgeMeasure.vakit => Icons.access_time_filled,
  BadgeMeasure.streak => Icons.local_fire_department,
  BadgeMeasure.fullDay => Icons.wb_twilight,
  BadgeMeasure.cuz => Icons.auto_stories,
  BadgeMeasure.risale => Icons.menu_book,
  BadgeMeasure.kitap => Icons.library_books,
};

class _Body extends StatelessWidget {
  const _Body({
    required this.journey,
    required this.today,
    required this.reading,
  });

  final Journey journey;
  final DateTime today;
  final List<TaskDefinition> reading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final j = journey;
    final next = j.next;
    final earned = JourneyBadge.values.where((b) => b.earned(j)).toList();
    final waiting = JourneyBadge.values
        .where((b) => !b.earned(j) && b != next)
        .toList();
    final facts = [
      if (j.total('namaz') > 0)
        ('Kıldığın vakit', '${formatPoints(j.total('namaz'))} vakit'),
      if (j.fullDays > 0) ('Beş vakti tamam günler', '${j.fullDays} gün'),
      for (final t in reading)
        if (j.total(t.id) > 0)
          (t.title, '${formatPoints(j.total(t.id))} sayfa'),
    ];

    return ListView(
      padding: const EdgeInsets.only(top: 12, bottom: 32),
      children: [
        Center(child: Kandil(lit: j.streak > 0, size: 88)),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
          child: Column(
            children: [
              Text(
                j.streak == 0
                    ? 'Işığını yeniden yakma vakti'
                    : '${j.streak} gündür ışığın yanıyor',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                [
                  if (!j.litDays.contains(today))
                    'Bugün bir vakit ya da birkaç sayfa işaretle.',
                  if (j.longestStreak > j.streak)
                    'En uzun serin ${j.longestStreak} gün.'
                  else if (j.streak > 1)
                    'Bu, şimdiye kadarki en uzun serin.',
                ].join(' '),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
            ],
          ),
        ),
        if (next != null)
          Panel(
            title: 'Sıradaki rozetin',
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    ArchIcon(
                      icon: _icon(next.measure),
                      color: _color(next.measure),
                      size: 60,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(next.title, style: theme.textTheme.titleLarge),
                          const SizedBox(height: 2),
                          Text(
                            '${next.how}. ${_left(next)} kaldı.',
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 10),
                          LinearProgressIndicator(
                            value: next.progress(j),
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(4),
                            backgroundColor: colors.surfaceContainerHighest,
                            color: _color(next.measure),
                            semanticsLabel: next.title,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        if (earned.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
            child: Text(
              'Kazandığın rozetler',
              style: theme.textTheme.titleLarge,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: LayoutBuilder(
              builder: (context, box) => Wrap(
                runSpacing: 18,
                children: [
                  for (final b in earned)
                    SizedBox(
                      width: box.maxWidth / 3,
                      child: Column(
                        children: [
                          ArchIcon(
                            icon: _icon(b.measure),
                            color: _color(b.measure),
                            size: 68,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            b.title,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleSmall,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (facts.isNotEmpty)
          Panel(
            title: 'Bugüne kadar',
            children: [
              for (final (title, value) in facts)
                ListTile(
                  title: Text(title),
                  trailing: Text(value, style: theme.textTheme.titleMedium),
                ),
            ],
          ),
        if (waiting.isNotEmpty)
          Panel(
            title: 'Seni bekleyen rozetler',
            children: [
              for (final b in waiting)
                ListTile(
                  leading: ArchIcon(
                    icon: _icon(b.measure),
                    color: colors.outline,
                  ),
                  title: Text(b.title),
                  subtitle: Text('${b.how}. ${_left(b)} kaldı.'),
                ),
            ],
          ),
      ],
    );
  }

  String _left(JourneyBadge b) =>
      '${formatPoints(b.left(journey))} ${b.measure.unit}';
}
