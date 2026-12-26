import 'dart:math' as math;

import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/domain/entities/prayer.dart';
import 'package:flutter/material.dart';

/// Vaktin göğü altında cami silüeti ve iki minare arasında mahya.
///
/// Mahyadaki her ışık [lights]'ın bir öğesidir (haftanın günü, talebe…);
/// `true` olan yanar. [child] göğün üst kısmına yazılır; yazı ve simge
/// rengi vakte göre okunur seçilir.
class SkyScene extends StatelessWidget {
  /// Gök.
  const SkyScene({
    required this.vakit,
    required this.lights,
    required this.child,
    this.semanticsLabel,
    this.sceneHeight = 120,
    super.key,
  });

  /// Göğün rengi.
  final Vakit vakit;

  /// Mahyanın ışıkları.
  final List<bool> lights;

  /// Üstteki içerik.
  final Widget child;

  /// Ekran okuyucunun mahya için söyleyeceği (ör. "7 günün 4'ü tamam").
  final String? semanticsLabel;

  /// Silüet ve mahyanın yüksekliği.
  final double sceneHeight;

  /// Vaktin gök renkleri, yukarıdan aşağı.
  static List<Color> colors(Vakit v) => switch (v) {
    Vakit.imsak => const [
      Color(0xFF1B2C5B),
      Color(0xFF5A5C94),
      Color(0xFFE3A58B),
    ],
    Vakit.gunes => const [
      Color(0xFF1F6C86),
      Color(0xFF3F97A6),
      Color(0xFFF1D9A0),
    ],
    Vakit.ogle => const [
      Color(0xFF0F6276),
      Color(0xFF26899A),
      Color(0xFFA9DAD8),
    ],
    Vakit.ikindi => const [
      Color(0xFF17586B),
      Color(0xFF3C8288),
      Color(0xFFF0C98A),
    ],
    Vakit.aksam => const [
      Color(0xFF3A2A5E),
      Color(0xFF9B4560),
      Color(0xFFF0A060),
    ],
    Vakit.yatsi => const [
      Color(0xFF061B22),
      Color(0xFF0B3340),
      Color(0xFF14524F),
    ],
  };

