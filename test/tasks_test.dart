import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/data/repositories/prayer_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/course.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/member.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:e_medrese/presentation/features/medrese/medrese_page.dart';
import 'package:e_medrese/presentation/features/tasks/ranking_page.dart';
import 'package:e_medrese/presentation/features/tasks/score_history_page.dart';
import 'package:e_medrese/presentation/features/tasks/star_view.dart';
import 'package:e_medrese/presentation/features/tasks/task_tracking_page.dart';
import 'package:e_medrese/presentation/features/tasks/tasks_tab_page.dart';
import 'package:e_medrese/presentation/features/teacher/teacher_today_page.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

// Bugün Çarşamba 28.10; dönem Salı 27.10'da başlıyor (27.10 – 02.11).
final _today = DateTime.utc(2026, 10, 28);
final _program = TaskProgram(
  startDate: DateTime.utc(2026, 10, 27),
  active: true,
);

Medrese _medrese(
  MemberRole role, {
  String id = 'm1',
  String name = 'Süleymaniye',
}) => Medrese(
  id: id,
  name: name,
  description: '',
  inviteCode: 'AB12CD34',
  myRole: role,
);

/// Yazmayı reddeden sunucu.
class _FailingTasks extends FakeTaskRepository {
  _FailingTasks({super.taskProgram});

  @override
  Future<Result<void, AppFailure>> setEntry({
    required String medreseId,
    required String studentId,
    required String taskId,
    required DateTime day,
    required int item,
    required num? value,
  }) async => const Err(ConnectionFailure());
}

