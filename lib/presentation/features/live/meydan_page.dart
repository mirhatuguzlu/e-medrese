import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/live_repository.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/domain/entities/live_game.dart';
import 'package:e_medrese/presentation/features/live/live_game_page.dart';
import 'package:e_medrese/presentation/features/live/live_join_page.dart';
import 'package:e_medrese/presentation/features/live/live_setup_page.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Meydan: medreseyle birlikte oynanan canlı oyunların girişi.
class MeydanPage extends ConsumerWidget {
  /// Meydan.
  const MeydanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = switch (ref.watch(myLiveGameProvider).valueOrNull) {
      Ok(:final value) => value,
      _ => null,
    };
    final staff = switch (ref.watch(myMedresesProvider).valueOrNull) {
      Ok(:final value) => value.any((m) => m.myRole.isStaff),
      _ => false,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Meydan')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(myLiveGameProvider.future),
        child: ListView(
          padding: const EdgeInsets.only(top: 8, bottom: 32),
          children: [
            Panel(
              children: [
                if (mine != null)
                  NavRow(
                    icon: Icons.play_circle,
                    color: Cini.mercan,
                    title: 'Oyuna dön',
                    subtitle: 'Kaldığın yerden sürdür',
                    page: LiveGamePage(gameId: mine),
                  ),
                const NavRow(
                  icon: Icons.pin,
                  color: Cini.zumrut,
                  title: 'Kodla katıl',
                  subtitle: 'Hocanın açtığı oyuna gir',
                  page: LiveJoinPage(),
                ),
              ],
            ),
            if (staff)
              const Panel(
                title: 'Oyun başlat',
                children: [
                  NavRow(
                    icon: Icons.emoji_events,
                    color: Cini.firuze,
                    title: 'Canlı yarışma',
                    subtitle: 'Herkes aynı anda, hızlı olan öne geçer',
                    page: LiveSetupPage(kind: LiveKind.yarisma),
                  ),
                  NavRow(
                    icon: Icons.local_fire_department,
                    color: Cini.lacivert,
                    title: 'Son kandil',
                    subtitle: 'Üç kandil, yanlışta biri söner',
                    page: LiveSetupPage(kind: LiveKind.sonKandil),
                  ),
                  NavRow(
                    icon: Icons.theater_comedy,
                    color: Cini.erguvan,
                    title: 'Casus',
                    subtitle: 'Kelimeyi bilmeyeni konuşarak bulun',
                    page: LiveSetupPage(kind: LiveKind.casus),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
