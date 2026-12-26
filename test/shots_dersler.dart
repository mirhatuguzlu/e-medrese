import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/app_notification.dart';
import 'package:e_medrese/domain/entities/course.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/presentation/features/auth/login_page.dart';
import 'package:e_medrese/presentation/features/courses/certificate_page.dart';
import 'package:e_medrese/presentation/features/courses/course_page.dart';
import 'package:e_medrese/presentation/features/courses/course_reviews_page.dart';
import 'package:e_medrese/presentation/features/courses/course_search_page.dart';
import 'package:e_medrese/presentation/features/courses/icazet_page.dart';
import 'package:e_medrese/presentation/features/courses/lesson_discussion_page.dart';
import 'package:e_medrese/presentation/features/courses/lesson_notes_page.dart';
import 'package:e_medrese/presentation/features/courses/lesson_quiz_page.dart';
import 'package:e_medrese/presentation/features/courses/my_courses_page.dart';
import 'package:e_medrese/presentation/features/legal/insight_consent_page.dart';
import 'package:e_medrese/presentation/features/legal/task_consent_page.dart';
import 'package:e_medrese/presentation/features/notifications/notifications_page.dart';
import 'package:e_medrese/presentation/features/settings/settings_page.dart';
import 'package:e_medrese/presentation/features/shell/main_shell.dart';
import 'package:e_medrese/presentation/features/update/update_required_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'shots.dart';

const _questions = [
  LessonQuestion(
    id: 'q1',
    lessonId: 'a1',
    position: 1,
    question: 'İmanın şartı kaçtır?',
    options: ['Beş', 'Altı', 'Yedi'],
    answer: 1,
    explanation: 'Amentüde geçen altı esas imanın şartlarıdır.',
  ),
  LessonQuestion(
    id: 'q2',
    lessonId: 'a1',
    position: 2,
    question: 'Tevhid ne demektir?',
    options: ["Allah'ı bir bilmek", 'Zekât vermek'],
    answer: 0,
    explanation: '',
  ),
];

Course _c(
  String id,
  String title,
  String teacher,
  CourseCategory category,
  List<String> lessons, {
  CourseLevel? level,
}) => Course(
  id: id,
  title: title,
  subtitle: '',
  description:
      'Her derste bir konu işlenir; ders sonunda tekrar soruları vardır.',
  teacher: teacher,
  category: category,
  coverUrl: '',
  level: level,
  outcomes: 'Konuyu kendi sözlerinle anlatırsın\nTemel kavramları tanırsın',
  lessons: [
    for (final (i, t) in lessons.indexed)
      Lesson(
        id: '$id${i + 1}',
        position: i + 1,
        section: i < 2 ? 'Giriş' : 'Esaslar',
        title: t,
        description: '',
        youtubeId: 'abcdefghij$i',
        durationSeconds: 840 + i * 60,
        questions: i == 0 ? _questions : const [],
      ),
  ],
);

final Course _akaid =
    _c('a', 'Temel Akaid', 'Mehmet Hoca', CourseCategory.akaid, [
      "Allah'a iman",
      'Meleklere ve kitaplara iman',
      'Peygamberlere iman ve Efendimizin hayatından örnekler',
      'Ahirete iman',
    ], level: CourseLevel.baslangic);

LessonProgress _p(String id, {bool done = true, int watched = 800}) =>
    LessonProgress(
      lessonId: id,
      positionSeconds: watched,
      watchedSeconds: watched,
      updatedAt: DateTime(2026, 12, done ? 20 : 24),
      completedAt: done ? DateTime(2026, 12, 20) : null,
    );

