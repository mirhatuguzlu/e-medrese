import 'dart:async';

import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/live_repository.dart';
import 'package:e_medrese/domain/entities/live_game.dart';
import 'package:e_medrese/presentation/features/live/live_casus.dart';
import 'package:e_medrese/presentation/features/live/live_controller.dart';
import 'package:e_medrese/presentation/features/live/live_lobby.dart';
import 'package:e_medrese/presentation/features/live/live_podium.dart';
import 'package:e_medrese/presentation/features/live/live_quiz.dart';
import 'package:e_medrese/presentation/features/live/live_sky.dart';
import 'package:e_medrese/presentation/widgets/confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Oyunun lobiden kürsüye bütün adımları; adıma göre içerik değişir.
class LiveGamePage extends ConsumerStatefulWidget {
  /// [gameId] oyunu.
  const LiveGamePage({required this.gameId, super.key});

  /// Oyun.
  final String gameId;

  @override
  ConsumerState<LiveGamePage> createState() => _LiveGamePageState();
}

class _LiveGamePageState extends ConsumerState<LiveGamePage> {
  @override
  void initState() {
    super.initState();
    _awake(on: true);
  }

  @override
  void dispose() {
    _awake(on: false);
    super.dispose();
  }

  /// Ekran açık tutulamazsa oyun yine oynanır.
  void _awake({required bool on}) =>
      unawaited(WakelockPlus.toggle(enable: on).catchError((_) {}));

  /// Ekrandan çıkar; Meydan "Oyuna dön"ü yeniden sorar.
  void _close() {
    ref.invalidate(myLiveGameProvider);
    Navigator.of(context).pop();
  }

  Future<void> _exit() async {
    final state = ref.read(liveControllerProvider(widget.gameId));
    final view = state.view;
    if (view == null || state.closed) return _close();
    final over = view.phase == LivePhase.podium;
    if (!over &&
        !await confirm(
          context,
          title: 'Oyundan çık',
          message: view.isHost
              ? 'Oyun sen yokken de sürer. Meydan’daki "Oyuna dön" ile geri '
                    'gelebilirsin.'
              : view.kind == LiveKind.sonKandil && view.phase != LivePhase.lobby
              ? 'Çıkarsan bu oyuna geri dönemezsin.'
              : 'Aynı kodla yeniden girebilirsin.',
          action: 'Çık',
        )) {
      return;
    }
    if (!view.isHost) {
      // Bağlantı yoksa da çıkılır; oyun bir süre "Oyuna dön"de kalır.
      await ref.read(liveRepositoryProvider).leave(widget.gameId);
    }
    if (mounted) _close();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(liveControllerProvider(widget.gameId));
    final view = state.view;
    final over = view?.phase == LivePhase.podium;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_exit());
      },
      child: LiveSky(
        child: Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            leading: IconButton(
              tooltip: 'Çık',
              onPressed: _exit,
              icon: const Icon(Icons.close),
            ),
            title: Text(switch (view) {
              null => 'Meydan',
              LiveView(round: 0) ||
              LiveView(phase: LivePhase.podium) => view.kind.label,
              LiveView(kind: LiveKind.casus) =>
                'Tur ${view.round}/${view.rounds}',
              _ => 'Soru ${view.round}/${view.rounds}',
            }),
          ),
          body: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.offline) const _Offline(),
                Expanded(
                  child: state.closed && !over
                      ? const _Closed()
                      : view == null
                      ? const Center(child: CircularProgressIndicator())
                      : AnimatedSwitcher(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 350),
                          child: KeyedSubtree(
                            // Soru ile açıklaması aynı ekrandır.
                            key: ValueKey((
                              view.round,
                              view.phase == LivePhase.reveal
                                  ? LivePhase.question
                                  : view.phase,
                            )),
                            child: _step(view),
                          ),
                        ),
                ),
                if (view != null && view.isHost && !state.closed)
                  HostBar(gameId: widget.gameId, view: view, onClosed: _close)
                else if (over || state.closed)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: FilledButton(
                      onPressed: _exit,
                      child: const Text('Meydan’a dön'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _step(LiveView view) => switch (view.phase) {
    LivePhase.lobby => LiveLobby(gameId: widget.gameId, view: view),
    LivePhase.countdown => _Countdown(gameId: widget.gameId),
    LivePhase.podium => LivePodium(gameId: widget.gameId, view: view),
    LivePhase.question ||
    LivePhase.reveal => LiveQuiz(gameId: widget.gameId, view: view),
    _ => LiveCasus(gameId: widget.gameId, view: view),
  };
}

class _Offline extends StatelessWidget {
  const _Offline();

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: const ColoredBox(
      color: Cini.mercan,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Text(
          'Bağlanıyor… Oyun sürüyor.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white),
        ),
      ),
    ),
  );
}

