import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/consent_repository.dart';
import 'package:e_medrese/data/repositories/course_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:e_medrese/presentation/features/courses/medrese_courses_page.dart';
import 'package:e_medrese/presentation/features/legal/task_consent_page.dart';
import 'package:e_medrese/presentation/features/rewards/goal_card.dart';
import 'package:e_medrese/presentation/features/tasks/chest_page.dart';
import 'package:e_medrese/presentation/features/tasks/task_page.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Görevin kartta gösterilen ikonu.
IconData taskIcon(String taskId) => switch (taskId) {
  'namaz' => Icons.access_time,
  'risale' => Icons.menu_book_outlined,
  'ders' => Icons.school_outlined,
  'cuz' => Icons.auto_stories_outlined,
  'kitap' => Icons.library_books_outlined,
  'cevsen' => Icons.import_contacts_outlined,
  'uyum' => Icons.handshake_outlined,
  'kurs' => Icons.ondemand_video_outlined,
  _ => Icons.task_alt,
};

/// Görevin rengi.
Color taskColor(String taskId) => switch (taskId) {
  'namaz' || 'cuz' => Cini.zumrut,
  'risale' => Cini.mercan,
  'ders' || 'kurs' => Cini.lacivert,
  'kitap' => Cini.erguvan,
  'uyum' => Cini.zeytin,
  _ => Cini.firuze,
};

/// Dönemin gün aralığı: `27.10 – 02.11`.
String periodLabel(DateTime periodStart) =>
    '${formatShortDate(periodStart)} – '
    '${formatShortDate(periodStart.add(const Duration(days: 6)))}';

/// Yanan vakit sayısına göre namazın altındaki cümle.
String _namazSentence(int lit) => switch (lit) {
  0 => 'İlk kandili yakmaya ne dersin?',
  1 => 'Bir kandil yandı, günün aydınlanmaya başladı.',
  2 => 'İki kandil yanıyor. Güzel gidiyorsun.',
  3 => 'Üç kandil yandı, günün yarısını geçtin.',
  4 => 'Dört kandil yanıyor, son bir kandil kaldı.',
  _ => 'Beş vakit tamam. Allah kabul etsin.',
};

/// Öğrencinin bir medresedeki bugünü: namaz kandilleri, bugün bekleyen ve
/// biten görevler, hedefi. Puanlar dönem bitince sandıkta açıklanır; burada
/// gösterilmez.
///
/// Program başlamadıysa ya da bittiyse bunu yazar.
class StudentTasksSection extends ConsumerStatefulWidget {
  /// [medrese] için görevler.
  const StudentTasksSection({required this.medrese, super.key});

  /// Öğrencisi olunan medrese.
  final Medrese medrese;

  @override
  ConsumerState<StudentTasksSection> createState() =>
      _StudentTasksSectionState();
}

class _StudentTasksSectionState extends ConsumerState<StudentTasksSection> {
  /// Son yüklenen girdiler ve dönemi; yenileme hata verirse kandiller
  /// sönmesin.
  ({DateTime period, List<TaskEntry> list})? _last;

