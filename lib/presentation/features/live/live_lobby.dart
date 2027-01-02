import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/domain/entities/live_game.dart';
import 'package:e_medrese/presentation/features/live/live_controller.dart';
import 'package:e_medrese/presentation/features/live/live_sky.dart';
import 'package:e_medrese/presentation/widgets/confirm_dialog.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Lobi: dev kod ve katılan herkes için yükselen bir kandil.
class LiveLobby extends ConsumerWidget {
  /// Lobi.
  const LiveLobby({required this.gameId, required this.view, super.key});

  /// Oyun.
  final String gameId;

  /// Görünüm.
  final LiveView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        Text('Oyun kodu', textAlign: TextAlign.center, style: text.titleMedium),
        FittedBox(
          child: Semantics(
            label: 'Oyun kodu ${view.code.split('').join(' ')}',
            excludeSemantics: true,
            child: Text(
              view.code,
              style: text.displayLarge?.copyWith(
                color: Cini.alev,
                fontWeight: FontWeight.w900,
                letterSpacing: 10,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${view.playerCount} kişi hazır',
          textAlign: TextAlign.center,
          style: text.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          !view.isHost
              ? 'Hocanın başlatması bekleniyor.'
              : view.playerCount < view.kind.minPlayers
              ? 'Başlamak için en az ${view.kind.minPlayers} kişi gerekir.'
              : 'Herkes girdiyse başlatabilirsin.',
          textAlign: TextAlign.center,
          style: text.bodyLarge,
        ),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 16,
          children: [
            if (view.isHost)
              for (final p in view.players)
                _Guest(
                  key: ValueKey(p.id),
                  name: p.name,
                  kick: p.id == view.me
                      ? null
                      : KickButton(gameId: gameId, player: p),
                )
            else
              for (final (i, name) in view.names.indexed)
                _Guest(key: ValueKey((i, name)), name: name),
          ],
        ),
      ],
    );
  }
}

class _Guest extends StatelessWidget {
  const _Guest({required this.name, this.kick, super.key});

  final String name;
  final Widget? kick;

  @override
  Widget build(BuildContext context) => Rise(
    from: 2.5,
    child: SizedBox(
      width: 88,
      child: Column(
        children: [
          const Kandil(lit: true, size: 34),
          const SizedBox(height: 4),
          Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          ?kick,
        ],
      ),
    ),
  );
}

/// Hocanın bir oyuncuyu çıkarma düğmesi; önce onay ister.
class KickButton extends ConsumerWidget {
  /// Düğme.
  const KickButton({required this.gameId, required this.player, super.key});

  /// Oyun.
  final String gameId;

  /// Çıkarılacak oyuncu.
  final LivePlayer player;

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    tooltip: '${player.name}: oyundan çıkar',
    icon: const Icon(Icons.person_remove, size: 20),
    onPressed: () async {
      // Onay beklerken adım değişip düğme kalkabilir; istek yine gitsin.
      final game = ref.read(liveControllerProvider(gameId).notifier);
      if (!await confirm(
        context,
        title: 'Oyundan çıkar',
        message: '${player.name} bu oyuna yeniden giremez.',
        action: 'Çıkar',
      )) {
        return;
      }
      final failure = await game.act((r) => r.kick(gameId, player.id));
      if (failure != null && context.mounted) {
        context.showMessage(failure.message);
      }
    },
  );
}
