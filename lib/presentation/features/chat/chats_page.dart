import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/chat_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/chat.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:e_medrese/presentation/features/chat/chat_page.dart';
import 'package:e_medrese/presentation/features/chat/new_chat_page.dart';
import 'package:e_medrese/presentation/widgets/result_view.dart';
import 'package:e_medrese/presentation/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Hoca ile öğrenci arasındaki sohbetler, son mesaja göre.
class ChatsPage extends ConsumerWidget {
  /// Sayfa.
  const ChatsPage({required this.medrese, super.key});

  /// Medrese.
  final Medrese medrese;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = medrese.myRole.isStaff;
    final today = dateOnly(ref.watch(todayProvider));
    return Scaffold(
      appBar: AppBar(title: const Text('Mesajlar')),
      body: ResultListView<Chat>(
        value: ref.watch(chatsProvider(medrese.id)),
        onRefresh: () => ref.refresh(chatsProvider(medrese.id).future),
        emptyIcon: Icons.chat_bubble_outline,
        emptyText: staff
            ? 'Henüz mesaj yok.\nBir talebenin hatırını sormakla başla.'
            : 'Henüz mesaj yok.\nAklına takılanı hocana buradan sorabilirsin.',
        itemBuilder: (context, c) =>
            _ChatRow(medrese: medrese, chat: c, today: today),
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Yeni mesaj'),
        onPressed: () => context.push(NewChatPage(medrese: medrese)),
      ),
    );
  }
}

class _ChatRow extends StatelessWidget {
  const _ChatRow({
    required this.medrese,
    required this.chat,
    required this.today,
  });

  final Medrese medrese;
  final Chat chat;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final unread = chat.unread > 0;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: MemberPhoto(
        medreseId: medrese.id,
        userId: chat.otherId,
        name: chat.otherName,
        radius: 24,
      ),
      title: Text(
        displayName(chat.otherName),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        chat.lastMine ? 'Sen: ${chat.lastBody}' : chat.lastBody,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: unread
            ? TextStyle(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              )
            : null,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            dateOnly(chat.lastAt) == today
                ? DateFormat('HH:mm').format(chat.lastAt)
                : formatShortDate(chat.lastAt),
            style: theme.textTheme.bodySmall,
          ),
          if (unread) ...[
            const SizedBox(height: 4),
            Badge(
              label: Text(
                '${chat.unread}',
                semanticsLabel: '${chat.unread} okunmamış mesaj',
              ),
            ),
          ],
        ],
      ),
      onTap: () => context.push(
        ChatPage(
          medrese: medrese,
          otherId: chat.otherId,
          otherName: chat.otherName,
        ),
      ),
    );
  }
}
