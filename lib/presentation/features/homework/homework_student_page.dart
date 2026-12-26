import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/member.dart';
import 'package:e_medrese/presentation/widgets/result_view.dart';
import 'package:e_medrese/presentation/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ödevin kime verileceği: bütün talebeler ya da biri.
class HomeworkStudentPage extends ConsumerWidget {
  /// Seçilince [onChosen] çağrılır ve sayfa kapanır.
  const HomeworkStudentPage({
    required this.medrese,
    required this.selected,
    required this.onChosen,
    super.key,
  });

  /// Medrese.
  final Medrese medrese;

  /// Seçili talebe; `null` ise hepsi.
  final String? selected;

  /// Seçim; `null` bütün talebeler.
  final void Function(Member? student) onChosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void choose(Member? m) {
      onChosen(m);
      Navigator.of(context).pop();
    }

    Widget? check({required bool on}) =>
        on ? const Icon(Icons.check, semanticLabel: 'Seçili') : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Kime verilecek?')),
      body: ResultListView<Member>(
        value: ref
            .watch(membersProvider(medrese.id))
            .whenData(
              (r) => r.map(
                (all) =>
                    all.where((m) => m.role == MemberRole.student).toList(),
              ),
            ),
        onRefresh: () => ref.refresh(membersProvider(medrese.id).future),
        emptyIcon: Icons.groups_outlined,
        emptyText:
            'Medresende henüz talebe yok. Ödevi herkese verirsen sonradan '
            'katılanlar da görür.',
        header: (_) => ListTile(
          leading: const CircleAvatar(child: Icon(Icons.groups)),
          title: const Text('Bütün talebeler'),
          subtitle: const Text('Sonradan katılanlar da görür'),
          trailing: check(on: selected == null),
          onTap: () => choose(null),
        ),
        itemBuilder: (context, m) => ListTile(
          leading: MemberPhoto(
            medreseId: medrese.id,
            userId: m.userId,
            name: m.name,
          ),
          title: Text(displayName(m.name)),
          trailing: check(on: selected == m.userId),
          onTap: () => choose(m),
        ),
      ),
    );
  }
}
