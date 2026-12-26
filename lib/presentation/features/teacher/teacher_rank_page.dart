import 'dart:async';

import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/local_store.dart';
import 'package:e_medrese/data/repositories/teacher_rank_repository.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/teacher_rank.dart';
import 'package:e_medrese/presentation/features/courses/medrese_courses_page.dart';
import 'package:e_medrese/presentation/features/hatim/hatim_page.dart';
import 'package:e_medrese/presentation/features/homework/homeworks_page.dart';
import 'package:e_medrese/presentation/widgets/celebration.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sonraki rütbeye kalan yol, cümleyle.
String rankRoad(TeacherProgress p) => switch (p.rank.next) {
  null => 'En üst rütbedesin.',
  final next => switch (p.fraction) {
    < 0.25 => 'Sıradaki rütbe ${next.label}. Yolun başındasın.',
    < 0.5 => 'Sıradaki rütbe ${next.label}. Yarıya yaklaşıyorsun.',
    < 0.8 => 'Sıradaki rütbe ${next.label}. Yolun yarısını geçtin.',
    _ => 'Sıradaki rütbe ${next.label}. Çok az kaldı.',
  },
};

String _meaning(TeacherRank r) => switch (r) {
  TeacherRank.mulazim => 'Medreseyi bitirip müderrisliğe hazırlanan aday.',
  TeacherRank.muid => 'Müderrisin dersini talebeyle tekrar eden yardımcısı.',
  TeacherRank.muderris => 'Medresede ders okutan hoca.',
  TeacherRank.dersiam => 'Camide herkese açık ders veren hoca.',
  TeacherRank.mukarrir =>
    'Ramazanda padişahın huzurundaki derslerde dersi anlatan âlim.',
  TeacherRank.basmuderris => 'Müderrislerin başı.',
  TeacherRank.reisululema => 'Âlimlerin reisi.',
};

/// Puanların cümlesi; ağırlıklar sunucudakiyle aynı (`teacher_rank.sql`):
/// işaretli gün 1, ödev 5, cüz 2, ders 1.
String _deed(TeacherSource s, int points) => switch (s) {
  TeacherSource.gorev =>
    'Talebelerin toplam $points gün görevlerini işaretledi.',
  TeacherSource.odev => 'Verdiğin ödevlerden ${points ~/ 5} tanesi onaylandı.',
  TeacherSource.hatim => 'Açtığın hatimlerde ${points ~/ 2} cüz okundu.',
  TeacherSource.kurs => 'Verdiğin kurslarda $points ders bitirildi.',
};

IconData _sourceIcon(TeacherSource s) => switch (s) {
  TeacherSource.gorev => Icons.task_alt,
  TeacherSource.odev => Icons.assignment_turned_in,
  TeacherSource.hatim => Icons.auto_stories,
  TeacherSource.kurs => Icons.ondemand_video,
};

/// Hocanın rütbesi: neyle yükseldiği, merdivenin tamamı ve sıradaki adım.
class TeacherRankPage extends ConsumerStatefulWidget {
  /// Sayfa.
  const TeacherRankPage({required this.medrese, super.key});

  /// Medrese.
  final Medrese medrese;

  @override
  ConsumerState<TeacherRankPage> createState() => _TeacherRankPageState();
}

