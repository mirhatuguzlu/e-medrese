import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/teacher_rank_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Hocanın adının yanındaki rütbesi. Öğrencide, yüklenirken ve hatada hiçbir
/// şey çizmez.
class RankLabel extends ConsumerWidget {
  /// [medreseId]'deki [userId]'nin rütbesi.
  const RankLabel({required this.medreseId, required this.userId, super.key});

  /// Medrese.
  final String medreseId;

  /// Hoca.
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rank = switch (ref.watch(teacherRanksProvider(medreseId))) {
      AsyncData(value: Ok(:final value)) => value[userId],
      _ => null,
    };
    if (rank == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final color = theme.colorScheme.tertiary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.workspace_premium, size: 18, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            rank.label,
            style: theme.textTheme.titleSmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
