import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/homework_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/homework.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:e_medrese/presentation/features/homework/homework_page.dart';
import 'package:e_medrese/presentation/features/homework/new_homework_page.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/presentation/widgets/result_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Başlığıyla bir ödev kümesi.
typedef HomeworkGroup = (String title, List<Homework> homeworks);

/// Öğrencinin ödevleri: önce yapılacaklar (son günü yakın olan başta, günü
/// olmayan sonda), sonra hocanın bakacakları, sonra bitenler. Boş küme gelmez.
List<HomeworkGroup> studentGroups(List<Homework> all, String me) {
  List<Homework> of(HomeworkState s) =>
      all.where((h) => h.stateOf(me) == s).toList();
  final waiting = of(HomeworkState.waiting)
    ..sort((a, b) {
      final byDue = switch ((a.dueOn, b.dueOn)) {
        (final x?, final y?) => x.compareTo(y),
        (null, null) => 0,
        (null, _) => 1,
        (_, null) => -1,
      };
      return byDue != 0 ? byDue : b.createdAt.compareTo(a.createdAt);
    });
  return [
    ('Seni bekleyenler', waiting),
    ('Hocan bakacak', of(HomeworkState.submitted)),
    ('Tamamladıkların', of(HomeworkState.approved)),
  ].where((g) => g.$2.isNotEmpty).toList();
}

/// Hocanın verdikleri: önce bakması gereken cevap olanlar.
List<HomeworkGroup> staffGroups(List<Homework> all) {
  bool pending(Homework h) =>
      h.submissions.any((s) => s.state == HomeworkState.submitted);
  return [
    ('Bakmanı bekleyenler', all.where(pending).toList()),
    ('Verdiğin ödevler', all.where((h) => !pending(h)).toList()),
  ].where((g) => g.$2.isNotEmpty).toList();
}

/// Son günün sözle hali.
String dueLabel(DateTime? dueOn, DateTime today) {
  if (dueOn == null) return 'Son günü yok';
  return switch (dateOnly(dueOn).difference(dateOnly(today)).inDays) {
    < 0 => 'Günü geçti, hâlâ yapabilirsin',
    0 => 'Son gün bugün',
    1 => 'Son gün yarın',
    _ => 'Son gün ${formatDay(dueOn)}',
  };
}

/// Ödevler; hoca ödev verir, öğrenci kendine verilenleri görür.
class HomeworksPage extends ConsumerWidget {
  /// Sayfa.
  const HomeworksPage({required this.medrese, super.key});

  /// Medrese.
  final Medrese medrese;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = medrese.myRole.isStaff;
    final me = ref.watch(sessionProvider).valueOrNull?.user.id ?? '';
    final today = ref.watch(todayProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Ödevler')),
      body: ResultListView<HomeworkGroup>(
        value: ref
            .watch(homeworksProvider(medrese.id))
            .whenData(
              (r) => r.map(
                (all) => staff ? staffGroups(all) : studentGroups(all, me),
              ),
            ),
        onRefresh: () => ref.refresh(homeworksProvider(medrese.id).future),
        emptyIcon: Icons.assignment_outlined,
        emptyText: staff
            ? 'Henüz ödev vermedin.\n'
                  'Bir sure ezberi ya da birkaç sayfa okuma iyi bir başlangıç.'
            : 'Şu an ödevin yok.\nHocan ödev verince burada göreceksin.',
        separated: false,
        itemBuilder: (context, group) => Panel(
          title: group.$1,
          children: [
            for (final h in group.$2)
              if (staff)
                _StaffRow(medrese: medrese, homework: h)
              else
                _StudentRow(
                  medrese: medrese,
                  homework: h,
                  state: h.stateOf(me),
                  today: today,
                ),
          ],
        ),
      ),
      floatingActionButton: staff
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: const Text('Ödev ver'),
              onPressed: () => context.push(NewHomeworkPage(medrese: medrese)),
            )
          : null,
    );
  }
}

class _StudentRow extends StatelessWidget {
  const _StudentRow({
    required this.medrese,
    required this.homework,
    required this.state,
    required this.today,
  });

  final Medrese medrese;
  final Homework homework;
  final HomeworkState state;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    // Beklerken dolu not, hocanın geri çevirdiğini söyler.
    final returned =
        state == HomeworkState.waiting &&
        homework.submissions.any((s) => s.feedback.isNotEmpty);
    return ListTile(
      leading: SizedBox(
        width: 40,
        child: Kandil(lit: state != HomeworkState.waiting, size: 32),
      ),
      title: Text(homework.title),
      subtitle: Text(switch (state) {
        _ when returned => 'Hocan bir not bıraktı, bir daha bak',
        HomeworkState.waiting => dueLabel(homework.dueOn, today),
        HomeworkState.submitted => 'Yaptın, hocan bakınca onaylayacak',
        HomeworkState.approved => 'Hocan onayladı',
      }),
      trailing: const Icon(Icons.chevron_right),
      onTap: () =>
          context.push(HomeworkPage(medrese: medrese, homework: homework)),
    );
  }
}

class _StaffRow extends StatelessWidget {
  const _StaffRow({required this.medrese, required this.homework});

  final Medrese medrese;
  final Homework homework;

  @override
  Widget build(BuildContext context) {
    int count(HomeworkState s) =>
        homework.submissions.where((x) => x.state == s).length;
    final submitted = count(HomeworkState.submitted);
    final approved = count(HomeworkState.approved);
    return ListTile(
      leading: SizedBox(
        width: 40,
        child: Kandil(lit: approved > 0 && submitted == 0, size: 32),
      ),
      title: Text(homework.title),
      subtitle: Text(
        submitted > 0
            ? '$submitted talebe yaptı, bakmanı bekliyor'
            : approved > 0
            ? '$approved talebe tamamladı'
            : 'Henüz yapan yok',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (submitted > 0) Badge(label: Text('$submitted')),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right),
        ],
      ),
      onTap: () =>
          context.push(HomeworkPage(medrese: medrese, homework: homework)),
    );
  }
}
