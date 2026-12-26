import 'dart:async';

import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/consent_repository.dart';
import 'package:e_medrese/data/repositories/course_repository.dart';
import 'package:e_medrese/data/repositories/insight_repository.dart';
import 'package:e_medrese/data/repositories/journey_repository.dart';
import 'package:e_medrese/data/repositories/local_store.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/data/repositories/prayer_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/journey.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/prayer.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:e_medrese/presentation/features/journey/journey_page.dart';
import 'package:e_medrese/presentation/features/legal/insight_consent_page.dart';
import 'package:e_medrese/presentation/features/medrese/join_medrese_page.dart';
import 'package:e_medrese/presentation/features/tasks/student_tasks_section.dart';
import 'package:e_medrese/presentation/features/teacher/teacher_today_page.dart';
import 'package:e_medrese/presentation/features/worship/prayer_times_page.dart';
import 'package:e_medrese/presentation/widgets/notification_bell.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/presentation/widgets/sky_scene.dart';
import 'package:e_medrese/presentation/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bugün sekmesi (ana sayfa): vaktin göğü altında haftanın mahyası, öğrencisi
/// olunan medreselerin bugünkü görevleri, hocası olunanların günü. Yalnız bir
/// medresede hocaysa ve başka medresesi yoksa hocanın günü doğrudan açılır.
class TasksTabPage extends ConsumerStatefulWidget {
  /// Bugün sekmesi.
  const TasksTabPage({super.key});

  @override
  ConsumerState<TasksTabPage> createState() => _TasksTabPageState();
}

class _TasksTabPageState extends ConsumerState<TasksTabPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Arka planda gün ya da vakit değişmiş olabilir.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref
          ..invalidate(todayProvider)
          ..invalidate(firstWritableDayProvider);
        setState(() {});
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _refresh() {
    ref
      ..invalidate(taskProgramProvider)
      ..invalidate(periodEntriesProvider)
      ..invalidate(weeklyScoresProvider)
      ..invalidate(assignmentsProvider)
      ..invalidate(myEntriesProvider);
    return ref.refresh(myMedresesProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(myMedresesProvider);
    if (value case AsyncData(
      value: Ok(value: [final m]),
    ) when m.myRole.isStaff) {
      return TeacherTodayPage(medrese: m);
    }
    final medreses = switch (value) {
      AsyncData(value: Ok(:final value)) => value,
      _ => const <Medrese>[],
    };
    final student = medreses.where((m) => !m.myRole.isStaff).toList();
    final now = ref.watch(clockProvider)();
    final city = medreses.isEmpty ? null : ref.watch(cityProvider);
    final vakit = city == null
        ? roughVakit(now)
        : prayerDay(city, now).current(now);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Üstte hep gök var; saat ve pil beyaz yazılsın.
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Column(
          children: [
            // Kaydırınca içerik saatin altına girmesin: göğün ilk rengi.
            ColoredBox(
              color: SkyScene.colors(vakit).first,
              child: SizedBox(
                height: MediaQuery.paddingOf(context).top,
                width: double.infinity,
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  // Alttaki menünün arkasında kalmasın.
                  padding: const EdgeInsets.only(bottom: 110),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Sky(
                        vakit: vakit,
                        now: now,
                        showVakit: medreses.isNotEmpty,
                        medreses: student,
                      ),
                      const SizedBox(height: 16),
                      ...switch (value) {
                        AsyncData(value: Ok(value: [])) => const [_Join()],
                        AsyncData(value: Ok()) => [
                          for (final m in student)
                            StudentTasksSection(
                              key: ValueKey(m.id),
                              medrese: m,
                            ),
                          if (student.length < medreses.length)
                            Panel(
                              title: 'Hocası olduğun medreseler',
                              children: [
                                for (final m in medreses)
                                  if (m.myRole.isStaff)
                                    NavRow(
                                      icon: Icons.groups,
                                      color: Cini.zumrut,
                                      title: m.name,
                                      subtitle: 'Talebelerin bugün nasıl',
                                      page: TeacherTodayPage(medrese: m),
                                    ),
                              ],
                            ),
                          if (student.isNotEmpty) const _Journey(),
                        ],
                        AsyncData(value: Err(:final error)) => [
                          _Failed(error.message, _refresh),
                        ],
                        AsyncError(:final error) => [
                          _Failed('$error', _refresh),
                        ],
                        _ => const [
                          Padding(
                            padding: EdgeInsets.all(48),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        ],
                      },
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Öğrencinin yolculuğu; yüklenmediyse `null`.
Journey? _watchJourney(WidgetRef ref) {
  final entries = ref.watch(myEntriesProvider).valueOrNull;
  final tasks = ref.watch(taskDefinitionsProvider).valueOrNull;
  if (entries case Ok(value: final list)) {
    if (tasks case Ok(value: final definitions)) {
      return Journey(
        list,
        ref.watch(todayProvider),
        weekly: {
          for (final t in definitions)
            if (t.kind == TaskKind.weekly) t.id,
        },
      );
    }
  }
  return null;
}

/// Selam, vakit ve haftanın mahyası.
class _Sky extends ConsumerWidget {
  const _Sky({
    required this.vakit,
    required this.now,
    required this.showVakit,
    required this.medreses,
  });

  final Vakit vakit;
  final DateTime now;
  final bool showVakit;

  /// Öğrencisi olunan medreseler.
  final List<Medrese> medreses;

  static String _greeting(Vakit v) => switch (v) {
    Vakit.imsak || Vakit.gunes => 'Hayırlı sabahlar',
    Vakit.ogle || Vakit.ikindi => 'Hayırlı günler',
    Vakit.aksam => 'Hayırlı akşamlar',
    Vakit.yatsi => 'Hayırlı geceler',
  };

  static String _vakitName(Vakit v) => switch (v) {
    Vakit.imsak => 'Sabah vakti',
    Vakit.gunes => 'Kuşluk vakti',
    _ => '${v.label} vakti',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final name = currentUserName(ref).split(' ').first;
    final greeting = _greeting(vakit);
    final city = showVakit ? ref.watch(cityProvider) : null;

    // Birden çok medresede ilk süren programın haftası.
    final today = ref.watch(todayProvider);
    final program = [
      for (final m in medreses)
        if (ref.watch(taskProgramProvider(m.id)).valueOrNull case Ok(
          value: final TaskProgram p,
        ) when p.active)
          p,
    ].firstOrNull;
    final lit = program == null
        ? const <DateTime>{}
        : _watchJourney(ref)?.litDays ?? const <DateTime>{};
    final lights = [
      for (final d in program?.periodDays(today) ?? const <DateTime>[])
        lit.contains(d),
    ];
    final on = lights.where((l) => l).length;

    return SkyScene(
      vakit: vakit,
      lights: lights,
      semanticsLabel: program == null ? null : '7 günün $on tanesi ışıklı',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      name.isEmpty ? greeting : '$greeting, $name',
                      style: text.headlineSmall?.copyWith(
                        color: SkyScene.onSky,
                      ),
                    ),
                  ),
                ),
                const NotificationBell(),
              ],
            ),
            if (showVakit)
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: SkyScene.onSky,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(48, 48),
                  alignment: Alignment.centerLeft,
                ),
                onPressed: () => context.push(const PrayerTimesPage()),
                child: Text(
                  city == null ? 'Şehrini seç, vakitleri gör' : _times(city),
                ),
              ),
            if (program != null)
              Padding(
                padding: const EdgeInsets.only(right: 12, bottom: 4),
                child: Text(switch (on) {
                  0 => 'Bu haftanın mahyası ilk ışığını bekliyor.',
                  7 => 'Mahyan tamam, yedi günün de ışıl ışıl.',
                  _ => 'Bu hafta mahyanda $on gün yanıyor.',
                }, style: text.bodyMedium?.copyWith(color: SkyScene.onSky)),
              ),
          ],
        ),
      ),
    );
  }

  String _times(City city) {
    final day = prayerDay(city, now);
    final next = day.next(now);
    // Yatsıdan sonra sıradaki vakit yarının imsakı.
    final at = next == null
        ? prayerDay(
            city,
            DateTime(now.year, now.month, now.day + 1),
          ).times[Vakit.imsak]!
        : day.times[next]!;
    final clock =
        '${at.hour.toString().padLeft(2, '0')}:'
        '${at.minute.toString().padLeft(2, '0')}';
    return '${_vakitName(vakit)}. '
        'Sonraki: ${(next ?? Vakit.imsak).label} $clock';
  }
}

