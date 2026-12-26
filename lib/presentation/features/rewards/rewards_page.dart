import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/reward_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/reward.dart';
import 'package:e_medrese/presentation/features/rewards/goal_page.dart';
import 'package:e_medrese/presentation/features/rewards/new_reward_page.dart';
import 'package:e_medrese/presentation/widgets/confirm_dialog.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/presentation/widgets/result_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Hocanın koyduğu ödüller. Hoca ekler ve siler; öğrenci birikmiş puanını
/// görür ve bir ödülü hedef seçer.
class RewardsPage extends ConsumerWidget {
  /// [medrese]'nin ödülleri.
  const RewardsPage({required this.medrese, super.key});

  /// Medrese.
  final Medrese medrese;

  Future<void> _delete(BuildContext context, WidgetRef ref, Reward r) async {
    if (!await confirm(
      context,
      title: 'Ödülü sil',
      message:
          '"${r.title}" silinsin mi? Bunu hedef seçenlerin hedefi de silinir.',
      action: 'Sil',
    )) {
      return;
    }
    final result = await ref.read(rewardRepositoryProvider).deleteReward(r.id);
    if (!context.mounted) return;
    switch (result) {
      case Ok():
        ref.invalidate(rewardsProvider(medrese.id));
        context.showMessage('Ödül silindi.');
      case Err(:final error):
        context.showMessage(error.message);
    }
  }

  Future<void> _request(BuildContext context, WidgetRef ref, Reward r) async {
    if (!await confirm(
      context,
      title: 'Ödülü iste',
      message:
          '"${r.title}" için hocana istek gider. Hocan teslim edince '
          '${formatPoints(r.points)} puan birikmiş puanından düşülür.',
      action: 'İste',
    )) {
      return;
    }
    final result = await ref.read(rewardRepositoryProvider).requestReward(r.id);
    if (!context.mounted) return;
    switch (result) {
      case Ok():
        ref.invalidate(rewardClaimsProvider(medrese.id));
        context.showMessage('İsteğin hocana gitti.');
      case Err(:final error):
        context.showMessage(error.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final staff = medrese.myRole.isStaff;
    final myId = ref.watch(sessionProvider).valueOrNull?.user.id ?? '';
    final claims = staff
        ? null
        : switch (ref.watch(rewardClaimsProvider(medrese.id))) {
            AsyncData(value: Ok(:final value)) => value,
            _ => null,
          };
    final total = claims == null
        ? null
        : switch (ref.watch(weeklyScoresProvider(medrese.id))) {
            AsyncData(value: Ok(:final value)) => rewardBalance(
              value,
              claims,
              myId,
            ),
            _ => null,
          };
    final goal = staff
        ? null
        : switch (ref.watch(myGoalProvider(medrese.id))) {
            AsyncData(value: Ok(:final value)) => value,
            _ => null,
          };

    return Scaffold(
      appBar: AppBar(title: const Text('Ödüller')),
      body: ResultListView<Reward>(
        value: ref.watch(rewardsProvider(medrese.id)),
        onRefresh: () => ref.refresh(rewardsProvider(medrese.id).future),
        separated: false,
        emptyIcon: Icons.card_giftcard,
        emptyText: staff
            ? 'Henüz ödül yok.\nÖğrencilerin hedef seçmesi için ödül ekle.'
            : 'Hocan henüz ödül koymadı.',
        header: total == null
            ? null
            : (_) => Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Birikmiş puanın: ${formatPoints(total)}',
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Biten haftaların puanları toplanır; istediğin '
                      'ödüllerin puanı düşülür.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
        itemBuilder: (context, r) {
          final isGoal = goal?.rewardId == r.id;
          final mine = [...?claims?.where((c) => c.rewardId == r.id)]
            ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
          final last = mine.firstOrNull;
          final pending = last?.pending ?? false;
          final left = total == null || pending ? null : r.points - total;
          return Card(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  leading: ArchIcon(
                    icon: isGoal ? Icons.flag : Icons.card_giftcard,
                    color: isGoal ? Cini.zumrut : Cini.mercan,
                  ),
                  title: Text(r.title),
                  subtitle: Text(
                    [
                      '${formatPoints(r.points)} puan',
                      if (pending) 'İstedin; hocan teslim edecek.',
                      if (last?.rejectedAt != null)
                        'Hocan isteğini reddetti: ${last!.rejectReason}',
                      if (left != null && left <= 0) 'Bu ödüle ulaştın.',
                      if (left != null && left > 0)
                        '${formatPoints(left)} puan kaldı',
                      if (isGoal)
                        'Hedefin, bitiş ${formatShortDate(goal!.deadline)}',
                      if (r.description.isNotEmpty) r.description,
                    ].join('\n'),
                  ),
                  trailing: staff
                      ? IconButton(
                          tooltip: 'Sil',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _delete(context, ref, r),
                        )
                      : const Icon(Icons.chevron_right),
                  onTap: staff
                      ? null
                      : () => context.push(
                          GoalPage(
                            medrese: medrese,
                            reward: r,
                            current: isGoal ? goal : null,
                          ),
                        ),
                ),
                if (left != null && total != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: left <= 0
                        ? FilledButton(
                            onPressed: () => _request(context, ref, r),
                            child: const Text('Ödülü iste'),
                          )
                        : LinearProgressIndicator(
                            value: (total / r.points).clamp(0, 1).toDouble(),
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(4),
                            backgroundColor:
                                theme.colorScheme.surfaceContainerHighest,
                          ),
                  ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: staff
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: const Text('Ödül ekle'),
              onPressed: () => context.push(NewRewardPage(medrese: medrese)),
            )
          : null,
    );
  }
}
