// Öğrencinin gününün ekran görüntüleri; bkz. shots.dart.
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/data/repositories/prayer_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/course.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/reward.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:e_medrese/presentation/features/journey/journey_page.dart';
import 'package:e_medrese/presentation/features/rewards/goal_page.dart';
import 'package:e_medrese/presentation/features/rewards/reward_requests_page.dart';
import 'package:e_medrese/presentation/features/rewards/rewards_page.dart';
import 'package:e_medrese/presentation/features/shell/main_shell.dart';
import 'package:e_medrese/presentation/features/tasks/chest_page.dart';
import 'package:e_medrese/presentation/features/tasks/ranking_page.dart';
import 'package:e_medrese/presentation/features/tasks/score_history_page.dart';
import 'package:e_medrese/presentation/features/tasks/star_view.dart';
import 'package:e_medrese/presentation/features/tasks/task_page.dart';
import 'package:e_medrese/presentation/features/tasks/tasks_tab_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'shots.dart';

// Dönem Salı 22.12'de başladı, bugün Cumartesi 26.12.
final _today = DateTime.utc(2026, 12, 26);
final _start = DateTime.utc(2026, 12, 22);
final _program = TaskProgram(startDate: DateTime.utc(2026, 12), active: true);
const _medrese = Medrese(
  id: 'm1',
  name: 'Süleymaniye Medresesi',
  description: '',
  inviteCode: 'AB12CD34',
  myRole: MemberRole.student,
);
const _teacher = Medrese(
  id: 'm1',
  name: 'Süleymaniye Medresesi',
  description: '',
  inviteCode: 'AB12CD34',
  myRole: MemberRole.teacher,
);

TaskEntry _e(String task, int daysAgo, {int item = 0, num value = 1}) =>
    TaskEntry(
      studentId: 'u1',
      taskId: task,
      day: _today.subtract(Duration(days: daysAgo)),
      item: item,
      value: value,
    );

final _week = [
  for (var i = 0; i < 3; i++) _e('namaz', 0, item: i),
  for (final d in [1, 3, 4])
    for (var i = 0; i < 5; i++) _e('namaz', d, item: i),
  _e('kitap', 0, value: 12),
  _e('kitap', 1, value: 22),
  _e('risale', 1, value: 6),
];

WeeklyScore _score(
  String id,
  String name,
  num total, {
  int weeksAgo = 1,
  bool opened = true,
  String note = '',
}) => WeeklyScore(
  studentId: id,
  studentName: name,
  periodStart: _start.subtract(Duration(days: 7 * weeksAgo)),
  total: total,
  details: {
    'namaz': 22.14,
    'risale': 25,
    'ders': 30,
    'cuz': 20,
    'kitap': total - 97.14,
    'uyum': 0,
  },
  opened: opened,
  note: note,
);

