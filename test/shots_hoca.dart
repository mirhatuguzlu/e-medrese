// Hoca sayfalarının ekran görüntüleri: flutter test test/shots_hoca.dart
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/feed_repository.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/data/repositories/prayer_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/chat.dart';
import 'package:e_medrese/domain/entities/homework.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/member.dart';
import 'package:e_medrese/domain/entities/reward.dart';
import 'package:e_medrese/domain/entities/student_insight.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:e_medrese/domain/entities/teacher_rank.dart';
import 'package:e_medrese/presentation/features/members/add_member_page.dart';
import 'package:e_medrese/presentation/features/members/member_page.dart';
import 'package:e_medrese/presentation/features/members/members_page.dart';
import 'package:e_medrese/presentation/features/tasks/student_entries_page.dart';
import 'package:e_medrese/presentation/features/tasks/task_tracking_page.dart';
import 'package:e_medrese/presentation/features/tasks/uyum_page.dart';
import 'package:e_medrese/presentation/features/teacher/student_insight_page.dart';
import 'package:e_medrese/presentation/features/teacher/students_page.dart';
import 'package:e_medrese/presentation/features/teacher/teacher_rank_page.dart';
import 'package:e_medrese/presentation/features/teacher/teacher_today_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'shots.dart';

final _today = DateTime.utc(2026, 12, 26);
final _program = TaskProgram(
  startDate: DateTime.utc(2026, 12, 1),
  active: true,
);

Member _member(String id, String name, MemberRole role) => Member(
  userId: id,
  name: name,
  role: role,
  joinedAt: DateTime(2026, 10, 28, 14, 5),
);

final _students = [
  for (final (i, n) in const [
    'Ahmet Yıldız',
    'Zeynep Çelik',
    'Muhammed Emin Karaosmanoğlu',
    'Elif Şahin',
    'Ömer Faruk Güneş',
    'Hatice Işık',
    'Yusuf Demir',
  ].indexed)
    _member('s$i', n, MemberRole.student),
];

StudentInsight _insight({
  required int marked,
  required int markedPrev,
  int visits = 24,
  int weekend = 7,
  int? last = 0,
  Map<VisitSlot, int> slots = const {VisitSlot.seher: 18, VisitSlot.aksam: 9},
  List<int> namaz = const [6, 10, 11, 12, 13],
  (int, int, int) homework = (4, 4, 0),
}) => StudentInsight(
  daysKnown: 40,
  visitDays: visits,
  weekendDays: weekend,
  lastVisit: last,
  slots: {for (final s in VisitSlot.values) s: slots[s] ?? 0},
  possible: 14,
  possiblePrev: 11,
  marked: marked,
  markedPrev: markedPrev,
  lastMark: last,
  namaz: namaz,
  tasks: const {
    'risale': (now: 60, prev: 28, days: 12),
    'cuz': (now: 20, prev: 20, days: 4),
  },
  homeworkGiven: homework.$1,
  homeworkDone: homework.$2,
  homeworkLate: homework.$3,
);

