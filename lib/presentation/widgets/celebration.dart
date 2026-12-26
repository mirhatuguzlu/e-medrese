import 'dart:async';
import 'dart:math' as math;

import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Tamamlanan iş için bir anlık kutlama: kandil büyüyerek yanar, ışık
/// tanecikleri dağılır. Dokununca ya da 2,6 sn sonra kapanır.
///
/// Puan yazılmaz; süren dönemin puanı sandığa kadar gizlidir.
Future<void> celebrate(
  BuildContext context, {
  required String title,
  required String message,
}) {
  unawaited(HapticFeedback.heavyImpact());
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: true,
      transitionsBuilder: (_, a, _, child) =>
          FadeTransition(opacity: a, child: child),
      pageBuilder: (_, _, _) => _Celebration(title: title, message: message),
    ),
  );
}

class _Celebration extends StatefulWidget {
  const _Celebration({required this.title, required this.message});

  final String title;
  final String message;

  @override
  State<_Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<_Celebration>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void initState() {
    super.initState();
    unawaited(_c.forward().then((_) => _close()));
  }

  void _close() {
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _close,
      child: ColoredBox(
        color: const Color(0xEB06211A),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) => CustomPaint(
            painter: still ? null : _SparkPainter(_c.value),
            child: child,
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const _LightUp(),
                  const SizedBox(height: 32),
                  Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: Cini.alev,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.message,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: Colors.white,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// İlk karede sönük, sonra yanan büyük kandil.
class _LightUp extends StatefulWidget {
  const _LightUp();

  @override
  State<_LightUp> createState() => _LightUpState();
}

class _LightUpState extends State<_LightUp> {
  bool _lit = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _lit = true);
    });
  }

  @override
  Widget build(BuildContext context) =>
      Kandil(lit: _lit, size: 120, color: Colors.white54);
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    // Sabit tohum: her karede aynı tanecikler ilerler.
    final random = math.Random(11);
    final origin = Offset(s.width / 2, s.height * 0.42);
    final ease = Curves.easeOutCubic.transform(t);
    for (var i = 0; i < 46; i++) {
      final angle = random.nextDouble() * 2 * math.pi;
      final reach = (0.25 + random.nextDouble() * 0.75) * s.width * 0.6;
      final p =
          origin +
          Offset(math.cos(angle), math.sin(angle)) * reach * ease +
          Offset(0, 60 * t * t);
      canvas.drawCircle(
        p,
        1.5 + random.nextDouble() * 2.5,
        Paint()
          ..color = (i.isEven ? Cini.alev : Colors.white).withValues(
            alpha: (1 - t) * 0.9,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.t != t;
}