void main() {
  testWidgets('dersler', (tester) async {
    const student = Medrese(
      id: 'm1',
      name: 'Süleymaniye Medresesi',
      description: '',
      inviteCode: 'ABC',
      myRole: MemberRole.student,
    );
    final courses = FakeCourseRepository()
      ..courseList.addAll([
        _akaid,
        _c('b', 'Namaz ilmihali', 'Ahmet Hoca', CourseCategory.fikih, [
          'Abdest',
          'Namazın farzları',
          'Sehiv secdesi',
        ]),
        _c(
          'c',
          'Siyer-i Nebi: Mekke dönemi',
          'Yusuf Hoca',
          CourseCategory.siyer,
          ['Doğumu', 'Hicret'],
          level: CourseLevel.orta,
        ),
        _c('d', 'Hadis okumaları', '', CourseCategory.hadis, ['Niyet hadisi']),
      ])
      ..progressMap.addAll({
        'a1': _p('a1'),
        'a2': _p('a2', done: false, watched: 400),
        'd1': _p('d1'),
      })
      ..ratingMap['c'] = (average: 4.5, count: 12)
      ..assignmentList.addAll([
        for (final id in ['a', 'b'])
          CourseAssignment(
            medreseId: 'm1',
            medreseName: student.name,
            courseId: id,
            createdAt: DateTime(2026, 12),
            dueOn: DateTime(2026, 12, 30),
          ),
      ])
      ..reviewList.add(
        CourseReview(
          id: 'r1',
          rating: 5,
          body: 'Anlatımı sade, her dersi iki kez dinledim.',
          createdAt: DateTime(2026, 12, 6),
          mine: false,
        ),
      )
      ..commentList.add(
        LessonComment(
          id: 'k1',
          lessonId: 'a1',
          authorId: 'u2',
          authorName: 'Ayşe Demir',
          body: 'Bu kısmı biraz daha açar mısınız hocam?',
          createdAt: DateTime(2026, 12, 7, 9),
          seconds: 65,
        ),
      )
      ..noteList.add(
        LessonNote(
          id: 'n1',
          lessonId: 'a1',
          seconds: 187,
          body: 'Tevhidin üç kısmı; hocaya sor.',
          createdAt: DateTime(2026, 12, 7),
        ),
      );
    AppNotification n(
      String id,
      String kind,
      String title,
      String body,
      DateTime at, {
      bool read = true,
    }) => AppNotification(
      id: id,
      kind: kind,
      title: title,
      body: body,
      createdAt: at,
      read: read,
    );
    final notifications = FakeNotificationRepository()
      ..list.addAll([
        n(
          '1',
          'homework',
          'Yeni ödev: Nebe suresi',
          '1-16. ayetleri ezberle, cuma gününe kadar.',
          DateTime(2026, 12, 26, 14, 5),
          read: false,
        ),
        n(
          '2',
          'message',
          'Mehmet Hoca',
          'Bugünkü okuman çok güzeldi.',
          DateTime(2026, 12, 26, 9, 40),
          read: false,
        ),
        n(
          '3',
          'hatim',
          'Yeni hatim başladı',
          'Kendine bir cüz seç.',
          DateTime(2026, 12, 25, 20, 15),
        ),
        n(
          '4',
          'announcement',
          'Yeni duyuru: Cumartesi dersi saat 10.00',
          '',
          DateTime(2026, 12, 25, 18),
        ),
        n(
          '5',
          'reward',
          'Ödülün onaylandı',
          'Kitap seti seni bekliyor.',
          DateTime(2026, 12, 22, 12),
        ),
      ]);
    final o = [
      await prefsOverride(),
      ...pushOverrides(courses: courses, notifications: notifications),
      sessionProvider.overrideWith((ref) => Stream.value(testSession)),
      medreseRepositoryProvider.overrideWithValue(FakeMedreseRepository()),
      myMedresesProvider.overrideWith((ref) => const Ok([student])),
      todayProvider.overrideWithValue(DateTime(2026, 12, 26)),
    ];
    final done = CourseProgress(_akaid, {
      for (final l in _akaid.lessons) l.id: _p(l.id),
    });
    Future<void> tab(String name) => tester.tap(find.byTooltip(name));
    Future<void> answer(String option, String next) async {
      await tester.tap(find.text(option));
      await tester.pump();
      await tester.tap(find.text('Kontrol et'));
      await tester.pumpAndSettle();
      if (next.isEmpty) return;
      await tester.tap(find.text(next));
      await tester.pumpAndSettle();
    }

    final pages = <String, (Widget, Future<void> Function()?)>{
      'giris': (const LoginPage(), null),
      'sekme': (const MainShell(), () => tab('Dersler')),
      'kurs': (const CoursePage(courseId: 'a'), null),
      'kurslarim': (const MyCoursesPage(), null),
      'arama': (const CourseSearchPage(), null),
      'yorumlar': (CourseReviewsPage(progress: done), null),
      'tartisma': (
        LessonDiscussionPage(
          medrese: student,
          lesson: _akaid.lessons.first,
          seconds: 187,
        ),
        null,
      ),
      'notlar': (LessonNotesPage(lesson: _akaid.lessons.first), null),
      'soru': (
        LessonQuizPage(lesson: _akaid.lessons.first),
        () => answer('Beş', ''),
      ),
      'sonuc': (
        LessonQuizPage(lesson: _akaid.lessons.first),
        () async {
          await answer('Beş', 'Sonraki soru');
          await answer("Allah'ı bir bilmek", 'Sonucu gör');
        },
      ),
      'icazet': (IcazetPage(progress: done), null),
      'belge': (
        CertificatePage(
          progress: done,
          medreseName: student.name,
          icazet: IcazetRequest(
            id: 'abcdef12-3456',
            medreseId: 'm1',
            courseId: 'a',
            userId: 'u1',
            studentName: '',
            status: IcazetStatus.approved,
            note: '',
            decidedByName: 'Mehmet Yılmaz',
            createdAt: DateTime(2026, 12, 20),
            decidedAt: DateTime(2026, 12, 21),
          ),
        ),
        null,
      ),
      'profil': (const MainShell(), () => tab('Profil')),
      'ayarlar': (const SettingsPage(), null),
      'bildirim': (const NotificationsPage(), null),
      'guncelle': (const UpdateRequiredPage(), null),
      'riza': (const TaskConsentPage(), null),
      'analiz_riza': (const InsightConsentPage(), null),
    };
    for (final MapEntry(key: name, value: (page, before)) in pages.entries) {
      await shot(tester, 'dersler_$name', page, overrides: o, before: before);
      await shot(
        tester,
        'dersler_${name}_koyu',
        page,
        overrides: o,
        dark: true,
        before: before,
      );
      await shot(
        tester,
        'dersler_${name}_dar',
        page,
        overrides: o,
        size: const Size(360, 740),
        textScale: 1.3,
        before: before,
      );
      // Taşma hatası hangi sayfada, belli olsun.
      final error = tester.takeException();
      if (error != null) debugPrint('HATA $name: $error');
    }
  });
}
