import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/homework_repository.dart';
import 'package:e_medrese/domain/entities/homework.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/member.dart';
import 'package:e_medrese/presentation/features/homework/homework_student_page.dart';
import 'package:e_medrese/presentation/widgets/loading_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Hocanın ödev verdiği sayfa.
class NewHomeworkPage extends ConsumerStatefulWidget {
  /// [medrese]'de ödev ver.
  const NewHomeworkPage({required this.medrese, super.key});

  /// Medrese.
  final Medrese medrese;

  @override
  ConsumerState<NewHomeworkPage> createState() => _NewHomeworkPageState();
}

class _NewHomeworkPageState extends ConsumerState<NewHomeworkPage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  HomeworkKind _kind = HomeworkKind.ezber;

  /// `null` ise bütün talebeler.
  Member? _student;
  DateTime? _dueOn;
  bool _loading = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _pickDue() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDate: _dueOn ?? now.add(const Duration(days: 7)),
      helpText: 'Son gün',
    );
    if (picked != null && mounted) setState(() => _dueOn = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final result = await ref
        .read(homeworkRepositoryProvider)
        .create(
          medreseId: widget.medrese.id,
          kind: _kind,
          title: _title.text,
          body: _body.text,
          studentId: _student?.userId,
          dueOn: _dueOn,
        );
    if (!mounted) return;
    setState(() => _loading = false);
    switch (result) {
      case Ok():
        ref.invalidate(homeworksProvider(widget.medrese.id));
        context.showMessage('Ödev verildi, talebelerine haber gitti.');
        Navigator.of(context).pop();
      case Err(:final error):
        context.showMessage(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final student = _student;
    final due = _dueOn;
    return Scaffold(
      appBar: AppBar(title: const Text('Ödev ver')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final k in HomeworkKind.values)
                  ChoiceChip(
                    label: Text(k.label),
                    selected: _kind == k,
                    onSelected: (_) => setState(() => _kind = k),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _title,
              decoration: InputDecoration(
                labelText: 'Ne yapsınlar?',
                hintText: switch (_kind) {
                  HomeworkKind.ezber => 'Duhâ suresini ezberle',
                  HomeworkKind.okuma => 'Siyerden 10 sayfa oku',
                  HomeworkKind.yazi => 'Elif-ba harflerini yaz',
                  HomeworkKind.diger => 'Abdestin farzlarını anlat',
                },
              ),
              textCapitalization: TextCapitalization.sentences,
              maxLength: 200,
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Ödevi kısaca yaz.' : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _body,
              decoration: const InputDecoration(
                labelText: 'Ayrıntı (isteğe bağlı)',
              ),
              textCapitalization: TextCapitalization.sentences,
              minLines: 3,
              maxLines: 8,
              maxLength: 2000,
            ),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.groups_outlined),
                    title: Text(
                      student == null
                          ? 'Bütün talebeler'
                          : displayName(student.name),
                    ),
                    subtitle: const Text('Kime verilecek'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(
                      HomeworkStudentPage(
                        medrese: widget.medrese,
                        selected: student?.userId,
                        onChosen: (m) => setState(() => _student = m),
                      ),
                    ),
                  ),
                  const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: const Icon(Icons.event_outlined),
                    title: Text(due == null ? 'Son gün yok' : formatDay(due)),
                    subtitle: const Text('Son gün (isteğe bağlı)'),
                    trailing: due == null
                        ? const Icon(Icons.chevron_right)
                        : IconButton(
                            tooltip: 'Son günü kaldır',
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(() => _dueOn = null),
                          ),
                    onTap: _pickDue,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            LoadingButton(
              label: 'Ödevi ver',
              loading: _loading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