class _TeacherRankPageState extends ConsumerState<TeacherRankPage> {
  @override
  void initState() {
    super.initState();
    // İlerleme Bugün sekmesinde çoktan yüklenmiş olabilir.
    ref.listenManual(
      teacherProgressProvider(widget.medrese.id),
      fireImmediately: true,
      (_, value) {
        if (value case AsyncData(value: Ok(value: final p))) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _celebrateNew(p.rank),
          );
        }
      },
    );
  }

  /// Herkes ilk rütbeden başlar; görülenden yüksekse bir kez kutlanır.
  void _celebrateNew(TeacherRank rank) {
    if (!mounted) return;
    final store = ref.read(localStoreProvider);
    final key = 'rank.${widget.medrese.id}';
    if (rank.index <= (store.read(key) as int? ?? 0)) return;
    unawaited(store.write(key, rank.index));
    unawaited(
      celebrate(
        context,
        title: 'Yeni rütben: ${rank.label}',
        message: 'Talebelerin çalıştı, sen yükseldin. Emeğine bereket.',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = teacherProgressProvider(widget.medrese.id);
    final value = ref.watch(provider);
    final failure = switch (value) {
      AsyncData(value: Err(:final error)) => error.message,
      AsyncError(:final error) => '$error',
      _ => null,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Rütben')),
      body: switch (value) {
        AsyncData(value: Ok(value: final p)) => RefreshIndicator(
          onRefresh: () => ref.refresh(provider.future),
          child: _Body(medrese: widget.medrese, progress: p),
        ),
        _ when failure != null => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(failure, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => ref.invalidate(provider),
                  child: const Text('Tekrar dene'),
                ),
              ],
            ),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.medrese, required this.progress});

  final Medrese medrese;
  final TeacherProgress progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final muted = theme.colorScheme.onSurfaceVariant;
    final rank = progress.rank;
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 32),
      children: [
        Center(child: _FillingArch(progress.fraction)),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
          child: Column(
            children: [
              Text(
                rank.label,
                textAlign: TextAlign.center,
                style: text.displaySmall,
              ),
              const SizedBox(height: 6),
              Text(
                rankRoad(progress),
                textAlign: TextAlign.center,
                style: text.bodyLarge,
              ),
              if (progress.nextAt case final next?)
                Text(
                  '${next - progress.points} hizmet puanı kaldı.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(color: muted),
                ),
            ],
          ),
        ),
        Panel(
          title: 'Seni yükselten',
          children: [
            ListTile(
              leading: const ArchIcon(
                icon: Icons.trending_up,
                color: Cini.zeytin,
              ),
              title: Text(
                progress.week > 0
                    ? 'Son yedi günde hizmetine ${progress.week} puan eklendi'
                    : 'Bu hafta yeni bir adım için güzel zaman',
              ),
              subtitle: const Text(
                'Görev günleri, dönem bitince toplu eklenir.',
              ),
            ),
            for (final MapEntry(key: source, value: points)
                in progress.sources.entries)
              if (points > 0)
                ListTile(
                  leading: ArchIcon(
                    icon: _sourceIcon(source),
                    color: Cini.zumrut,
                  ),
                  title: Text(_deed(source, points)),
                ),
          ],
        ),
        if (rank.next != null)
          Panel(
            title: 'Bir adım daha',
            children: [
              NavRow(
                icon: Icons.assignment,
                color: Cini.lacivert,
                title: 'Ödev ver',
                subtitle: 'En hızlı yükselten, onayladığın ödevler',
                page: HomeworksPage(medrese: medrese),
              ),
              NavRow(
                icon: Icons.auto_stories,
                color: Cini.lacivert,
                title: 'Hatim aç',
                subtitle: 'Talebelerin okuduğu her cüz sayılır',
                page: HatimPage(medrese: medrese),
              ),
              NavRow(
                icon: Icons.ondemand_video,
                color: Cini.lacivert,
                title: 'Kurs ver',
                subtitle: 'Bitirdikleri her ders sayılır',
                page: MedreseCoursesPage(medrese: medrese),
              ),
            ],
          ),
        Panel(
          title: 'Rütbeler',
          children: [
            for (final r in TeacherRank.values)
              ListTile(
                selected: r == rank,
                selectedTileColor: theme.colorScheme.tertiaryContainer,
                selectedColor: theme.colorScheme.onTertiaryContainer,
                leading: Semantics(
                  label: r.index <= rank.index ? 'Ulaştın' : 'Henüz değil',
                  child: SizedBox(
                    width: 44,
                    child: Center(
                      child: Kandil(lit: r.index <= rank.index, size: 28),
                    ),
                  ),
                ),
                title: Text(r.label),
                subtitle: Text(_meaning(r)),
              ),
          ],
        ),
      ],
    );
  }
}

/// Sonraki rütbeye yaklaştıkça alttan yukarı dolan mihrap; açılışta bir kez
/// dolar.
class _FillingArch extends StatelessWidget {
  const _FillingArch(this.fraction);

  final double fraction;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipPath(
      clipper: const ShapeBorderClipper(shape: ArchBorder()),
      child: SizedBox(
        width: 150,
        height: 178,
        child: ColoredBox(
          color: Cini.yesil,
          child: Stack(
            alignment: Alignment.center,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: fraction.clamp(0, 1)),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (_, v, _) => Align(
                  alignment: Alignment.bottomCenter,
                  child: FractionallySizedBox(
                    widthFactor: 1,
                    heightFactor: v,
                    child: const ColoredBox(color: Cini.zumrut),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 18),
                child: Kandil(lit: true, size: 72),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
