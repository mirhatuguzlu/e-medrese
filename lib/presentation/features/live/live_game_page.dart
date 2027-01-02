import 'package:e_medrese/presentation/features/live/live_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Oyunun lobiden kürsüye bütün adımları.
class LiveGamePage extends ConsumerWidget {
  /// [gameId] oyunu.
  const LiveGamePage({required this.gameId, super.key});

  /// Oyun.
  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: Center(
      child: Text(
        ref.watch(liveControllerProvider(gameId)).view?.phase.name ?? '',
      ),
    ),
  );
}
