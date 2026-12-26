import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:e_medrese/presentation/features/tasks/student_tasks_section.dart';
import 'package:e_medrese/presentation/features/tasks/task_page.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/presentation/widgets/result_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Hocanın bir öğrencinin süren dönemdeki işaretlerini düzelttiği görev
/// listesi; göreve dokununca o görevin günleri açılır.
class StudentEntriesPage extends ConsumerWidget {
  /// [studentName]'in görevleri.
  const StudentEntriesPage({
    required this.medrese,
    required this.program,
    required this.studentId,
    required this.studentName,
    super.key,
  });

  /// Medrese.
  final Medrese medrese;

  /// Medresenin programı.
  final TaskProgram program;

  /// Öğrencinin kimliği.
  final String studentId;

  /// Öğrencinin adı.
  final String studentName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(displayName(studentName))),
      body: ResultListView<List<TaskDefinition>>(
        value: ref
            .watch(taskDefinitionsProvider)
            .whenData(
              (r) => r.map(
                (list) => [
                  // Uyum puanı ayrı sayfada verilir.
                  if (list.where((t) => t.selfMarked).toList() case final own
                      when own.isNotEmpty)
                    own,
                ],
              ),
            ),
        onRefresh: () => ref.refresh(taskDefinitionsProvider.future),
        separated: false,
        emptyIcon: Icons.task_alt,
        emptyText: 'Görev yok.',
        itemBuilder: (context, tasks) => Panel(
          title: 'Hangi görevi düzelteceksin?',
          children: [
            for (final t in tasks)
              NavRow(
                icon: taskIcon(t.id),
                color: Cini.zumrut,
                title: t.title,
                page: TaskPage(
                  medrese: medrese,
                  task: t,
                  program: program,
                  studentId: studentId,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
