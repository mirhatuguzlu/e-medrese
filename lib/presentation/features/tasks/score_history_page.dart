import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:e_medrese/presentation/features/tasks/student_tasks_section.dart';
import 'package:e_medrese/presentation/widgets/result_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bir öğrencinin biten dönemlerdeki puanları, en yeni önce.
class ScoreHistoryPage extends ConsumerWidget {
  /// [studentId] `null` ise giriş yapan kullanıcının geçmişi.
  const ScoreHistoryPage({
    required this.medrese,
    this.studentId,
    this.studentName,
    super.key,
  });

  /// Medrese.
  final Medrese medrese;

  /// Öğrenci; `null` ise kendisi.
  final String? studentId;

  /// Başlıkta gösterilecek ad.
  final String? studentName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id =
        studentId ?? ref.watch(sessionProvider).valueOrNull?.user.id ?? '';
    final tasks = switch (ref.watch(taskDefinitionsProvider)) {
      AsyncData(value: Ok(:final value)) => value,
      _ => const <TaskDefinition>[],
    };
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          studentName == null
              ? 'Puan geçmişim'
              : '${displayName(studentName!)}, puan geçmişi',
        ),
      ),
      body: ResultListView<WeeklyScore>(
        value: ref
            .watch(weeklyScoresProvider(medrese.id))
            .whenData(
              (r) => r.map(
                (list) => list.where((s) => s.studentId == id).toList(),
              ),
            ),
        onRefresh: () => ref.refresh(weeklyScoresProvider(medrese.id).future),
        emptyIcon: Icons.history,
        emptyText: 'Henüz biten bir dönem yok.',
        separated: false,
        itemBuilder: (context, s) => Card(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  periodLabel(s.periodStart),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  '${formatPoints(s.total)} puan',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                for (final t in tasks)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Icon(
                          taskIcon(t.id),
                          size: 18,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(t.title)),
                        const SizedBox(width: 8),
                        Text(
                          formatPoints(s.details[t.id] ?? 0),
                          style: theme.textTheme.titleSmall,
                        ),
                      ],
                    ),
                  ),
                if (!s.opened)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Yıldız açılmadı, puan otomatik aktarıldı.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
