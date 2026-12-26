import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/chat_repository.dart';
import 'package:e_medrese/data/repositories/homework_repository.dart';
import 'package:e_medrese/data/repositories/insight_repository.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/data/repositories/prayer_repository.dart';
import 'package:e_medrese/data/repositories/reward_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/data/repositories/teacher_rank_repository.dart';
import 'package:e_medrese/domain/entities/homework.dart';
import 'package:e_medrese/domain/entities/insight_report.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/member.dart';
import 'package:e_medrese/domain/entities/prayer.dart';
import 'package:e_medrese/domain/entities/teacher_rank.dart';
import 'package:e_medrese/presentation/features/announcements/new_announcement_page.dart';
import 'package:e_medrese/presentation/features/chat/chats_page.dart';
import 'package:e_medrese/presentation/features/homework/homeworks_page.dart';
import 'package:e_medrese/presentation/features/medrese/invite_code_page.dart';
import 'package:e_medrese/presentation/features/rewards/reward_requests_page.dart';
import 'package:e_medrese/presentation/features/tasks/task_tracking_page.dart';
import 'package:e_medrese/presentation/features/teacher/students_page.dart';
import 'package:e_medrese/presentation/features/teacher/teacher_rank_page.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/presentation/widgets/notification_bell.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/presentation/widgets/sky_scene.dart';
import 'package:e_medrese/presentation/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Yüklendiyse değer; yükleniyor ya da hatada `null`.
T? _ok<T>(AsyncValue<Result<T, AppFailure>> v) => switch (v) {
  AsyncData(value: Ok(:final value)) => value,
  _ => null,
};

/// Hocanın bugünü: talebelerin ışıkları ve bekleyen işler.
class TeacherTodayPage extends ConsumerWidget {
  /// Sayfa.
  const TeacherTodayPage({required this.medrese, super.key});

  /// Medrese.
  final Medrese medrese;

  /// Mahyaya sığan ışık; talebe çoksa ışıklar oranla yanar.
  static const _maxLights = 24;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = medrese.id;
    final today = ref.watch(todayProvider);
    final members = ref.watch(membersProvider(id));
    final programValue = ref.watch(taskProgramProvider(id));
    final students = _ok(
      members,
    )?.where((m) => m.role == MemberRole.student).toList();
    // `null` hem yükleniyor hem hiç başlatılmadı demek; ayrımı programValue
    // yapar.
    final program = _ok(programValue);
    final active = program?.active ?? false;
    final entries = active
        ? ref.watch(
            periodEntriesProvider((
              medreseId: id,
              periodStart: program!.periodStart(today),
            )),
          )
        : null;
    final marked = entries == null
        ? null
        : _ok(
            entries,
          )?.where((e) => e.day == today).map((e) => e.studentId).toSet();
    final lit = [
      for (final s in students ?? const <Member>[])
        marked?.contains(s.userId) ?? false,
    ];
    final count = lit.where((l) => l).length;

    final failure = [members, programValue, ?entries]
        .map(
          (v) => switch (v) {
            AsyncData(value: Err(:final error)) => error.message,
            AsyncError(:final error) => '$error',
            _ => null,
          },
        )
        .nonNulls
        .firstOrNull;
    final status = switch ((students, programValue)) {
      _ when failure != null => failure,
      (final s?, _) when s.isEmpty =>
        'Henüz talebe yok. İlk ışık davet kodunla yanacak.',
      (_?, AsyncData(value: Ok())) when !active =>
        'Görevler başlayınca her talebe burada bir ışık olacak.',
      (_?, _) when program?.paused ?? false =>
        'Görevler duraklatıldı, kandiller dinleniyor.',
      (_?, _) when marked == null => '',
      _ when count == 0 => 'Bugünün ilk kandili yanmayı bekliyor.',
      _ when count == lit.length => 'Bugün bütün talebelerin kandilini yaktı.',
      _ => 'Bugün ${lit.length} kandilden $count tanesi yandı.',
    };