  /// Göğün üstüne yazılan yazının rengi.
  static const Color onSky = Colors.white;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors(vakit),
          stops: const [0, 0.6, 1],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Theme(
            data: theme.copyWith(
              iconTheme: const IconThemeData(color: onSky),
              textTheme: theme.textTheme.apply(
                bodyColor: onSky,
                displayColor: onSky,
              ),
            ),
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: onSky),
              child: IconTheme.merge(
                data: const IconThemeData(color: onSky),
                child: child,
              ),
            ),
          ),
          Semantics(
            label: semanticsLabel,
            child: SizedBox(
              height: sceneHeight,
              child: TweenAnimationBuilder<double>(
                // Işıklar açılışta soldan sağa bir kez yanar.
                tween: Tween(begin: 0, end: 1),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 900),
                builder: (context, t, _) => CustomPaint(
                  painter: _MahyaPainter(
                    lights: lights,
                    t: t,
                    ground: theme.colorScheme.surface,
                    night: vakit == Vakit.yatsi || vakit == Vakit.imsak,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MahyaPainter extends CustomPainter {
  _MahyaPainter({
    required this.lights,
    required this.t,
    required this.ground,
    required this.night,
  });

  final List<bool> lights;
  final double t;
  final Color ground;
  final bool night;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final h = s.height;
    if (night) {
      final star = Paint()..color = Colors.white70;
      // Sabit tohum: yıldızlar her çizimde aynı yerde.
      final random = math.Random(7);
      for (var i = 0; i < 22; i++) {
        canvas.drawCircle(
          Offset(random.nextDouble() * w, random.nextDouble() * h * 0.7),
          0.5 + random.nextDouble(),
          star,
        );
      }
    }

    final silhouette = Paint()..color = ground;
    final left = w * 0.1;
    final right = w * 0.9;
    for (final x in [left, right]) {
      _minaret(canvas, x, h, silhouette);
    }
    // Ortada büyük kubbe, yanlarında küçükler.
    _dome(canvas, Offset(w / 2, h), w * 0.16, h * 0.33, silhouette);
    _dome(canvas, Offset(w * 0.31, h), w * 0.1, h * 0.2, silhouette);
    _dome(canvas, Offset(w * 0.69, h), w * 0.1, h * 0.2, silhouette);
    canvas.drawRect(Rect.fromLTRB(0, h * 0.94, w, h + 1), silhouette);

    // İp, iki şerefe arasında sarkar.
    final a = Offset(left, h * 0.24);
    final b = Offset(right, h * 0.24);
    final sag = h * 0.2;
    Offset at(double x) =>
        Offset(a.dx + (b.dx - a.dx) * x, a.dy + sag * 4 * x * (1 - x));
    final rope = Path()..moveTo(a.dx, a.dy);
    for (var i = 1; i <= 24; i++) {
      final p = at(i / 24);
      rope.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      rope,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white54,
    );
    final n = lights.length;
    if (n == 0) return;
    final radius = math.min(6, w * 0.8 / n * 0.3).toDouble();
    for (var i = 0; i < n; i++) {
      final x = (i + 1) / (n + 1);
      final p = at(x) + Offset(0, radius + 3);
      final on = lights[i] ? ((t * 1.4 - x * 0.9) * 3).clamp(0.0, 1.0) : 0.0;
      if (on > 0) {
        canvas.drawCircle(
          p,
          radius * 3.2,
          Paint()
            ..shader = RadialGradient(
              colors: [
                Cini.alev.withValues(alpha: 0.75 * on),
                Cini.alev.withValues(alpha: 0),
              ],
            ).createShader(Rect.fromCircle(center: p, radius: radius * 3.2)),
        );
      }
      canvas
        ..drawCircle(
          p,
          radius,
          Paint()
            ..color = Color.lerp(
              Colors.black.withValues(alpha: 0.28),
              const Color(0xFFFFF1C9),
              on,
            )!,
        )
        ..drawCircle(
          p,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = Color.lerp(Colors.white70, Cini.altin, on)!,
        );
    }
  }

  void _minaret(Canvas canvas, double x, double h, Paint paint) {
    const half = 4.5;
    canvas
      ..drawPath(
        Path()
          ..moveTo(x, 0)
          ..lineTo(x + half, h * 0.17)
          ..lineTo(x - half, h * 0.17)
          ..close(),
        paint,
      )
      ..drawRect(Rect.fromLTRB(x - half + 1, h * 0.15, x + half - 1, h), paint)
      ..drawRect(
        Rect.fromLTRB(x - half - 3, h * 0.24, x + half + 3, h * 0.28),
        paint,
      )
      ..drawRect(Rect.fromLTRB(x - half - 1, h * 0.7, x + half + 1, h), paint);
  }

  void _dome(Canvas canvas, Offset base, double r, double height, Paint p) {
    final top = base.dy - height;
    canvas
      ..drawPath(
        Path()
          ..moveTo(base.dx - r, base.dy)
          ..lineTo(base.dx - r, base.dy - height * 0.35)
          ..cubicTo(
            base.dx - r,
            top + height * 0.12,
            base.dx - r * 0.45,
            top,
            base.dx,
            top,
          )
          ..cubicTo(
            base.dx + r * 0.45,
            top,
            base.dx + r,
            top + height * 0.12,
            base.dx + r,
            base.dy - height * 0.35,
          )
          ..lineTo(base.dx + r, base.dy)
          ..close(),
        p,
      )
      ..drawRect(
        Rect.fromCenter(center: Offset(base.dx, top - 4), width: 2, height: 9),
        p,
      );
  }

  @override
  bool shouldRepaint(_MahyaPainter old) =>
      old.t != t ||
      old.ground != ground ||
      old.night != night ||
      !_same(old.lights, lights);

  static bool _same(List<bool> a, List<bool> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
