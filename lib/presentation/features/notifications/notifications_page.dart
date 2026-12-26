import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/notification_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/app_notification.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:e_medrese/presentation/features/notifications/open_notification.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/presentation/widgets/result_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Gelen bildirimler, güne göre. Zille açılınca hepsi okundu sayılır
/// (NotificationBell); bu açılışta yeni olanların kandili yanar. Dokununca
/// ilgili sayfa açılır.
class NotificationsPage extends ConsumerWidget {
  /// Bildirimler sayfası.
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final value = ref.watch(notificationsProvider);
    // Her günün ilk bildirimi; başlık onun üstüne yazılır.
    final firsts = <DateTime, String>{};
    if (value case AsyncData(value: Ok(value: final list))) {
      for (final n in list) {
        firsts.putIfAbsent(dateOnly(n.createdAt), () => n.id);
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Bildirimler')),
      body: ResultListView<AppNotification>(
        value: value,
        onRefresh: () => ref.refresh(notificationsProvider.future),
        emptyIcon: Icons.notifications_none,
        emptyText:
            'Henüz bildirim yok. Duyuru, ödev ve mesaj geldiğinde burada '
            'görürsün.',
        separated: false,
        itemBuilder: (context, n) {
          final day = dateOnly(n.createdAt);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (firsts[day] == n.id)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Text(
                    dayHeading(day, today),
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              _Row(notification: n),
            ],
          );
        },
      ),
    );
  }
}

/// Bildirimlerin gün başlığı: Bugün, Dün, `28.10 Salı`; başka yılsa
/// `28.10.2025`.
String dayHeading(DateTime day, DateTime today) {
  if (day == today) return 'Bugün';
  if (day == DateTime(today.year, today.month, today.day - 1)) return 'Dün';
  return day.year == today.year
      ? formatDay(day)
      : DateFormat('dd.MM.yyyy').format(day);
}

class _Row extends ConsumerWidget {
  const _Row({required this.notification});

  final AppNotification notification;

  /// Türün simgesi ve rengi.
  static (IconData, Color) _look(String kind) => switch (kind) {
    'announcement' => (Icons.campaign, Cini.lacivert),
    'homework' ||
    'homework_done' ||
    'homework_reviewed' => (Icons.assignment, Cini.mercan),
    'hatim' => (Icons.menu_book, Cini.zumrut),
    'message' => (Icons.mail, Cini.firuze),
    'reward' ||
    'reward_rejected' ||
    'reward_request' => (Icons.card_giftcard, Cini.erguvan),
    'period_ready' => (Icons.star, Cini.erguvan),
    'course_assigned' => (Icons.school, Cini.lacivert),
    'icazet_request' ||
    'icazet_approved' ||
    'icazet_rejected' => (Icons.workspace_premium, Cini.lacivert),
    'comment' || 'lesson_comment' => (Icons.forum, Cini.firuze),
    'post_download' => (Icons.download_done, Cini.firuze),
    'task_started' ||
    'task_paused' ||
    'task_resumed' ||
    'task_finished' ||
    'reminder' => (Icons.task_alt, Cini.zumrut),
    _ => (Icons.notifications, Cini.zeytin),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final n = notification;
    final (icon, color) = _look(n.kind);
    return ListTile(
      leading: ArchIcon(icon: icon, color: color),
      title: Text(
        n.title,
        style: TextStyle(
          fontWeight: n.read ? FontWeight.w500 : FontWeight.w800,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (n.body.isNotEmpty) Text(n.body),
          Text(
            DateFormat('HH:mm').format(n.createdAt),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      trailing: Semantics(
        label: n.read ? null : 'Okunmadı',
        child: Kandil(
          lit: !n.read,
          size: 20,
          color: theme.colorScheme.outlineVariant,
        ),
      ),
      onTap: () => openNotification(context, ref, n),
    );
  }
}
