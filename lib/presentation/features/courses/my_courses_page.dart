import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/course_repository.dart';
import 'package:e_medrese/domain/entities/course.dart';
import 'package:e_medrese/presentation/features/courses/online_medrese_page.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/presentation/widgets/result_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Kullanıcının başladığı kurslar: devam edenler (son izlenen başta) ve
/// bitirdikleri.
class MyCoursesPage extends ConsumerWidget {
  /// Kurslarım sayfası.
  const MyCoursesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final loaded = ref.watch(coursesProvider);
    final courses = switch (loaded) {
      AsyncData(value: Ok(:final value)) => value,
      _ => const <Course>[],
    };
    final progress = switch (ref.watch(lessonProgressProvider)) {
      AsyncData(value: Ok(:final value)) => value,
      _ => const <String, LessonProgress>{},
    };
    final started =
        [
            for (final c in courses) CourseProgress(c, progress),
          ].where((p) => p.started).toList()
          ..sort((a, b) => b.lastWatched!.compareTo(a.lastWatched!));
    final going = started.where((p) => !p.finished).toList();
    final done = started.where((p) => p.finished).toList();
    // Kaydedilip henüz başlanmayanlar; başlanınca "Devam edenler"e geçer.
    final byId = {for (final c in courses) c.id: c};
    final savedIds = switch (ref.watch(savedCoursesProvider)) {
      AsyncData(value: Ok(:final value)) => value,
      _ => const <String>[],
    };
    final saved = [
      for (final id in savedIds)
        if (byId[id] case final c? when !CourseProgress(c, progress).started) c,
    ];
    final lessonsDone = progress.values.where((p) => p.completed).length;
    final watchedSeconds = progress.values.fold<int>(
      0,
      (s, p) => s + p.watchedSeconds,
    );

    Widget card(CourseProgress p) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: CourseCard(progress: p),
    );
    Future<void> refresh() async {
      ref
        ..invalidate(coursesProvider)
        ..invalidate(lessonProgressProvider)
        ..invalidate(savedCoursesProvider);
      await ref.read(lessonProgressProvider.future);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Kurslarım')),
      body: started.isEmpty && saved.isEmpty
          ? ResultListView<Course>(
              value: switch (loaded) {
                AsyncData(value: Ok()) => const AsyncData(Ok([])),
                _ => loaded,
              },
              onRefresh: refresh,
              emptyIcon: Icons.play_lesson_outlined,
              emptyText:
                  'Henüz bir kursa başlamadın. Dersler sekmesinden bir kurs '
                  'seç; sonra izlemek istediklerini kurs sayfasındaki yer '
                  'imiyle kaydedebilirsin.',
              itemBuilder: (_, _) => const SizedBox.shrink(),
            )
          : RefreshIndicator(
              onRefresh: refresh,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  if (started.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                      child: Row(
                        children: [
                          Kandil(lit: lessonsDone > 0, size: 40),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lessonsDone == 0
                                      ? 'İlk dersin yolda'
                                      : '$lessonsDone ders bitirdin',
                                  style: theme.textTheme.headlineSmall,
                                ),
                                Text(
                                  'Toplam ${formatLength(watchedSeconds)} '
                                  'izledin.',
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (going.isNotEmpty)
                    const CourseSectionTitle('Devam edenler'),
                  for (final p in going) card(p),
                  if (saved.isNotEmpty)
                    const CourseSectionTitle('Kaydettiklerin'),
                  for (final c in saved) card(CourseProgress(c, progress)),
                  if (done.isNotEmpty)
                    const CourseSectionTitle('Bitirdiklerin'),
                  for (final p in done) card(p),
                ],
              ),
            ),
    );
  }
}