void main() {
  late FakeTaskRepository tasks;
  late FakeRewardRepository rewards;
  late FakeJourneyRepository journey;

  Future<List<Override>> overrides({
    DateTime? clock,
    Medrese medrese = _medrese,
    String city = 'İstanbul',
  }) async => [
    ...pushOverrides(
      rewards: rewards,
      journey: journey,
      profile: FakeProfileRepository(name: 'Zeynep Kaya'),
      courses: FakeCourseRepository()
        ..assignmentList.add(
          CourseAssignment(
            medreseId: 'm1',
            medreseName: 'Süleymaniye Medresesi',
            courseId: 'c1',
            createdAt: DateTime(2026, 12, 20),
          ),
        ),
    ),
    sessionProvider.overrideWith((ref) => Stream.value(testSession)),
    medreseRepositoryProvider.overrideWithValue(
      FakeMedreseRepository()..medreses.add(medrese),
    ),
    taskRepositoryProvider.overrideWithValue(tasks),
    todayProvider.overrideWithValue(_today),
    clockProvider.overrideWithValue(
      () => clock ?? DateTime(2026, 12, 26, 16, 30),
    ),
    await prefsOverride({'city': city}),
  ];

  setUp(() {
    tasks = FakeTaskRepository(taskProgram: _program)..entryList.addAll(_week);
    journey = FakeJourneyRepository()
      ..entryList.addAll([
        ..._week,
        for (var d = 6; d < 24; d++) ...[
          for (var i = 0; i < 5; i++) _e('namaz', d, item: i),
          _e('cuz', d, value: 10),
        ],
      ]);
    rewards = FakeRewardRepository()
      ..rewardList.addAll(const [
        Reward(
          id: 'r1',
          title: 'Kitap hediyesi',
          description: 'İstediğin bir kitap',
          points: 300,
        ),
        Reward(id: 'r2', title: 'Hocayla gezi', description: '', points: 1000),
      ])
      ..myGoal = RewardGoal(
        rewardId: 'r2',
        deadline: DateTime.utc(2027, 2, 22),
      );
    tasks.scoreList.addAll([
      _score('s1', 'Ahmet Yılmaz', 182),
      _score('u1', 'Zeynep Kaya', 164.28, note: 'Bu hafta çok gayretliydin.'),
      _score('s2', 'Elif Demir', 150),
      _score('s3', 'Yusuf Aydın', 141.4),
      _score('s4', 'Hatice Nur Şahinoğulları', 120),
      _score('u1', 'Zeynep Kaya', 210, weeksAgo: 2, opened: false),
    ]);
  });

  testWidgets('bugün', (tester) async {
    for (final (name, dark, size, scale, hour) in [
      ('ogrenci_bugun', false, const Size(392, 1300), 1.0, 16),
      ('ogrenci_bugun_koyu', true, const Size(392, 1300), 1.0, 20),
      ('ogrenci_bugun_dar', false, const Size(360, 740), 1.3, 13),
      ('ogrenci_bugun_dar_uzun', false, const Size(360, 1800), 1.3, 18),
    ]) {
      await shot(
        tester,
        name,
        const TasksTabPage(),
        overrides: await overrides(clock: DateTime(2026, 12, 26, hour, 30)),
        dark: dark,
        size: size,
        textScale: scale,
      );
    }
    await shot(
      tester,
      'ogrenci_menulu_sehirsiz',
      const MainShell(),
      overrides: await overrides(city: ''),
    );
  });

  testWidgets('görev sayfaları', (tester) async {
    for (final (id, dark, scale) in [
      ('kitap', false, 1.0),
      ('kitap', true, 1.0),
      ('cuz', false, 1.3),
      ('namaz', false, 1.0),
      ('namaz', true, 1.3),
      ('cevsen', false, 1.0),
      ('ders', false, 1.0),
      ('uyum', false, 1.0),
    ]) {
      await shot(
        tester,
        'ogrenci_gorev_$id${dark ? '_koyu' : ''}',
        TaskPage(
          medrese: _medrese,
          task: testTasks.firstWhere((t) => t.id == id),
          program: _program,
        ),
        overrides: await overrides(),
        dark: dark,
        size: scale > 1 ? const Size(360, 740) : const Size(392, 850),
        textScale: scale,
      );
    }
  });

  testWidgets('yolculuk, sıralama, geçmiş, ödüller', (tester) async {
    for (final (name, page) in <(String, Widget)>[
      ('yolculuk', const JourneyPage()),
      ('siralama', const RankingPage(medrese: _medrese)),
      ('gecmis', const ScoreHistoryPage(medrese: _medrese)),
      ('oduller', const RewardsPage(medrese: _medrese)),
      (
        'hedef',
        GoalPage(
          medrese: _medrese,
          reward: rewards.rewardList[1],
          current: rewards.myGoal,
        ),
      ),
    ]) {
      await shot(
        tester,
        'ogrenci_$name',
        page,
        overrides: await overrides(),
        size: Size(392, name == 'yolculuk' ? 1700 : 850),
      );
      await shot(
        tester,
        'ogrenci_${name}_koyu_dar',
        page,
        overrides: await overrides(),
        dark: true,
        size: const Size(360, 740),
        textScale: 1.3,
      );
    }
    await rewards.requestReward('r1');
    await shot(
      tester,
      'ogrenci_odul_istekleri',
      const RewardRequestsPage(medrese: _teacher),
      overrides: await overrides(medrese: _teacher),
      size: const Size(360, 740),
      textScale: 1.3,
    );
  });

  testWidgets('sandık', (tester) async {
    final page = ChestPage(
      medrese: _medrese,
      periodStart: _start.subtract(const Duration(days: 7)),
    );
    await shot(
      tester,
      'ogrenci_yildiz',
      page,
      overrides: await overrides(),
      before: () async {
        await tester.tap(find.byType(StarView));
      },
    );
    await shot(
      tester,
      'ogrenci_yildiz_acik',
      page,
      overrides: await overrides(),
      size: const Size(360, 740),
      textScale: 1.3,
      before: () async {
        for (var i = 0; i < 3; i++) {
          await tester.tap(find.byType(StarView));
          await tester.pumpAndSettle();
        }
        await tester.pump(const Duration(seconds: 10));
      },
    );
  });
}
