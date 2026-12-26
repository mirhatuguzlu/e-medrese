import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/course_repository.dart';
import 'package:e_medrese/domain/entities/course.dart';
import 'package:e_medrese/presentation/features/courses/online_medrese_page.dart';
import 'package:e_medrese/presentation/widgets/result_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Kurs arama: başlık, hoca, açıklama, kategori ve ders adlarında; seviyeye
/// göre süzülür.
class CourseSearchPage extends ConsumerStatefulWidget {
  /// Arama sayfası.
  const CourseSearchPage({super.key});

  @override
  ConsumerState<CourseSearchPage> createState() => _CourseSearchPageState();
}

class _CourseSearchPageState extends ConsumerState<CourseSearchPage> {
  final _query = TextEditingController();
  CourseLevel? _level;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(coursesProvider);
    final courses = switch (loaded) {
      AsyncData(value: Ok(:final value)) => value,
      _ => const <Course>[],
    };
    final progress = switch (ref.watch(lessonProgressProvider)) {
      AsyncData(value: Ok(:final value)) => value,
      _ => const <String, LessonProgress>{},
    };
    final text = _query.text.trim();
    final results = [
      for (final c in courses)
        if ((_level == null || c.level == _level) && courseMatches(c, text)) c,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Kurs ara')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              controller: _query,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Kurs, hoca ya da konu',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Temizle',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(_query.clear),
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              spacing: 8,
              children: [
                for (final l in <CourseLevel?>[null, ...CourseLevel.values])
                  ChoiceChip(
                    label: Text(l?.label ?? 'Her seviye'),
                    selected: l == _level,
                    onSelected: (_) => setState(() => _level = l),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ResultListView<Course>(
              value: switch (loaded) {
                AsyncData(value: Ok()) => AsyncData(Ok(results)),
                _ => loaded,
              },
              onRefresh: () => ref.refresh(coursesProvider.future),
              emptyIcon: Icons.search_off,
              emptyText: 'Aradığın kurs bulunamadı. Başka bir kelime dene.',
              separated: false,
              itemBuilder: (context, c) => Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: CourseCard(progress: CourseProgress(c, progress)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
