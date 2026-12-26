import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/course_repository.dart';
import 'package:e_medrese/domain/entities/course.dart';
import 'package:e_medrese/presentation/features/courses/admin_courses_page.dart';
import 'package:e_medrese/presentation/features/courses/course_consent_page.dart';
import 'package:e_medrese/presentation/features/courses/course_cover.dart';
import 'package:e_medrese/presentation/features/courses/course_page.dart';
import 'package:e_medrese/presentation/features/courses/course_reviews_page.dart';
import 'package:e_medrese/presentation/features/courses/course_search_page.dart';
import 'package:e_medrese/presentation/features/courses/lesson_page.dart';
import 'package:e_medrese/presentation/features/courses/my_courses_page.dart';
import 'package:e_medrese/presentation/widgets/notification_bell.dart';
import 'package:e_medrese/presentation/widgets/result_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Dersler sekmesi: önce kaldığın yer, sonra hocanın verdikleri, sonra
/// kategoriye göre süzülen katalog.
class OnlineMedresePage extends ConsumerStatefulWidget {
  /// Online Medrese sayfası.
  const OnlineMedresePage({super.key});

  @override
  ConsumerState<OnlineMedresePage> createState() => _OnlineMedresePageState();
}

class _OnlineMedresePageState extends ConsumerState<OnlineMedresePage> {
  CourseCategory? _category;

  Future<void> _refresh() async {
    ref
      ..invalidate(coursesProvider)
      ..invalidate(lessonProgressProvider)
      ..invalidate(assignmentsProvider)
      ..invalidate(courseRatingsProvider);
    await ref.read(coursesProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final courses = ref.watch(coursesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dersler'),
        actions: [
          IconButton(
            tooltip: 'Kurs ara',
            icon: const Icon(Icons.search),
            onPressed: () => context.push(const CourseSearchPage()),
          ),
          IconButton(
            tooltip: 'Kurslarım',
            icon: const Icon(Icons.bookmark_outline),
            onPressed: () => context.push(const MyCoursesPage()),
          ),
          if (ref.watch(courseAdminProvider) case AsyncData(
            value: Ok(value: true),
          ))
            IconButton(
              tooltip: 'Kurs yönetimi',
              icon: const Icon(Icons.video_settings_outlined),
              onPressed: () => context.push(const AdminCoursesPage()),
            ),
          const NotificationBell(),
        ],
      ),
      body: switch (courses) {
        AsyncData(value: Ok(:final value)) when value.isNotEmpty =>
          RefreshIndicator(onRefresh: _refresh, child: _catalog(value)),
        // Yükleniyor, hata ve hiç kurs yok.
        _ => ResultListView<Course>(
          value: courses,
          onRefresh: _refresh,
          emptyIcon: Icons.school_outlined,
          emptyText: 'Henüz yayında kurs yok. Yakında burada olacak.',
          itemBuilder: (_, _) => const SizedBox.shrink(),
        ),
      },
    );
  }

  Widget _catalog(List<Course> all) {
    final progress = switch (ref.watch(lessonProgressProvider)) {
      AsyncData(value: Ok(:final value)) => value,
      _ => const <String, LessonProgress>{},
    };
    // Hocanın verdiği kurslar; aynı kurs birkaç medreseye verildiyse son
    // günü en yakın olan.
    final assigned = <String, CourseAssignment>{};
    if (ref.watch(assignmentsProvider) case AsyncData(
      value: Ok(:final value),
    )) {
      for (final a in value) {
        final old = assigned[a.courseId];
        if (old == null ||
            (a.dueOn != null && (old.dueOn?.isAfter(a.dueOn!) ?? true))) {
          assigned[a.courseId] = a;
        }
      }
    }
    final list = [for (final c in all) CourseProgress(c, progress)];
    final resume =
        list.where((p) => p.started && !p.finished && p.next != null).toList()
          ..sort((a, b) => b.lastWatched!.compareTo(a.lastWatched!));
    // Verilen ve bitmemiş kurslar ayrı bölümde; bitince kataloğa döner.
    bool given(CourseProgress p) =>
        assigned.containsKey(p.course.id) && !p.finished;
    final fromTeacher = list.where(given).toList();
    final rest = list.where((p) => !given(p)).toList();
    final categories = CourseCategory.values
        .where((c) => rest.any((p) => p.course.category == c))
        .toList();
    final category = categories.contains(_category) ? _category : null;

    Widget card(CourseProgress p) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: CourseCard(progress: p, assignment: assigned[p.course.id]),
    );

