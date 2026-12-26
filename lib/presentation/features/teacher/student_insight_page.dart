import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/insight_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/insight_report.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/member.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:e_medrese/presentation/features/chat/chat_page.dart';
import 'package:e_medrese/presentation/features/tasks/score_history_page.dart';
import 'package:e_medrese/presentation/features/tasks/student_entries_page.dart';
import 'package:e_medrese/presentation/features/tasks/uyum_page.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/presentation/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Hocanın bir talebeyi cümlelerle tanıdığı sayfa. Grafik ve sayı yoktur.
class StudentInsightPage extends ConsumerWidget {
  /// [student] sayfası.
  const StudentInsightPage({
    required this.medrese,
    required this.student,
    super.key,
  });

  /// Medrese.
  final Medrese medrese;

  /// Talebe.
  final Member student;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final insights = ref.watch(insightsProvider(medrese.id));
    final report = switch (insights) {
      AsyncData(value: Ok(:final value)) => switch (value[student.userId]) {
        final insight? => describeStudent(insight, student.name),
        null => null,
      },
      _ => null,
    };
    final program = switch (ref.watch(taskProgramProvider(medrese.id))) {
      AsyncData(value: Ok(:final value?)) when value.active => value,
      _ => null,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Talebe')),
      body: ListView(
        padding: const EdgeInsets.only(top: 4, bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ProfilePhoto(
                      name: student.name,
                      photoPath: student.photoPath,
                      radius: 28,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        displayName(student.name),
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                if (report != null)
                  _Portrait(report)
                else
                  switch (insights) {
                    AsyncData(value: Ok()) => const _NoConsent(),
                    AsyncData(value: Err(:final error)) => _Retry(
                      message: error.message,
                      onRetry: () =>
                          ref.invalidate(insightsProvider(medrese.id)),
                    ),
                    AsyncError(:final error) => _Retry(
                      message: '$error',
                      onRetry: () =>
                          ref.invalidate(insightsProvider(medrese.id)),
                    ),
                    _ => const Center(child: CircularProgressIndicator()),
                  },
                const SizedBox(height: 20),
                FilledButton.icon(
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Mesaj yaz'),
                  onPressed: () => context.push(
                    ChatPage(
                      medrese: medrese,
                      otherId: student.userId,
                      otherName: student.name,
                      draft: report?.draft ?? '',
                    ),
                  ),
                ),
              ],
            ),
          ),
          Panel(
            title: 'Görevleri',
            children: [
              NavRow(
                icon: Icons.history,
                color: Cini.zumrut,
                title: 'Puan geçmişi',
                subtitle: 'Biten dönemler',
                page: ScoreHistoryPage(
                  medrese: medrese,
                  studentId: student.userId,
                  studentName: student.name,
                ),
              ),
              if (program != null) ...[
                NavRow(
                  icon: Icons.edit_calendar,
                  color: Cini.zumrut,
                  title: 'İşaretlerini düzelt',
                  subtitle: 'Süren dönemdeki günleri',
                  page: StudentEntriesPage(
                    medrese: medrese,
                    program: program,
                    studentId: student.userId,
                    studentName: student.name,
                  ),
                ),
                _uyum(ref, program),
              ],
            ],
          ),
          if (report != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Bu yazı son haftaların kayıtlarından kendiliğinden kurulur. '
                'Bir hüküm değildir, yanılabilir; onu en iyi sen tanırsın.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Verilmiş puan yüklenmeden sayfa açılmaz; yoksa kaydedince eskisinin
  /// üstüne boş yazılır.
  Widget _uyum(WidgetRef ref, TaskProgram program) {
    final periodStart = program.periodStart(ref.watch(todayProvider));
    return switch (ref.watch(
      uyumGradesProvider((medreseId: medrese.id, periodStart: periodStart)),
    )) {
      AsyncData(value: Ok(:final value)) => NavRow(
        icon: Icons.handshake,
        color: Cini.zumrut,
        title: 'Uyumunu değerlendir',
        subtitle: 'Bu dönem için puan ve not',
        page: UyumPage(
          medrese: medrese,
          periodStart: periodStart,
          studentId: student.userId,
          studentName: student.name,
          grade: value[student.userId],
        ),
      ),
      _ => const ListTile(
        leading: ArchIcon(icon: Icons.handshake, color: Cini.zumrut),
        title: Text('Uyumunu değerlendir'),
        enabled: false,
      ),
    };
  }
}

class _Portrait extends StatelessWidget {
  const _Portrait(this.report);

  final InsightReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gold = theme.colorScheme.onTertiaryContainer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(report.headline, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 16),
        for (final p in report.paragraphs)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(p, style: theme.textTheme.bodyLarge),
          ),
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.tertiaryContainer,
            borderRadius: BorderRadius.circular(AppRadius.panel),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bu hafta ne yapabilirsin?',
                  style: theme.textTheme.titleMedium?.copyWith(color: gold),
                ),
                const SizedBox(height: 6),
                Text(
                  report.suggestion,
                  style: theme.textTheme.bodyLarge?.copyWith(color: gold),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _NoConsent extends StatelessWidget {
  const _NoConsent();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Alışkanlık analizine izin vermedi', style: text.headlineSmall),
        const SizedBox(height: 12),
        Text(
          'Bu onun tercihi, burada hakkında bir yazı yok. Onu tanımanın en '
          'güzel yolu yine sohbet.',
          style: text.bodyLarge,
        ),
      ],
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(message, textAlign: TextAlign.center),
      const SizedBox(height: 12),
      OutlinedButton(onPressed: onRetry, child: const Text('Tekrar dene')),
    ],
  );
}