/// Seri satırı ve henüz rıza verilmediyse alışkanlık analizi daveti.
class _Journey extends ConsumerStatefulWidget {
  const _Journey();

  @override
  ConsumerState<_Journey> createState() => _JourneyState();
}

class _JourneyState extends ConsumerState<_Journey> {
  static const _dismissedKey = 'insight_invite_dismissed';

  @override
  Widget build(BuildContext context) {
    // Rıza yoksa görev verisi de seri de yok.
    if (ref.watch(taskConsentProvider).valueOrNull case Ok(value: true)) {
    } else {
      return const SizedBox.shrink();
    }
    final journey = _watchJourney(ref);
    final store = ref.watch(localStoreProvider);
    final invite =
        switch (ref.watch(insightConsentProvider).valueOrNull) {
          Ok(value: < 2) => true,
          _ => false,
        } &&
        store.read(_dismissedKey) == null;

    return Panel(
      children: [
        NavRow(
          icon: Icons.local_fire_department,
          color: Cini.altin,
          title: 'Yolculuğun',
          subtitle: journey == null ? 'Serin ve rozetlerin' : _streak(journey),
          page: const JourneyPage(),
        ),
        if (invite)
          ListTile(
            leading: const ArchIcon(
              icon: Icons.record_voice_over,
              color: Cini.firuze,
            ),
            title: const Text('Hocan seni daha iyi tanısın'),
            subtitle: const Text(
              'İzin verirsen çalışma alışkanlıklarını cümleler halinde okur, '
              'sana daha iyi yardım eder.',
            ),
            trailing: IconButton(
              tooltip: 'Daveti kapat',
              icon: const Icon(Icons.close),
              onPressed: () {
                unawaited(store.write(_dismissedKey, true));
                setState(() {});
              },
            ),
            onTap: () => context.push(const InsightConsentPage()),
          ),
      ],
    );
  }

  String _streak(Journey j) {
    if (j.streak == 0) return 'Bugün bir ışık yak, yeni serin başlasın';
    return j.litDays.contains(ref.watch(todayProvider))
        ? '${j.streak} gündür ışığın yanıyor'
        : '${j.streak} gündür ışığın yanıyor, bugünkü seni bekliyor';
  }
}

/// Medresesi olmayan kullanıcı.
class _Join extends StatelessWidget {
  const _Join();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(32, 24, 32, 0),
    child: Column(
      children: [
        Text(
          'Henüz bir medresen yok.\nHocandan aldığın kodla katıl, '
          'görevlerin burada görünsün.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => context.push(const JoinMedresePage()),
          child: const Text('Kodla katıl'),
        ),
      ],
    ),
  );
}

class _Failed extends StatelessWidget {
  const _Failed(this.message, this.retry);

  final String message;
  final Future<void> Function() retry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(32),
    child: Column(
      children: [
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        OutlinedButton(onPressed: retry, child: const Text('Tekrar dene')),
      ],
    ),
  );
}