    final city = ref.watch(cityProvider);
    final now = ref.watch(clockProvider)();
    final vakit = city == null
        ? roughVakit(now)
        : prayerDay(city, now).current(now);
    final name = currentUserName(ref).split(' ').first;
    final progress = _ok(ref.watch(teacherProgressProvider(id)));
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref
            ..invalidate(membersProvider(id))
            ..invalidate(taskProgramProvider(id))
            ..invalidate(periodEntriesProvider)
            ..invalidate(homeworksProvider(id))
            ..invalidate(chatsProvider(id))
            ..invalidate(rewardClaimsProvider(id))
            ..invalidate(insightsProvider(id))
            ..invalidate(teacherProgressProvider(id));
          await ref.read(taskProgramProvider(id).future);
        },
        child: ListView(
          // Üstte gök durum çubuğuna uzanır, altta menü durur.
          padding: const EdgeInsets.only(bottom: 110),
          children: [
            AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle.light,
              child: SkyScene(
                vakit: vakit,
                lights: _mahya(lit, count),
                semanticsLabel: status,
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          // Sekmenin kendi rotası: üstte açık sayfa olması sayılmaz.
                          if (ModalRoute.of(context)?.impliesAppBarDismissal ??
                              false)
                            const BackButton(color: SkyScene.onSky)
                          else
                            const SizedBox(width: 20),
                          Expanded(
                            child: Text(
                              medrese.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleMedium?.copyWith(
                                color: SkyScene.onSky,
                              ),
                            ),
                          ),
                          IconButtonTheme(
                            data: IconButtonThemeData(
                              style: IconButton.styleFrom(
                                foregroundColor: SkyScene.onSky,
                              ),
                            ),
                            child: const NotificationBell(),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name.isEmpty
                                  ? 'Selamün aleyküm'
                                  : 'Selamün aleyküm, $name Hoca',
                              style: text.headlineMedium?.copyWith(
                                color: SkyScene.onSky,
                              ),
                            ),
                            if (progress != null) ...[
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.workspace_premium,
                                    size: 20,
                                    color: Cini.alev,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      progress.rank.label,
                                      style: text.titleMedium?.copyWith(
                                        color: Cini.alev,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 10),
                            Text(
                              status,
                              style: text.bodyLarge?.copyWith(
                                color: SkyScene.onSky,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (programValue case AsyncData(value: Ok()) when !active) ...[
              _StartInvitation(medrese: medrese),
              const SizedBox(height: 20),
            ],
            _Waiting(medrese: medrese, noStudents: students?.isEmpty ?? false),
            if (progress != null) _RankPanel(medrese, progress),
            Panel(
              title: 'Hızlı işler',
              children: [
                NavRow(
                  icon: Icons.assignment,
                  color: Cini.lacivert,
                  title: 'Ödev ver',
                  subtitle: 'Ezber, okuma ya da yazı',
                  page: HomeworksPage(medrese: medrese),
                ),
                NavRow(
                  icon: Icons.campaign,
                  color: Cini.firuze,
                  title: 'Duyuru yaz',
                  subtitle: 'Bütün medreseye ulaşır',
                  page: NewAnnouncementPage(medrese: medrese),
                ),
                if (active)
                  NavRow(
                    icon: Icons.task_alt,
                    color: Cini.zumrut,
                    title: 'Görev takibi',
                    subtitle: 'Dönemi yönet, işaretleri düzelt',
                    page: TaskTrackingPage(medrese: medrese),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static List<bool> _mahya(List<bool> lit, int count) {
    if (lit.length <= _maxLights) return lit;
    // Bir kişi bile yaktıysa ışık görünür; hepsi yakmadan mahya tamamlanmaz.
    final on = count == lit.length
        ? _maxLights
        : (count * _maxLights / lit.length).ceil().clamp(0, _maxLights - 1);
    return [for (var i = 0; i < _maxLights; i++) i < on];
  }
}

/// Program başlamadıysa ilk iş: başlatmaya davet.
class _StartInvitation extends StatelessWidget {
  const _StartInvitation({required this.medrese});

  final Medrese medrese;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onPrimaryContainer;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(AppRadius.panel),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Haftalık görevleri başlat',
                style: theme.textTheme.titleLarge?.copyWith(color: color),
              ),
              const SizedBox(height: 6),
              Text(
                'Namaz, Kur’an ve kitap görevleri talebelerine açılır. Her '
                'işaret burada bir ışık yakar.',
                style: theme.textTheme.bodyLarge?.copyWith(color: color),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () =>
                    context.push(TaskTrackingPage(medrese: medrese)),
                child: const Text('Göz at ve başlat'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hocayı bekleyen işler; yalnız gerçekten bekleyenler görünür.
class _Waiting extends ConsumerWidget {
  const _Waiting({required this.medrese, required this.noStudents});

  final Medrese medrese;
  final bool noStudents;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = medrese.id;
    final homeworks = _ok(ref.watch(homeworksProvider(id)));
    final chats = _ok(ref.watch(chatsProvider(id)));
    final claims = _ok(ref.watch(rewardClaimsProvider(id)));
    final insights = _ok(ref.watch(insightsProvider(id)));

    final homework =
        homeworks
            ?.expand((h) => h.submissions)
            .where((s) => s.state == HomeworkState.submitted)
            .length ??
        0;
    final unread = chats?.fold(0, (sum, c) => sum + c.unread) ?? 0;
    final rewards = claims?.where((c) => c.pending).length ?? 0;
    final reach =
        insights?.values.nonNulls
            .where((i) => describeStudent(i, '').attention)
            .length ??
        0;

    final rows = [
      if (noStudents)
        NavRow(
          icon: Icons.vpn_key,
          color: Cini.zumrut,
          title: 'Talebelerini davet et',
          subtitle: 'Davet kodunu paylaş, katılsınlar',
          page: InviteCodePage(medrese: medrese),
        ),
      if (homework > 0)
        NavRow(
          icon: Icons.assignment_turned_in,
          color: Cini.lacivert,
          title: '$homework ödeve bakılacak',
          subtitle: 'Yaptım diyenler onayını bekliyor',
          page: HomeworksPage(medrese: medrese),
        ),
      if (unread > 0)
        NavRow(
          icon: Icons.chat_bubble,
          color: Cini.firuze,
          title: '$unread okunmamış mesaj',
          subtitle: 'Talebelerin sana yazdı',
          page: ChatsPage(medrese: medrese),
        ),
      if (rewards > 0)
        NavRow(
          icon: Icons.redeem,
          color: Cini.mercan,
          title: '$rewards ödül isteği',
          subtitle: 'Emeğinin karşılığını isteyenler var',
          page: RewardRequestsPage(medrese: medrese),
        ),
      if (reach > 0)
        NavRow(
          icon: Icons.waving_hand,
          color: Cini.erguvan,
          title: '$reach talebenin hâlini sor',
          subtitle: 'Küçük bir selam iyi gelebilir',
          page: StudentsPage(medrese: medrese),
        ),
    ];
    if (rows.isNotEmpty) {
      return Panel(title: 'Seni bekleyenler', children: rows);
    }
    // Yüklenmeyen varken "iş yok" denmez.
    if (homeworks == null ||
        chats == null ||
        claims == null ||
        insights == null) {
      return const SizedBox.shrink();
    }
    return const Panel(
      title: 'Seni bekleyenler',
      children: [
        ListTile(
          leading: SizedBox(
            width: 44,
            child: Center(child: Kandil(lit: true, size: 26)),
          ),
          title: Text('Bekleyen iş kalmadı'),
          subtitle: Text('Yeni bir ödev ya da güzel bir söz için iyi zaman.'),
        ),
      ],
    );
  }
}

class _RankPanel extends StatelessWidget {
  const _RankPanel(this.medrese, this.progress);

  final Medrese medrese;
  final TeacherProgress progress;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Panel(
      title: 'Rütben',
      children: [
        InkWell(
          onTap: () => context.push(TeacherRankPage(medrese: medrese)),
          child: Column(
            children: [
              ListTile(
                leading: const ArchIcon(
                  icon: Icons.workspace_premium,
                  color: Cini.yesil,
                ),
                title: Text(progress.rank.label),
                subtitle: Text(rankRoad(progress)),
                trailing: const Icon(Icons.chevron_right),
              ),
              if (progress.nextAt != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                  // Aynı bilgi üstteki cümlede okunur.
                  child: ExcludeSemantics(
                    child: LinearProgressIndicator(
                      value: progress.fraction,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                      color: Cini.altin,
                      backgroundColor: colors.surfaceContainerHighest,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
