import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/homework_repository.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/homework.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/member.dart';
import 'package:e_medrese/presentation/features/homework/consent_notice.dart';
import 'package:e_medrese/presentation/features/homework/homework_review_page.dart';
import 'package:e_medrese/presentation/features/homework/homeworks_page.dart';
import 'package:e_medrese/presentation/widgets/celebration.dart';
import 'package:e_medrese/presentation/widgets/confirm_dialog.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/presentation/widgets/loading_button.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/presentation/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Listedeki güncel ödev; liste yüklenmediyse ya da silindiyse [homework].
Homework currentHomework(WidgetRef ref, String medreseId, Homework homework) =>
    ref
        .watch(homeworksProvider(medreseId))
        .valueOrNull
        ?.valueOrNull
        ?.where((h) => h.id == homework.id)
        .firstOrNull ??
    homework;

/// Bir ödev: öğrenci yaptığını bildirir, hoca kimin yaptığını görür.
class HomeworkPage extends ConsumerStatefulWidget {
  /// [homework] sayfası.
  const HomeworkPage({
    required this.medrese,
    required this.homework,
    super.key,
  });

  /// Medrese.
  final Medrese medrese;

  /// Ödev.
  final Homework homework;

  @override
  ConsumerState<HomeworkPage> createState() => _HomeworkPageState();
}

class _HomeworkPageState extends ConsumerState<HomeworkPage> {
  bool _loading = false;

  Future<void> _submit() async {
    setState(() => _loading = true);
    final result = await ref
        .read(homeworkRepositoryProvider)
        .submit(widget.homework.id);
    if (!mounted) return;
    setState(() => _loading = false);
    switch (result) {
      case Ok():
        ref.invalidate(homeworksProvider(widget.medrese.id));
        await celebrate(
          context,
          title: 'Eline sağlık',
          message: 'Ödevin hocana ulaştı. Bakınca sana haber gelecek.',
        );
      case Err(:final error):
        context.showMessage(error.message);
    }
  }

  Future<void> _delete() async {
    if (!await confirm(
      context,
      title: 'Ödevi sil',
      message:
          '"${widget.homework.title}" ve talebelerin bu ödevdeki kayıtları '
          'silinsin mi? Bu geri alınamaz.',
      action: 'Sil',
    )) {
      return;
    }
    final result = await ref
        .read(homeworkRepositoryProvider)
        .delete(widget.homework.id);
    if (!mounted) return;
    switch (result) {
      case Ok():
        ref.invalidate(homeworksProvider(widget.medrese.id));
        context.showMessage('Ödev silindi.');
        Navigator.of(context).pop();
      case Err(:final error):
        context.showMessage(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final staff = widget.medrese.myRole.isStaff;
    final me = ref.watch(sessionProvider).valueOrNull?.user.id ?? '';
    final h = currentHomework(ref, widget.medrese.id, widget.homework);
    final waiting = !staff && h.stateOf(me) == HomeworkState.waiting;

    return Scaffold(
      appBar: AppBar(
        title: Text(h.kind.label),
        actions: [
          if (staff)
            IconButton(
              tooltip: 'Ödevi sil',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(h.title, style: theme.textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  // Hocaya "yapabilirsin" denmez, günün kendisi yazılır.
                  staff && h.dueOn != null
                      ? 'Son gün ${formatDay(h.dueOn!)}'
                      : dueLabel(h.dueOn, ref.watch(todayProvider)),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.tertiary,
                  ),
                ),
                if (h.body.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(h.body, style: theme.textTheme.bodyLarge),
                ],
              ],
            ),
          ),
          if (staff)
            _Students(medrese: widget.medrese, homework: h)
          else
            HomeworkStateCard(homework: h, studentId: me),
        ],
      ),
      bottomNavigationBar: waiting
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: needsTaskConsent(ref)
                    ? const ConsentNotice(
                        text:
                            'Ödevini yaptığını yazmamız için görev takibi '
                            'rızan gerekiyor. Metinde ödevler de anlatılıyor.',
                      )
                    : SizedBox(
                        width: double.infinity,
                        child: LoadingButton(
                          label: 'Yaptım',
                          loading: _loading,
                          onPressed: _submit,
                        ),
                      ),
              ),
            )
          : null,
    );
  }
}