List<Override> _data({TaskProgram? program, bool empty = false}) => [
  ...pushOverrides(
    profile: FakeProfileRepository(name: 'Mehmet Akif'),
    insight: FakeInsightRepository()
      ..insightMap.addAll({
        if (!empty) ...{
          's0': _insight(marked: 13, markedPrev: 10),
          's1': _insight(
            marked: 4,
            markedPrev: 10,
            slots: {VisitSlot.gece: 14},
          ),
          's2': _insight(marked: 8, markedPrev: 6, weekend: 14),
          's3': _insight(marked: 0, markedPrev: 6, visits: 5, last: 16),
          's4': _insight(marked: 8, markedPrev: 3),
          's5': _insight(marked: 12, markedPrev: 9, homework: (5, 1, 4)),
          's6': null,
        },
      }),
    rank: FakeTeacherRankRepository()
      ..rankMap.addAll({'u1': TeacherRank.muderris, 'u2': TeacherRank.mulazim})
      ..progress = const TeacherProgress(
        points: 560,
        rank: TeacherRank.muderris,
        levelAt: 300,
        nextAt: 700,
        week: 38,
        sources: {
          TeacherSource.gorev: 412,
          TeacherSource.odev: 115,
          TeacherSource.hatim: 24,
          TeacherSource.kurs: 9,
        },
      ),
    homework: FakeHomeworkRepository()
      ..homeworkList.addAll([
        if (!empty)
          Homework(
            id: 'h1',
            kind: HomeworkKind.ezber,
            title: 'Fil suresi',
            body: '',
            createdAt: DateTime(2026, 12, 20),
            submissions: const [
              HomeworkSubmission(
                studentId: 's0',
                state: HomeworkState.submitted,
              ),
              HomeworkSubmission(
                studentId: 's4',
                state: HomeworkState.submitted,
              ),
            ],
          ),
      ]),
    chat: FakeChatRepository()
      ..chatList.addAll([
        if (!empty)
          Chat(
            id: 'c1',
            otherId: 's0',
            otherName: 'Ahmet',
            lastBody: 'Hocam',
            lastAt: DateTime(2026, 12, 26),
            lastMine: false,
            unread: 3,
          ),
      ]),
    rewards: FakeRewardRepository()
      ..claimList.addAll([
        if (!empty)
          RewardClaim(
            id: 'r1',
            rewardId: 'x',
            studentId: 's4',
            studentName: 'Ömer Faruk',
            title: 'Kitap',
            points: 100,
            requestedAt: DateTime(2026, 12, 25),
          ),
      ]),
  ),
  sessionProvider.overrideWith((ref) => Stream.value(testSession)),
  todayProvider.overrideWithValue(_today),
  clockProvider.overrideWithValue(() => DateTime(2026, 12, 26, 18, 30)),
  medreseRepositoryProvider.overrideWithValue(
    FakeMedreseRepository()
      ..memberList.addAll([
        _member('u1', 'Mehmet Akif', MemberRole.owner),
        _member('u2', 'Abdullah Tüfekçioğlu', MemberRole.teacher),
        if (!empty) ..._students,
      ]),
  ),
  feedRepositoryProvider.overrideWithValue(FakeFeedRepository()),
  taskRepositoryProvider.overrideWithValue(
    FakeTaskRepository(taskProgram: program)
      ..grades['s0'] = const UyumGrade(
        studentId: 's0',
        points: 20,
        note: 'Derslerde çok dikkatli.',
      )
      ..entryList.addAll([
        for (final s in ['s0', 's1', 's4', 's5'])
          TaskEntry(
            studentId: s,
            taskId: 'namaz',
            day: _today,
            item: 0,
            value: 1,
          ),
      ]),
  ),
];

void main() {
  testWidgets('hoca', (tester) async {
    // Rütbe görülmüş sayılır; kutlama ayrı çekilir.
    final seen = await prefsOverride({'local.u1.rank.m1': '2'});
    final full = [..._data(program: _program), seen];
    const m = testMedrese;

    for (final (suffix, dark, size, scale) in [
      ('', false, const Size(392, 1500), 1.0),
      ('_koyu', true, const Size(392, 1500), 1.0),
      ('_dar', false, const Size(360, 740), 1.3),
      ('_dar_uzun', false, const Size(360, 2200), 1.3),
    ]) {
      for (final (name, page) in <(String, Widget)>[
        ('bugun', const TeacherTodayPage(medrese: m)),
        ('talebeler', const StudentsPage(medrese: m)),
        ('talebe', StudentInsightPage(medrese: m, student: _students[0])),
        ('izinsiz', StudentInsightPage(medrese: m, student: _students[6])),
        ('rutbe', const TeacherRankPage(medrese: m)),
        ('uyeler', const MembersPage(medrese: m)),
        ('uye', MemberPage(medrese: m, member: _students[2])),
        ('uye_ekle', const AddMemberPage(medrese: m)),
        ('takip', const TaskTrackingPage(medrese: m)),
        (
          'duzelt',
          StudentEntriesPage(
            medrese: m,
            program: _program,
            studentId: 's0',
            studentName: 'Ahmet Yıldız',
          ),
        ),
        (
          'uyum',
          UyumPage(
            medrese: m,
            periodStart: DateTime.utc(2026, 12, 22),
            studentId: 's0',
            studentName: 'Ahmet Yıldız',
          ),
        ),
      ]) {
        await shot(
          tester,
          'hoca_$name$suffix',
          page,
          overrides: full,
          dark: dark,
          size: size,
          textScale: scale,
        );
      }
    }

    final fresh = [..._data(empty: true), seen];
    await shot(
      tester,
      'hoca_bugun_yeni',
      const TeacherTodayPage(medrese: m),
      overrides: fresh,
    );
    await shot(
      tester,
      'hoca_takip_yeni',
      const TaskTrackingPage(medrese: m),
      overrides: fresh,
      size: const Size(360, 740),
      textScale: 1.3,
    );
  });

  testWidgets('yeni rütbe bir kez kutlanır', (tester) async {
    final o = [
      ..._data(program: _program),
      await prefsOverride({'local.u1.rank.m1': '1'}),
    ];
    Future<void> open() async {
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: o,
          child: const MaterialApp(home: TeacherRankPage(medrese: testMedrese)),
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }

    await open();
    expect(find.text('Yeni rütben: Müderris'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Yeni rütben: Müderris'), findsNothing);
    await open();
    expect(find.text('Yeni rütben: Müderris'), findsNothing);
    await tester.pumpAndSettle();
  });
}
