import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/member.dart';
import 'package:e_medrese/presentation/features/chat/chat_page.dart';
import 'package:e_medrese/presentation/widgets/result_view.dart';
import 'package:e_medrese/presentation/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Kime yazılacağı: öğrenci hocalarına, hoca öğrencilerine yazar.
class NewChatPage extends ConsumerWidget {
  /// Sayfa.
  const NewChatPage({required this.medrese, super.key});

  /// Medrese.
  final Medrese medrese;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = medrese.myRole.isStaff;
    return Scaffold(
      appBar: AppBar(title: const Text('Kime yazacaksın?')),
      body: ResultListView<Member>(
        value: ref
            .watch(membersProvider(medrese.id))
            .whenData(
              (r) => r.map(
                // Sunucu da yalnız hoca-öğrenci çiftine izin verir.
                (all) => all.where((m) => m.role.isStaff != staff).toList(),
              ),
            ),
        onRefresh: () => ref.refresh(membersProvider(medrese.id).future),
        emptyIcon: Icons.groups_outlined,
        emptyText: staff
            ? 'Medresende henüz talebe yok.'
            : 'Medresende henüz hoca yok.',
        itemBuilder: (context, m) => ListTile(
          leading: MemberPhoto(
            medreseId: medrese.id,
            userId: m.userId,
            name: m.name,
          ),
          title: Text(displayName(m.name)),
          subtitle: Text(m.role.label),
          // Geri dönünce sohbet listesine varılsın.
          onTap: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) => ChatPage(
                medrese: medrese,
                otherId: m.userId,
                otherName: m.name,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