class _Closed extends StatelessWidget {
  const _Closed();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text('Oyun kapandı', style: text.headlineMedium),
            const SizedBox(height: 8),
            const Text(
              'Hoca oyunu kapattı ya da artık bu oyunda değilsin.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Tam ekran 3-2-1.
class _Countdown extends StatelessWidget {
  const _Countdown({required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context) => LiveClock(
    gameId: gameId,
    builder: (context, left) {
      final n = secondsLeft(left).clamp(1, 3);
      final number = Text(
        '$n',
        style: const TextStyle(
          fontSize: 200,
          fontWeight: FontWeight.w900,
          color: Cini.alev,
        ),
      );
      return Center(
        child: Semantics(
          liveRegion: true,
          child: FittedBox(
            child: MediaQuery.disableAnimationsOf(context)
                ? number
                : number
                      .animate(key: ValueKey(n))
                      .scaleXY(
                        begin: 1.8,
                        end: 1,
                        duration: 500.ms,
                        curve: Curves.easeOutBack,
                      )
                      .fadeIn(duration: 200.ms),
          ),
        ),
      );
    },
  );
}

/// Hocanın düğmeleri; yalnız o adımda işe yarayanlar çıkar.
class HostBar extends ConsumerWidget {
  /// Düğmeler.
  const HostBar({
    required this.gameId,
    required this.view,
    required this.onClosed,
    super.key,
  });

  /// Oyun.
  final String gameId;

  /// Hocanın görünümü.
  final LiveView view;

  /// Oyun kapatılınca.
  final VoidCallback onClosed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<bool> act(
      Future<AppFailure?> Function(LiveController game) action,
    ) => liveAct(context, ref, gameId, action);

    Future<void> finish() async {
      if (await confirm(
            context,
            title: 'Oyun bitsin mi?',
            message: 'Süren soru ya da tur sayılmaz, sonuçlar açılır.',
            action: 'Oyunu bitir',
          ) &&
          context.mounted) {
        await act((g) => g.act((r) => r.finish(gameId)));
      }
    }

    Future<void> close() async {
      if (await confirm(
            context,
            title: 'Oyun kapansın mı?',
            message: 'Oyunun bütün kayıtları hemen silinir.',
            action: 'Oyunu kapat',
          ) &&
          context.mounted &&
          await act((g) => g.act((r) => r.close(gameId)))) {
        onClosed();
      }
    }

    final phase = view.phase;
    final pausable = phase == LivePhase.reveal || phase == LivePhase.result;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: 10,
        runSpacing: 8,
        children: [
          if (phase == LivePhase.lobby || phase == LivePhase.podium)
            OutlinedButton(onPressed: close, child: const Text('Kapat'))
          else
            OutlinedButton(onPressed: finish, child: const Text('Bitir')),
          if (pausable && !view.held)
            OutlinedButton(
              onPressed: () => act((g) => g.act((r) => r.hold(gameId))),
              child: const Text('Beklet'),
            ),
          if (phase == LivePhase.lobby)
            FilledButton(
              onPressed: view.playerCount < view.kind.minPlayers
                  ? null
                  : () => act((g) => g.act((r) => r.start(gameId))),
              child: const Text('Başlat'),
            ),
          if (pausable)
            FilledButton(
              onPressed: () => act((g) => g.skip()),
              child: const Text('Devam'),
            ),
          if (phase == LivePhase.discuss)
            FilledButton(
              onPressed: () => act((g) => g.skip()),
              child: const Text('Oylamaya geç'),
            ),
        ],
      ),
    );
  }
}
