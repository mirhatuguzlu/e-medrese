import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/insight_repository.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/domain/entities/insight_report.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/member.dart';
import 'package:e_medrese/domain/entities/student_insight.dart';
import 'package:e_medrese/presentation/features/teacher/student_insight_page.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/presentation/widgets/result_view.dart';
import 'package:e_medrese/presentation/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef _Group = ({String title, List<(Member, String)> students});

/// Talebelerim: her talebe için kısa bir cümle.
class StudentsPage extends ConsumerWidget {
  /// Sayfa.
  const StudentsPage({required this.medrese, super.key});

  /// Medrese.
  final Medrese medrese;

  /// Hâli sorulacaklar önce, analize izin vermeyenler sonda.
  static List<_Group> _groups(
    List<Member> members,
    Map<String, StudentInsight?> insights,
  ) {
    final reach = <(Member, String)>[];
    final fine = <(Member, String)>[];
    final closed = <(Member, String)>[];
    for (final m in members.where((m) => m.role == MemberRole.student)) {
      if (insights[m.userId] case final insight?) {
        final report = describeStudent(insight, m.name);
        (report.attention ? reach : fine).add((m, report.headline));
      } else {
        closed.add((m, 'Alışkanlık analizine izin vermedi'));
      }
    }
    return [
      if (reach.isNotEmpty) (title: 'Hâlini sormak iyi olur', students: reach),
      if (fine.isNotEmpty) (title: 'Yolunda ilerleyenler', students: fine),
      if (closed.isNotEmpty) (title: 'Yazısı olmayanlar', students: closed),
    ];
  }

  static AsyncValue<Result<List<_Group>, AppFailure>> _combine(
    AsyncValue<Result<List<Member>, AppFailure>> members,
    AsyncValue<Result<Map<String, StudentInsight?>, AppFailure>> insights,
  ) => switch ((members, insights)) {
    (
      AsyncData(value: Ok(value: final m)),
      AsyncData(value: Ok(value: final i)),
    ) =>
      AsyncData(Ok(_groups(m, i))),
    (AsyncData(value: Err(:final error)), _) ||
    (_, AsyncData(value: Err(:final error))) => AsyncData(Err(error)),
    (AsyncError(:final error, :final stackTrace), _) ||
    (
      _,
      AsyncError(:final error, :final stackTrace),
    ) => AsyncError(error, stackTrace),
    _ => const AsyncLoading(),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = medrese.id;
    return Scaffold(
      appBar: AppBar(title: const Text('Talebelerim')),
      body: ResultListView<_Group>(
        value: _combine(
          ref.watch(membersProvider(id)),
          ref.watch(insightsProvider(id)),
        ),
        onRefresh: () {
          ref.invalidate(membersProvider(id));
          return ref.refresh(insightsProvider(id).future);
        },
        separated: false,
        emptyIcon: Icons.groups_outlined,
        emptyText:
            'Henüz talebe yok.\n'
            'Davet kodunu paylaşınca burada görünürler.',
        itemBuilder: (context, g) => Panel(
          title: g.title,
          children: [
            for (final (m, line) in g.students)
              ListTile(
                leading: ProfilePhoto(name: m.name, photoPath: m.photoPath),
                title: Text(displayName(m.name)),
                subtitle: Text(line),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(
                  StudentInsightPage(medrese: medrese, student: m),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
