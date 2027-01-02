import 'dart:async';
import 'dart:math';

import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/domain/entities/live_game.dart';
import 'package:e_medrese/domain/entities/prayer.dart';
import 'package:e_medrese/presentation/features/live/live_controller.dart';
import 'package:e_medrese/presentation/widgets/sky_scene.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Oyunun gece zemini. Telefonun teması ne olursa olsun içerik koyu temadadır.
class LiveSky extends StatelessWidget {
  /// Zemin.
  const LiveSky({required this.child, super.key});

  /// Oyunun ekranı.
  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(
    data: appTheme(
      Brightness.dark,
    ).copyWith(scaffoldBackgroundColor: Colors.transparent),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: SkyScene.colors(Vakit.yatsi),
        ),
      ),
      child: CustomPaint(painter: const _Stars(), child: child),
    ),
  );
}

class _Stars extends CustomPainter {
  const _Stars();

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(7);
    for (var i = 0; i < 70; i++) {
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height * 0.75,
        ),
        0.5 + random.nextDouble() * 1.1,
        Paint()
          ..color = Colors.white.withValues(
            alpha: 0.15 + random.nextDouble() * 0.4,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_Stars old) => false;
}

/// Adımların toplam süresi; sayaç halkası için.
extension LivePhaseSeconds on LiveView {
  /// Sunucunun bu adıma verdiği saniye.
  int get phaseSeconds => switch (phase) {
    LivePhase.question => seconds,
    LivePhase.countdown => 3,
    LivePhase.reveal => 8,
    LivePhase.secret || LivePhase.result => 10,
    LivePhase.clue || LivePhase.vote => 20,
    LivePhase.discuss => 60,
    LivePhase.guess => 15,
    LivePhase.lobby || LivePhase.podium => 0,
  };
}

/// Süren adımın kalanıyla sık sık yeniden çizer; son 5 saniyede her saniye
/// titretir.
class LiveClock extends ConsumerStatefulWidget {
  /// [gameId] oyununun saati.
  const LiveClock({required this.gameId, required this.builder, super.key});

  /// Oyun.
  final String gameId;

  /// Kalan süreyle çizer.
  final Widget Function(BuildContext context, Duration remaining) builder;

  @override
  ConsumerState<LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends ConsumerState<LiveClock> {
  late final Timer _timer;
  int _last = 0;

  Duration get _remaining => ref
      .read(liveControllerProvider(widget.gameId))
      .remaining(ref.read(liveClockProvider)());

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      final now = secondsLeft(_remaining);
      if (now != _last && now > 0 && now <= 5) {
        unawaited(HapticFeedback.selectionClick());
      }
      _last = now;
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _remaining);
}

/// Ekrana yazılan saniye; yukarı yuvarlanır.
int secondsLeft(Duration d) => (d.inMilliseconds / 1000).ceil();

/// Kalan süre halkası. Son 5 saniyede kızarır ve her saniye atar.
class LiveTimer extends StatelessWidget {
  /// Sayaç.
  const LiveTimer({required this.remaining, required this.total, super.key});

  /// Kalan.
  final Duration remaining;

  /// Adımın toplam saniyesi.
  final int total;

  @override
  Widget build(BuildContext context) {
    final seconds = secondsLeft(remaining);
    final hurry = seconds <= 5;
    final color = hurry ? const Color(0xFFFF8A70) : Cini.alev;
    final ring = SizedBox.square(
      dimension: 64,
      child: CustomPaint(
        painter: _Ring(
          total == 0 ? 0 : remaining.inMilliseconds / (total * 1000),
          color,
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: FittedBox(
            child: Text(
              '$seconds',
              style: TextStyle(color: color, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ),
    );
    return Semantics(
      label: '$seconds saniye kaldı',
      liveRegion: seconds == 5,
      excludeSemantics: true,
      child: !hurry || MediaQuery.disableAnimationsOf(context)
          ? ring
          : ring
                .animate(key: ValueKey(seconds))
                .scaleXY(begin: 1.22, end: 1, duration: 450.ms),
    );
  }
}

class _Ring extends CustomPainter {
  _Ring(this.part, this.color);

  final double part;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(4);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawOval(rect, line..color = Colors.white.withValues(alpha: 0.15))
      ..drawArc(
        rect,
        -pi / 2,
        2 * pi * part.clamp(0.0, 1.0),
        false,
        line..color = color,
      );
  }

  @override
  bool shouldRepaint(_Ring old) => old.part != part || old.color != color;
}

/// Alttan yükselerek belirir; animasyon kapalıysa doğrudan çizilir.
class Rise extends StatelessWidget {
  /// Yükselen içerik.
  const Rise({
    required this.child,
    this.delay = Duration.zero,
    this.from = 0.6,
    super.key,
  });

  /// İçerik.
  final Widget child;

  /// Ne kadar sonra belirir.
  final Duration delay;

  /// Kendi boyunun kaç katı aşağıdan gelir.
  final double from;

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? child
      : child
            .animate()
            .fadeIn(delay: delay, duration: 350.ms)
            .slideY(
              delay: delay,
              begin: from,
              end: 0,
              duration: 650.ms,
              curve: Curves.easeOutBack,
            );
}

/// Doğru cevapta içeriğin arkasından bir kez ışık saçar.
class LightBurst extends StatelessWidget {
  /// Patlama.
  const LightBurst({required this.child, super.key});

  /// Önde duran içerik.
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 900),
    curve: Curves.easeOutCubic,
    builder: (_, t, child) => CustomPaint(painter: _Burst(t), child: child),
    child: child,
  );
}

class _Burst extends CustomPainter {
  _Burst(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t == 0 || t == 1) return;
    final center = size.center(Offset.zero);
    final paint = Paint()..color = Cini.alev.withValues(alpha: 1 - t);
    for (var i = 0; i < 20; i++) {
      final angle = i * pi / 10;
      final reach = (i.isEven ? 0.55 : 0.4) * size.width * t;
      canvas.drawCircle(
        center + Offset(cos(angle), sin(angle)) * reach,
        5 * (1 - t) + 1,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Burst old) => old.t != t;
}

/// Oyuna bir istek yollar; olmazsa nedenini yazar. Olduysa `true`.
Future<bool> liveAct(
  BuildContext context,
  WidgetRef ref,
  String gameId,
  Future<AppFailure?> Function(LiveController game) action,
) async {
  final failure = await action(
    ref.read(liveControllerProvider(gameId).notifier),
  );
  if (failure != null && context.mounted) context.showMessage(failure.message);
  return failure == null;
}
