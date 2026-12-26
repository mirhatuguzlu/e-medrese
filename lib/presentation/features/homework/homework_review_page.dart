import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/homework_repository.dart';
import 'package:e_medrese/data/repositories/teacher_rank_repository.dart';
import 'package:e_medrese/domain/entities/homework.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/member.dart';
import 'package:e_medrese/presentation/features/homework/homework_page.dart';
import 'package:e_medrese/presentation/widgets/celebration.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Hocanın bir talebenin ödevine baktığı sayfa: onaylar ya da notuyla geri
/// gönderir.
class HomeworkReviewPage extends ConsumerStatefulWidget {
  /// [student]'in [homework]'ü.
  const HomeworkReviewPage({
    required this.medrese,
    required this.homework,
    required this.student,
    super.key,
  });

  /// Medrese.
  final Medrese medrese;

  /// Ödev.
  final Homework homework;

  /// Talebe.
  final Member student;

  @override
  ConsumerState<HomeworkReviewPage> createState() => _HomeworkReviewPageState();
}

class _HomeworkReviewPageState extends ConsumerState<HomeworkReviewPage> {
  final _note = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _review({required bool approve}) async {
    // Talebe geri gönderildiğini nottan anlar.
    if (!approve && _note.text.trim().isEmpty) {
      context.showMessage('Neyi düzelteceğini kısaca yaz.');
      return;
    }
    setState(() => _loading = true);
    final result = await ref
        .read(homeworkRepositoryProvider)
        .review(
          id: widget.homework.id,
          studentId: widget.student.userId,
          approve: approve,
          feedback: _note.text.trim(),
        );
    if (!mounted) return;
    setState(() => _loading = false);
    switch (result) {
      case Ok():
        ref.invalidate(homeworksProvider(widget.medrese.id));
        if (approve) {
          ref.invalidate(teacherProgressProvider(widget.medrese.id));
          await celebrate(
            context,
            title: 'Bir kandil daha yandı',
            message:
                '${displayName(widget.student.name)} ödevini tamamladı. '
                'Rütbene işlendi.',
          );
        } else {
          context.showMessage('Notunla birlikte geri gönderildi.');
        }
        if (mounted) Navigator.of(context).pop();
      case Err(:final error):
        context.showMessage(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final h = currentHomework(ref, widget.medrese.id, widget.homework);
    final pending = h.stateOf(widget.student.userId) == HomeworkState.submitted;
    return Scaffold(
      appBar: AppBar(title: Text(displayName(widget.student.name))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Text(h.title, style: theme.textTheme.headlineSmall),
          ),
          HomeworkStateCard(
            homework: h,
            studentId: widget.student.userId,
            forStaff: true,
          ),
          if (pending)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _note,
                    decoration: const InputDecoration(
                      labelText: 'Talebene not',
                      helperText: 'Onaylarken istersen boş bırak',
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    minLines: 2,
                    maxLines: 6,
                    maxLength: 1000,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _loading ? null : () => _review(approve: true),
                    child: const Text('Onayla'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _loading ? null : () => _review(approve: false),
                    child: const Text('Notumla geri gönder'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