  Widget _info(IconData icon, String text, {VoidCallback? onTap}) => Panel(
    children: [
      ListTile(
        leading: ArchIcon(icon: icon, color: Cini.firuze),
        title: Text(widget.medrese.name),
        subtitle: Text(text),
        trailing: onTap == null ? null : const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final medrese = widget.medrese;
    final programValue = ref.watch(taskProgramProvider(medrese.id));
    final tasksValue = ref.watch(taskDefinitionsProvider);
    final consentValue = ref.watch(taskConsentProvider);

    Widget failed(AppFailure error, VoidCallback retry) => _info(
      Icons.refresh,
      '${error.message} Dokun, yeniden dene.',
      onTap: retry,
    );
    if (programValue case AsyncData(value: Err(:final error))) {
      return failed(
        error,
        () => ref.invalidate(taskProgramProvider(medrese.id)),
      );
    }
    if (tasksValue case AsyncData(value: Err(:final error))) {
      return failed(error, () => ref.invalidate(taskDefinitionsProvider));
    }
    if (consentValue case AsyncData(value: Err(:final error))) {
      return failed(error, () => ref.invalidate(taskConsentVersionProvider));
    }

    final program = switch (programValue) {
      AsyncData(value: Ok(:final value?)) when value.active => value,
      _ => null,
    };
    if (programValue case AsyncData(value: Ok()) when program == null) {
      return _info(Icons.hourglass_empty, 'Hocan henüz görevleri başlatmadı.');
    }
    final tasks = switch (tasksValue) {
      AsyncData(value: Ok(:final value)) => value,
      _ => null,
    };
    if (program == null || tasks == null) return const SizedBox.shrink();
    // Görev girdileri özel nitelikli veri: açık rıza olmadan gösterilmez.
    switch (consentValue) {
      case AsyncData(value: Ok(value: true)):
        break;
      case AsyncData(value: Ok(value: false)):
        return _info(
          Icons.privacy_tip_outlined,
          'Görevleri işaretlemek için görev takibine açık rıza ver.',
          onTap: () => context.push(const TaskConsentPage()),
        );
      default:
        return const SizedBox.shrink();
    }

    final today = ref.watch(todayProvider);
    final periodStart = program.periodStart(today);
    final myId = ref.watch(sessionProvider).valueOrNull?.user.id ?? '';
    final key = (medreseId: medrese.id, periodStart: periodStart);
    final entriesValue = ref.watch(periodEntriesProvider(key));
    if (entriesValue case AsyncData(value: Ok(:final value))) {
      _last = (period: periodStart, list: value);
    }
    final last = _last;
    if (last == null || last.period != periodStart) {
      return switch (entriesValue) {
        AsyncData(value: Err(:final error)) => failed(
          error,
          () => ref.invalidate(periodEntriesProvider(key)),
        ),
        _ => const SizedBox.shrink(),
      };
    }
    final entries = last.list;
    final hasCourses = switch (ref.watch(assignmentsProvider)) {
      AsyncData(value: Ok(:final value)) => value.any(
        (a) => a.medreseId == medrese.id,
      ),
      _ => false,
    };
    final theme = Theme.of(context);

    void open(TaskDefinition t) => context.push(
      t.kind == TaskKind.course
          ? MedreseCoursesPage(medrese: medrese)
          : TaskPage(medrese: medrese, task: t, program: program),
    );
    bool isLamps(TaskDefinition t) =>
        t.kind == TaskKind.checks && t.items.length > 1;

    final rows = [
      for (final t in tasks)
        // Kurs görevi yalnız hocanın kurs verdiği medresede.
        if (!isLamps(t) && (t.kind != TaskKind.course || hasCourses))
          (task: t, duty: _dutyOf(t, myId, today, entries)),
    ];
    final ordered = [
      for (final state in _DutyState.values)
        ...rows.where((r) => r.duty.state == state),
    ];
    final waiting = rows
        .where((r) => r.duty.state == _DutyState.waiting)
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(medrese.name, style: theme.textTheme.titleMedium),
              Text(
                'Bu dönem: ${periodLabel(periodStart)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        // Dönem dün bittiyse sandık bugün açılır.
        if (today == periodStart && periodStart != program.startDate)
          _ChestCard(
            medrese: medrese,
            periodStart: periodStart.subtract(const Duration(days: 7)),
          ),
        if (program.paused)
          _info(
            Icons.pause,
            'Hocan görevleri durdurdu; şimdilik işaretleyemezsin.',
          )
        else ...[
          for (final t in tasks.where(isLamps))
            Panel(
              children: [
                Column(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(20, 6, 12, 0),
                      title: Text(t.title, style: theme.textTheme.titleLarge),
                      trailing: const Tooltip(
                        message: 'Haftanın günleri',
                        child: Icon(Icons.calendar_month_outlined),
                      ),
                      onTap: () => open(t),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                      child: KandilRow(
                        medrese: medrese,
                        task: t,
                        day: today,
                        periodStart: periodStart,
                        studentId: myId,
                        entries: entries,
                        sentence: _namazSentence,
                      ),
                    ),
                    // Gece 04:00'e kadar dün de açıktır.
                    if (ref.watch(firstWritableDayProvider).isBefore(today) &&
                        today != periodStart)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TextButton(
                          onPressed: () => open(t),
                          child: const Text('Dünün vakitlerini tamamla'),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          Panel(
            title: waiting == 0
                ? 'Görevlerin tamam'
                : 'Sırada $waiting görev var',
            children: [
              for (final r in ordered)
                ListTile(
                  leading: ArchIcon(
                    icon: taskIcon(r.task.id),
                    color: taskColor(r.task.id),
                  ),
                  title: Text(r.task.title),
                  subtitle: Text(r.duty.text),
                  trailing: r.duty.state == _DutyState.other
                      ? const Icon(Icons.chevron_right)
                      : Kandil(lit: r.duty.state == _DutyState.done, size: 24),
                  onTap: () => open(r.task),
                ),
            ],
          ),
        ],
        GoalCard(
          medrese: medrese,
          tasks: tasks,
          periodStart: periodStart,
          today: today,
          entries: entries,
        ),
      ],
    );
  }
}

/// Satırların sırası da budur: önce bugün bekleyen, sonra biten, en sonda
/// bugün öğrencinin yapacağı bir şey olmayan.
enum _DutyState { waiting, done, other }

/// Görevin bugünkü durumu ve satırda yazan cümlesi.
({_DutyState state, String text}) _dutyOf(
  TaskDefinition t,
  String student,
  DateTime today,
  List<TaskEntry> entries,
) {
  final total = taskTotal(t, student, entries);
  final now = entries
      .where(
        (e) => e.taskId == t.id && e.studentId == student && e.day == today,
      )
      .fold<num>(0, (sum, e) => sum + e.value);
  final week = 'Bu hafta ${formatPoints(total)} / ${formatPoints(t.target)}';
  switch (t.kind) {
    case TaskKind.teacher:
      return (state: _DutyState.other, text: 'Hocan değerlendirir');
    case TaskKind.course:
      return (state: _DutyState.other, text: 'Kurs derslerinle');
    case TaskKind.weekly:
      return total > 0
          ? (state: _DutyState.done, text: 'Bu hafta yapıldı')
          : (state: _DutyState.waiting, text: 'Bu hafta bekliyor');
    case TaskKind.checks || TaskKind.pages when !t.isOn(today):
      final next = [
        for (var i = 1; i < 7; i++) today.add(Duration(days: i)),
      ].firstWhere(t.isOn, orElse: () => today);
      return (state: _DutyState.other, text: 'Sonraki gün: ${formatDay(next)}');
    case TaskKind.checks:
      return now > 0
          ? (state: _DutyState.done, text: 'Bugün yapıldı')
          : (state: _DutyState.waiting, text: 'Bugün bekliyor');
    case TaskKind.pages:
      if (now > 0) {
        return (
          state: _DutyState.done,
          text: 'Bugün ${formatPoints(now)} sayfa. $week',
        );
      }
      if (total >= t.target) {
        return (state: _DutyState.done, text: 'Haftalık hedefin tamam');
      }
      return (
        state: _DutyState.waiting,
        text: total == 0 ? 'Bugün bekliyor' : 'Bugün bekliyor. $week',
      );
  }
}

/// Biten dönemin sandığı açılmadıysa gösterilen kart.
class _ChestCard extends ConsumerWidget {
  const _ChestCard({required this.medrese, required this.periodStart});

  final Medrese medrese;
  final DateTime periodStart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myId = ref.watch(sessionProvider).valueOrNull?.user.id;
    final unopened = switch (ref.watch(weeklyScoresProvider(medrese.id))) {
      AsyncData(value: Ok(:final value)) => value.any(
        (s) => s.studentId == myId && s.periodStart == periodStart && !s.opened,
      ),
      _ => false,
    };
    if (!unopened) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      color: colors.tertiaryContainer,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            context.push(ChestPage(medrese: medrese, periodStart: periodStart)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(
                Icons.star_rounded,
                size: 56,
                color: colors.onTertiaryContainer,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Haftalık puanın hazır',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: colors.onTertiaryContainer,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${periodLabel(periodStart)} dönemi. Bugün aç; '
                      'açmazsan puanın yine kaydedilir.',
                      style: TextStyle(color: colors.onTertiaryContainer),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