void main() {
  late FakeTaskRepository tasks;
  late FakeMedreseRepository medreses;

  Future<void> pump(
    WidgetTester tester,
    Widget home, {
    TaskProgram? program,
    List<WeeklyScore> scores = const [],
    FakeConsentRepository? consent,
    FakeCourseRepository? courses,
    bool failing = false,
  }) async {
    tasks =
        (failing
              ? _FailingTasks(taskProgram: program)
              : FakeTaskRepository(taskProgram: program))
          ..scoreList.addAll(scores);
    // Bütün kartlar ve günler ekrana sığsın.
    tester.view.physicalSize = const Size(1080, 4000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          ...pushOverrides(consent: consent, courses: courses),
          sessionProvider.overrideWith((ref) => Stream.value(testSession)),
          medreseRepositoryProvider.overrideWithValue(medreses),
          taskRepositoryProvider.overrideWithValue(tasks),
          todayProvider.overrideWithValue(_today),
          clockProvider.overrideWithValue(() => DateTime(2026, 10, 28, 13)),
          await prefsOverride(),
        ],
        child: MaterialApp(home: home),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openTask(WidgetTester tester, String title) async {
    await tester.ensureVisible(find.text(title));
    await tester.pumpAndSettle();
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
  }

  Finder lamp(String label) => find.bySemanticsLabel(label);
  bool isLit(WidgetTester tester, String label) => tester
      .widget<Kandil>(
        find.descendant(of: lamp(label), matching: find.byType(Kandil)),
      )
      .lit;

  setUp(() => medreses = FakeMedreseRepository());

  testWidgets('tek medresenin hocasına kendi günü doğrudan açılır', (
    tester,
  ) async {
    medreses.medreses.add(_medrese(MemberRole.teacher));
    await pump(tester, const TasksTabPage(), program: _program);
    expect(find.byType(TeacherTodayPage), findsOneWidget);
  });

  testWidgets('başlatılmamış görevler öğrenciye yazılır', (tester) async {
    medreses.medreses.add(_medrese(MemberRole.student));
    await pump(tester, const TasksTabPage());
    expect(find.text('Hocan henüz görevleri başlatmadı.'), findsOneWidget);
  });

  testWidgets('öğrencinin bugününde kandiller ve bekleyen görevler', (
    tester,
  ) async {
    medreses.medreses.add(_medrese(MemberRole.student));
    await pump(tester, const TasksTabPage(), program: _program);

    expect(find.text('Bu dönem: 27.10 – 02.11'), findsOneWidget);
    // Dönem sürerken puan gösterilmez.
    expect(find.textContaining('puan'), findsNothing);
    for (final t in testTasks) {
      // Kurs görevi yalnız hocanın kurs verdiği medresede.
      expect(
        find.text(t.title),
        t.kind == TaskKind.course ? findsNothing : findsOneWidget,
      );
    }
    for (final vakit in testTasks.first.items) {
      expect(isLit(tester, vakit), isFalse);
    }
    // Çarşamba ders yok: bekleyen risale, cüz, kitap ve cevşen.
    expect(find.text('Sırada 4 görev var'), findsOneWidget);
    expect(find.text('Sonraki gün: 29.10 Perşembe'), findsOneWidget);
  });

  testWidgets('kandil yanar, beşincide kutlanır, yeniden dokununca söner', (
    tester,
  ) async {
    medreses.medreses.add(_medrese(MemberRole.student));
    await pump(tester, const TasksTabPage(), program: _program);
    // Art arda hızlı dokunuşlar kaybolmaz, sırayla yazılır.
    for (final vakit in ['Sabah', 'Öğle', 'İkindi', 'Akşam']) {
      await tester.tap(lamp(vakit));
    }
    await tester.pumpAndSettle();
    expect(tasks.calls, [for (var i = 0; i < 4; i++) 'namaz 28 $i 1']);
    expect(find.textContaining('son bir kandil kaldı'), findsOneWidget);
    expect(find.text('Bütün kandillerin yandı'), findsNothing);

    await tester.tap(lamp('Yatsı'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Bütün kandillerin yandı'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Bütün kandillerin yandı'), findsNothing);
    expect(isLit(tester, 'Yatsı'), isTrue);

    // Aç-kapa ters sırada ulaşmaz. Yatsı sönük: yeniden kutlanmasın.
    await tester.tap(lamp('Yatsı'));
    await tester.pumpAndSettle();
    await tester.tap(lamp('Sabah'));
    await tester.pump();
    await tester.tap(lamp('Sabah'));
    await tester.pump();
    await tester.tap(lamp('Sabah'));
    await tester.pumpAndSettle();
    expect(tasks.calls.skip(6), [
      'namaz 28 0 null',
      'namaz 28 0 1',
      'namaz 28 0 null',
    ]);
    expect(isLit(tester, 'Sabah'), isFalse);
  });

  testWidgets('kaydedilemeyen kandil söner, kutlanmaz', (tester) async {
    medreses.medreses.add(_medrese(MemberRole.student));
    await pump(tester, const TasksTabPage(), program: _program, failing: true);
    for (final vakit in testTasks.first.items) {
      await tester.tap(lamp(vakit));
    }
    await tester.pumpAndSettle();
    expect(find.text('İnternet bağlantısı yok.'), findsOneWidget);
    expect(find.text('Bütün kandillerin yandı'), findsNothing);
    expect(isLit(tester, 'Sabah'), isFalse);
  });

  testWidgets('hoca kurs verdiyse kurs görevi görünür, kurslara götürür', (
    tester,
  ) async {
    medreses.medreses.add(_medrese(MemberRole.student));
    final courses = FakeCourseRepository()
      ..assignmentList.add(
        CourseAssignment(
          medreseId: 'm1',
          medreseName: 'Süleymaniye',
          courseId: 'c1',
          createdAt: DateTime(2026, 10, 27),
        ),
      );
    await pump(
      tester,
      const TasksTabPage(),
      program: _program,
      courses: courses,
    );
    expect(find.text('Kurs derslerinle'), findsOneWidget);
    await openTask(tester, 'Online kurs');
    expect(find.text('Online kurslar'), findsOneWidget);
  });

  testWidgets('açık rıza yoksa görevler yerine rıza istenir', (tester) async {
    medreses.medreses.add(_medrese(MemberRole.student));
    final consent = FakeConsentRepository(given: false);
    await pump(
      tester,
      const TasksTabPage(),
      program: _program,
      consent: consent,
    );
    expect(lamp('Sabah'), findsNothing);

    await tester.tap(find.textContaining('açık rıza ver'));
    await tester.pumpAndSettle();
    expect(find.text('Görev takibi rızası'), findsOneWidget);
    // Onay kutusu işaretlenmeden rıza verilemez.
    await tester.tap(find.text('Rıza ver'));
    await tester.pumpAndSettle();
    expect(consent.calls, isEmpty);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('Rıza ver'));
    await tester.pumpAndSettle();
    expect(consent.calls, ['give']);
    expect(lamp('Sabah'), findsOneWidget);
  });

  testWidgets('program yoksa ya da hocaysa kandil yok', (tester) async {
    medreses.medreses.add(_medrese(MemberRole.student));
    await pump(tester, const TasksTabPage());
    expect(lamp('Sabah'), findsNothing);

    medreses = FakeMedreseRepository()
      ..medreses.add(_medrese(MemberRole.teacher));
    await pump(tester, const TasksTabPage(), program: _program);
    expect(lamp('Sabah'), findsNothing);
  });

  testWidgets('namaz vakti işaretlenir, gelecek günler kapalı', (tester) async {
    medreses.medreses.add(_medrese(MemberRole.student));
    await pump(tester, const TasksTabPage(), program: _program);
    await openTask(tester, 'Namaz');

    // Bugün açık, dün kilitli; gelecek günlerin kandili yok.
    expect(lamp('Sabah'), findsNWidgets(2));
    expect(find.byTooltip('Bu gün geçti; değiştirilemez.'), findsOneWidget);
    await tester.tap(lamp('Sabah').last);
    await tester.pumpAndSettle();
    expect(tasks.calls, isEmpty);

    await tester.tap(lamp('Sabah').first);
    await tester.pumpAndSettle();
    expect(tasks.calls, ['namaz 28 0 1']);

    await tester.tap(lamp('Sabah').first);
    await tester.pumpAndSettle();
    expect(tasks.calls.last, 'namaz 28 0 null');
  });

  testWidgets('ders yalnızca Salı ve Perşembe', (tester) async {
    medreses.medreses.add(_medrese(MemberRole.student));
    await pump(tester, const TasksTabPage(), program: _program);
    await openTask(tester, 'Derse katılım');

    expect(find.text('27.10 Salı'), findsOneWidget);
    expect(find.text('29.10 Perşembe'), findsOneWidget);
    expect(find.textContaining('Çarşamba'), findsNothing);
  });

  testWidgets('risale hazır seçenek ve elle sayfa', (tester) async {
    medreses.medreses.add(_medrese(MemberRole.student));
    await pump(tester, const TasksTabPage(), program: _program);
    await openTask(tester, 'Risale-i Nur okuma');

    // Dün (27.10) geçti: seçilemez, bugün açık kalır.
    expect(find.byTooltip('Bu gün geçti; değiştirilemez.'), findsOneWidget);
    await tester.tap(find.text('27.10 Salı'));
    await tester.pumpAndSettle();
    expect(find.text('Bugün kaç sayfa?'), findsOneWidget);

    await tester.tap(find.text('Okudum (3 sayfa)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(tasks.calls, ['risale 28 0 3']);

    await tester.enterText(find.byType(TextField), '10');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(tasks.calls.last, 'risale 28 0 10');
  });

  testWidgets('kaydetmeden çıkınca sayfa kaydedilir, hedefte kutlanır', (
    tester,
  ) async {
    medreses.medreses.add(_medrese(MemberRole.student));
    await pump(tester, const TasksTabPage(), program: _program);
    await openTask(tester, 'Risale-i Nur okuma');

    await tester.ensureVisible(find.text('+10'));
    await tester.pump();
    await tester.tap(find.text('+10'));
    await tester.tap(find.text('+10'));
    await tester.tap(find.byTooltip('Bir sayfa ekle'));
    await tester.pump();
    await tester.pageBack();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Haftalık hedefin tamam'), findsWidgets);
    await tester.pumpAndSettle();
    expect(tasks.calls, ['risale 28 0 21']);
    // Sayfa kapandı, bugünde görev bitmiş görünür.
    expect(find.text('Bugün 21 sayfa. Bu hafta 21 / 21'), findsOneWidget);
  });

  testWidgets('kaydedilemeyen sayfa çıkarken sorulur, silinmez', (
    tester,
  ) async {
    medreses.medreses.add(_medrese(MemberRole.student));
    await pump(tester, const TasksTabPage(), program: _program, failing: true);
    await openTask(tester, 'Risale-i Nur okuma');
    await tester.tap(find.text('+5'));
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Kaydedilemedi'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '5'), findsOneWidget);
  });

  testWidgets('hoca öğrencinin geçmiş gününü düzeltir', (tester) async {
    medreses.memberList.add(
      Member(
        userId: 's1',
        name: 'Ali',
        role: MemberRole.student,
        joinedAt: _today,
      ),
    );
    await pump(
      tester,
      TaskTrackingPage(medrese: _medrese(MemberRole.teacher)),
      program: _program,
    );
    await tester.tap(find.byTooltip('İşaretleri düzelt'));
    await tester.pumpAndSettle();
    await openTask(tester, 'Risale-i Nur okuma');

    expect(find.byTooltip('Bu gün geçti; değiştirilemez.'), findsNothing);
    await tester.tap(find.text('27.10 Salı'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Okudum (3 sayfa)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(tasks.calls, ['risale 27 0 3']);
    expect(tasks.entryList.single.studentId, 's1');
  });

  testWidgets('cevşen haftada bir kez kaç kez bitirildiği işaretlenir', (
    tester,
  ) async {
    medreses.medreses.add(_medrese(MemberRole.student));
    await pump(tester, const TasksTabPage(), program: _program);
    expect(find.text('Bu hafta bekliyor'), findsOneWidget);
    await openTask(tester, 'Cevşen okuma');

    expect(find.text('Bu hafta kaç kez bitirdin?'), findsOneWidget);
    expect(find.byType(Kandil), findsNWidgets(3));
    await tester.tap(find.text('2 kez'));
    await tester.pumpAndSettle();
    expect(isLit(tester, '1 kez'), isTrue);
    expect(isLit(tester, '3 kez'), isFalse);
    // Dönemin ilk gününe (27.10) yazılır.
    expect(tasks.calls, ['cevsen 27 0 2']);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Bu hafta yapıldı'), findsOneWidget);
  });

  testWidgets('öğrenci uyum görevini görür ama işaretleyemez', (tester) async {
    medreses.medreses.add(_medrese(MemberRole.student));
    await pump(tester, const TasksTabPage(), program: _program);
    expect(find.text('Hocan değerlendirir'), findsOneWidget);
    await openTask(tester, 'Uyum');

    expect(find.textContaining('Bu puanı hocan verir'), findsOneWidget);
    expect(find.byType(Kandil), findsNothing);
    expect(find.byType(TextField), findsNothing);
  });

  WeeklyScore score(
    String id,
    String name,
    num total, {
    bool opened = false,
    int day = 21,
    String note = '',
  }) => WeeklyScore(
    studentId: id,
    studentName: name,
    periodStart: DateTime.utc(2026, 10, day),
    total: total,
    details: {'namaz': 25, 'cuz': 60, 'kitap': total - 85},
    opened: opened,
    note: note,
  );

  // Dönem 21.10'da başlamış: 21–27 bitti, sandık bugün (28.10) açılır.
  final chestProgram = TaskProgram(
    startDate: DateTime.utc(2026, 10, 21),
    active: true,
  );

  testWidgets('dönem bitince sandık açılır, puanlar sayılır', (tester) async {
    medreses.medreses.add(_medrese(MemberRole.student));
    await pump(
      tester,
      const TasksTabPage(),
      program: chestProgram,
      scores: [score('u1', 'Ben', 88.5714)],
    );

    await openTask(tester, 'Haftalık puanın hazır');
    expect(find.text('Açmak için 3 kez dokun'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byType(StarView));
      await tester.pumpAndSettle();
    }

    expect(tasks.calls, ['open 21']);
    expect(find.text('+25'), findsOneWidget);
    expect(find.text('+60'), findsOneWidget);
    expect(find.text('+3,57'), findsOneWidget);
    expect(find.text('88,57 puan'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Haftalık puanın hazır'), findsNothing);
  });

  testWidgets('sandıkta hocanın uyum puanı ve notu gösterilir', (tester) async {
    medreses.medreses.add(_medrese(MemberRole.student));
    await pump(
      tester,
      const TasksTabPage(),
      program: chestProgram,
      scores: [score('u1', 'Ben', 105, note: 'Bu hafta çok gayretliydin.')],
    );
    tasks.scoreList[0] = WeeklyScore(
      studentId: 'u1',
      studentName: 'Ben',
      periodStart: DateTime.utc(2026, 10, 21),
      total: 105,
      details: {'namaz': 25, 'cuz': 60, 'uyum': 20},
      opened: false,
      note: 'Bu hafta çok gayretliydin.',
    );

    await openTask(tester, 'Haftalık puanın hazır');
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byType(StarView));
      await tester.pumpAndSettle();
    }

    expect(find.text('Hocan verdi'), findsOneWidget);
    expect(find.text('+20'), findsOneWidget);
    expect(find.text('Hocanın notu'), findsOneWidget);
    expect(find.text('20 / 25'), findsOneWidget);
    expect(find.text('Bu hafta çok gayretliydin.'), findsOneWidget);
    // Notun gecikmeli animasyonu bitsin.
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('açılmış sandık ve süren dönem kartı göstermez', (tester) async {
    medreses.medreses.add(_medrese(MemberRole.student));
    await pump(
      tester,
      const TasksTabPage(),
      program: chestProgram,
      scores: [score('u1', 'Ben', 88.5714, opened: true)],
    );
    expect(find.text('Haftalık puanın hazır'), findsNothing);

    // Dönemin ortası (27.10 başlangıçlı programda 28.10).
    await pump(
      tester,
      const TasksTabPage(),
      program: _program,
      scores: [score('u1', 'Ben', 88.5714)],
    );
    expect(find.text('Haftalık puanın hazır'), findsNothing);
  });

  testWidgets('sıralama dönem seçilerek görülür', (tester) async {
    await pump(
      tester,
      RankingPage(medrese: _medrese(MemberRole.student)),
      scores: [
        score('s9', 'Veli', 95),
        score('u1', 'Ben', 88.5714),
        score('u1', 'Ben', 100, day: 14),
      ],
    );
    // İki kişi: birinci sağda ve daha yüksekte, ikinci solda.
    final first = tester.getTopLeft(find.text('Veli'));
    final second = tester.getTopLeft(find.text('Ben (sen)'));
    expect(first.dx, greaterThan(second.dx));
    expect(first.dy, lessThan(second.dy));
    expect(find.text('3'), findsNothing);
    expect(find.text('88,57 puan'), findsOneWidget);

    await tester.ensureVisible(find.text('14.10 – 20.10'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('14.10 – 20.10'));
    await tester.pumpAndSettle();
    expect(find.text('100 puan'), findsOneWidget);
    expect(find.text('Veli'), findsNothing);
  });

  testWidgets('dördüncü ve sonrası sıra numarasıyla listelenir', (
    tester,
  ) async {
    await pump(
      tester,
      RankingPage(medrese: _medrese(MemberRole.student)),
      scores: [
        for (final (i, name) in ['Ali', 'Veli', 'Can', 'Ece'].indexed)
          score('s$i', name, 100 - i),
        score('u1', 'Ben', 90),
      ],
    );
    final names = tester
        .widgetList<ListTile>(find.byType(ListTile))
        .map((t) => (t.title! as Text).data)
        .toList();
    expect(names, ['Ece', 'Ben (sen)']);
    expect(find.text('5'), findsOneWidget);
  });

  testWidgets('geçmişte açılmayan sandık belirtilir', (tester) async {
    await pump(
      tester,
      ScoreHistoryPage(medrese: _medrese(MemberRole.student)),
      scores: [score('u1', 'Ben', 88.5714), score('s9', 'Veli', 95)],
    );
    expect(find.text('88,57 puan'), findsOneWidget);
    expect(find.text('95 puan'), findsNothing);
    expect(find.textContaining('otomatik aktarıldı'), findsOneWidget);
  });

  testWidgets('hoca görevleri başlatır, puanları dönem içinde görmez', (
    tester,
  ) async {
    medreses.memberList.addAll([
      Member(
        userId: 'u1',
        name: 'Hoca',
        role: MemberRole.owner,
        joinedAt: _today,
      ),
      Member(
        userId: 's1',
        name: 'Ali',
        role: MemberRole.student,
        joinedAt: _today,
      ),
    ]);
    await pump(tester, MedresePage(medrese: _medrese(MemberRole.owner)));
    await openTask(tester, 'Görev takibi');

    await tester.tap(find.widgetWithText(FilledButton, 'Görevleri başlat'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Başlat'));
    await tester.pumpAndSettle();
    expect(tasks.calls, ['start']);
    expect(find.text('Ali'), findsOneWidget);
    expect(find.textContaining(' puan'), findsNothing);
    expect(find.text('Uyum verilmedi'), findsOneWidget);

    await tester.tap(find.byTooltip('Uyum puanı ver'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 25'), findsOneWidget);
    tester.widget<Slider>(find.byType(Slider)).onChanged!(20);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Aferin');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(tasks.calls.last, 'uyum s1 20 Aferin');
    expect(find.text('Uyum: 20/25'), findsOneWidget);
  });

  testWidgets('hoca görevleri durdurur, devam ettirir ve bitirir', (
    tester,
  ) async {
    await pump(
      tester,
      TaskTrackingPage(medrese: _medrese(MemberRole.teacher)),
      program: _program,
    );

    Future<void> press(String tooltip, String action) async {
      await tester.tap(find.byTooltip(tooltip));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, action));
      await tester.pumpAndSettle();
    }

    await press('Görevleri durdur', 'Durdur');
    expect(find.textContaining('Görevler durduruldu'), findsOneWidget);
    expect(find.byTooltip('Görevleri bitir'), findsOneWidget);

    await press('Görevlere devam et', 'Devam et');
    expect(find.textContaining('Görevler durduruldu'), findsNothing);

    await press('Görevleri bitir', 'Bitir');
    expect(tasks.calls, ['pause', 'resume', 'finish']);
    expect(
      find.widgetWithText(FilledButton, 'Görevleri başlat'),
      findsOneWidget,
    );
  });
}