    return ListView(
      // Alttaki menünün arkasında kalmasın.
      padding: const EdgeInsets.only(bottom: 110),
      children: [
        if (resume.isNotEmpty) ...[
          const CourseSectionTitle('Kaldığın yerden devam et'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _ResumeCard(progress: resume.first),
          ),
        ],
        if (fromTeacher.isNotEmpty) ...[
          const CourseSectionTitle('Hocandan'),
          for (final p in fromTeacher) card(p),
        ],
        if (rest.isNotEmpty) const CourseSectionTitle('Bütün kurslar'),
        if (categories.length > 1)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              spacing: 8,
              children: [
                for (final c in <CourseCategory?>[null, ...categories])
                  ChoiceChip(
                    label: Text(c?.label ?? 'Tümü'),
                    selected: c == category,
                    onSelected: (_) => setState(() => _category = c),
                  ),
              ],
            ),
          ),
        for (final p in rest)
          if (category == null || p.course.category == category) card(p),
      ],
    );
  }
}

/// Kurs listelerindeki bölüm başlığı.
class CourseSectionTitle extends StatelessWidget {
  /// [text] başlığı.
  const CourseSectionTitle(this.text, {super.key});

  /// Başlık.
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
    child: Text(text, style: Theme.of(context).textTheme.titleLarge),
  );
}

/// En son izlenen, bitmemiş kursun sıradaki dersi; dokununca ders açılır.
class _ResumeCard extends ConsumerWidget {
  const _ResumeCard({required this.progress});

  final CourseProgress progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final lesson = progress.next!;
    final course = progress.course;
    final index = course.lessons.indexOf(lesson) + 1;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: Cini.yesil,
      child: InkWell(
        onTap: () async {
          if (!await ensureCourseConsent(context, ref) || !context.mounted) {
            return;
          }
          await context.push(
            LessonPage(courseId: course.id, lessonId: lesson.id),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                CourseCover(url: lesson.thumbnail, radius: 0),
                const CircleAvatar(
                  radius: 32,
                  backgroundColor: Cini.alev,
                  foregroundColor: Cini.yesil,
                  child: Icon(Icons.play_arrow_rounded, size: 44),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ders $index: ${lesson.title}',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    course.title,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 14),
                  CourseProgressLine(progress: progress, onDark: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Listelerdeki kurs kartı: küçük kapak, başlık, hoca, süre ve ilerleme.
class CourseCard extends ConsumerWidget {
  /// [progress] kursunun kartı.
  const CourseCard({required this.progress, this.assignment, super.key});

  /// Kurs ve ilerlemesi.
  final CourseProgress progress;

  /// Hoca bu kursu verdiyse.
  final CourseAssignment? assignment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final course = progress.course;
    final duration = course.durationSeconds;
    final rating = switch (ref.watch(courseRatingsProvider)) {
      AsyncData(value: Ok(:final value)) => value[course.id],
      _ => null,
    };
    final quiet = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    Widget note(IconData icon, String text, Color color) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.titleSmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(CoursePage(courseId: course.id)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 112, child: CourseCover(url: course.cover)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    if (course.teacher.isNotEmpty)
                      Text(course.teacher, style: quiet),
                    Text(
                      [
                        course.category.label,
                        if (course.level case final l?) l.label,
                        '${course.lessons.length} ders',
                        if (duration > 0) formatLength(duration),
                      ].join(', '),
                      style: quiet,
                    ),
                    if (rating != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            RatingStars(rating: rating.average, size: 16),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '${rating.average.toStringAsFixed(1)} '
                                '(${rating.count})',
                                style: quiet,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (progress.finished)
                      note(Icons.verified, 'Tamamlandı', scheme.primary)
                    else if (assignment case final a?)
                      note(
                        Icons.assignment_outlined,
                        a.dueOn == null
                            ? 'Hocan verdi'
                            : 'Hocan verdi, son gün '
                                  '${formatShortDate(a.dueOn!)}',
                        scheme.tertiary,
                      ),
                    if (progress.started && !progress.finished) ...[
                      const SizedBox(height: 10),
                      CourseProgressLine(progress: progress),
                    ],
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

/// Kursun ne kadarının bittiği: ince çubuk ve yanında yazısı.
class CourseProgressLine extends StatelessWidget {
  /// [progress] çubuğu; koyu yeşil zeminde [onDark].
  const CourseProgressLine({
    required this.progress,
    this.onDark = false,
    super.key,
  });

  /// Kurs ve ilerlemesi.
  final CourseProgress progress;

  /// Zemin koyu yeşil mi.
  final bool onDark;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress.fraction,
            minHeight: 6,
            color: onDark ? Cini.alev : null,
            backgroundColor: onDark ? Colors.white24 : null,
          ),
        ),
      ),
      const SizedBox(width: 12),
      Text(
        '${progress.done}/${progress.course.lessons.length} ders',
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(color: onDark ? Colors.white : null),
      ),
    ],
  );
}