/// Ödevin o öğrencideki hali: kandil, bir cümle ve hocanın notu.
class HomeworkStateCard extends StatelessWidget {
  /// [studentId]'nin durumu; [forStaff] ise hocaya göre yazılır.
  const HomeworkStateCard({
    required this.homework,
    required this.studentId,
    this.forStaff = false,
    super.key,
  });

  /// Ödev.
  final Homework homework;

  /// Öğrenci.
  final String studentId;

  /// Hoca mı okuyor.
  final bool forStaff;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = homework.stateOf(studentId);
    final feedback =
        homework.submissions
            .where((s) => s.studentId == studentId)
            .firstOrNull
            ?.feedback ??
        '';
    final sentence = switch ((state, forStaff)) {
      (HomeworkState.waiting, false) when feedback.isNotEmpty =>
        'Az kaldı. Hocanın notuna bak, bir daha dene.',
      (HomeworkState.waiting, false) => 'Yapınca bu kandil senin için yanacak.',
      (HomeworkState.submitted, false) => 'Yaptın. Hocan şimdi bakacak.',
      (HomeworkState.approved, false) => 'Hocan onayladı. Eline sağlık.',
      (HomeworkState.waiting, true) when feedback.isNotEmpty =>
        'Notunla geri gönderdin, yeniden yapacak.',
      (HomeworkState.waiting, true) => 'Henüz yapmadı.',
      (HomeworkState.submitted, true) =>
        'Yaptığını bildirdi, bakmanı bekliyor.',
      (HomeworkState.approved, true) => 'Onayladın.',
    };
    return Panel(
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Kandil(lit: state != HomeworkState.waiting, size: 56),
              const SizedBox(width: 20),
              Expanded(
                child: Text(sentence, style: theme.textTheme.titleMedium),
              ),
            ],
          ),
        ),
        if (feedback.isNotEmpty)
          SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    forStaff ? 'Notun' : 'Hocanın notu',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(feedback, style: theme.textTheme.bodyLarge),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Ödevin verildiği talebeler; bakılması gerekenler başta.
class _Students extends ConsumerWidget {
  const _Students({required this.medrese, required this.homework});

  final Medrese medrese;
  final Homework homework;

  static const List<HomeworkState> _order = [
    HomeworkState.submitted,
    HomeworkState.waiting,
    HomeworkState.approved,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Widget content;
    switch (ref.watch(membersProvider(medrese.id))) {
      case AsyncData(value: Ok(:final value)):
        final students = value
            .where(
              (m) =>
                  m.role == MemberRole.student &&
                  (homework.studentId ?? m.userId) == m.userId,
            )
            .toList();
        if (students.isEmpty) {
          content = const _Line('Medresende henüz talebe yok.');
          break;
        }
        return Panel(
          title: 'Talebeler',
          children: [
            for (final s in _order)
              for (final m in students)
                if (homework.stateOf(m.userId) == s) _row(context, m, s),
          ],
        );
      case AsyncData(value: Err(:final error)):
        content = _Line(error.message);
      case AsyncError():
        content = const _Line('Talebeler yüklenemedi.');
      case _:
        content = const Center(child: CircularProgressIndicator());
    }
    return Padding(padding: const EdgeInsets.all(20), child: content);
  }

  Widget _row(BuildContext context, Member m, HomeworkState s) => ListTile(
    leading: MemberPhoto(medreseId: medrese.id, userId: m.userId, name: m.name),
    title: Text(displayName(m.name)),
    subtitle: Text(switch (s) {
      HomeworkState.submitted => 'Yaptı, bakmanı bekliyor',
      HomeworkState.waiting => 'Henüz yapmadı',
      HomeworkState.approved => 'Tamamladı',
    }),
    trailing: Kandil(lit: s != HomeworkState.waiting, size: 26),
    onTap: () => context.push(
      HomeworkReviewPage(medrese: medrese, homework: homework, student: m),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(text, textAlign: TextAlign.center);
}
