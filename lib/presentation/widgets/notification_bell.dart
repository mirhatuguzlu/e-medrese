import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/notification_repository.dart';
import 'package:e_medrese/presentation/features/notifications/notifications_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ana sekmelerin sağ üstündeki zil; okunmamış bildirim sayısını gösterir.
class NotificationBell extends ConsumerWidget {
  /// Zil.
  const NotificationBell({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    // Önce liste yenilenir ki yeni gelenler bu açılışta kalın görünsün.
    ref.invalidate(notificationsProvider);
    final repository = ref.read(notificationRepositoryProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    final page = context.push(const NotificationsPage());
    await container.read(notificationsProvider.future);
    await repository.markAllRead();
    container.invalidate(unreadCountProvider);
    await page;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = switch (ref.watch(unreadCountProvider)) {
      AsyncData(value: Ok(:final value)) => value,
      _ => 0,
    };
    return IconButton(
      tooltip: 'Bildirimler',
      onPressed: () => _open(context, ref),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text('$unread'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}
