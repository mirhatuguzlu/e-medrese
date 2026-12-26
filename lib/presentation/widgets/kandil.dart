import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Yağ kandili: yapılan iş [lit] olunca yanar. Yanma animasyonu bir kez
/// oynar; telefonda animasyonlar kapalıysa doğrudan yanık çizilir.
class Kandil extends StatelessWidget {
  /// Kandil.
  const Kandil({required this.lit, this.size = 44, this.color, super.key});

  /// Yanıyor mu.
  final bool lit;

  /// Genişlik; yükseklik bunun 1,4 katı.
  final double size;

  /// Sönükken çizgi rengi; verilmezse temanın silik rengi.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final off = color ?? Theme.of(context).colorScheme.outline;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: lit ? 1 : 0),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 650),
      curve: Curves.easeOutBack,
      builder: (context, v, _) => CustomPaint(
        size: Size(size, size * 1.4),
        painter: _KandilPainter(v, off),
      ),
    );
  }
}

class _KandilPainter extends CustomPainter {
  _KandilPainter(this.v, this.off);

  /// 0 sönük, 1 yanık; easeOutBack 1'i biraz aşar.
  final double v;
  final Color off;

  @override
  void paint(Canvas canvas, Size s) {
    final t = v.clamp(0.0, 1.0);
    final w = s.width;
    final h = s.height;
    final center = Offset(w / 2, h * 0.52);
    if (t > 0) {
      final r = w * 0.95 * v;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Cini.alev.withValues(alpha: 0.55 * t),
              Cini.alev.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: r)),
      );
    }
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Color.lerp(off, Cini.altin, t)!;
    // Zincirler.
    canvas
      ..drawLine(Offset(w / 2, 0), Offset(w * 0.27, h * 0.3), line)
      ..drawLine(Offset(w / 2, 0), Offset(w * 0.73, h * 0.3), line);
    // Cam gövde: geniş ağız, ince boyun, yuvarlak karın.
    final body = Path()
      ..moveTo(w * 0.2, h * 0.3)
      ..lineTo(w * 0.8, h * 0.3)
      ..quadraticBezierTo(w * 0.72, h * 0.42, w * 0.66, h * 0.46)
      ..cubicTo(w * 0.98, h * 0.58, w * 0.9, h * 0.86, w * 0.6, h * 0.9)
      ..lineTo(w * 0.4, h * 0.9)
      ..cubicTo(w * 0.1, h * 0.86, w * 0.02, h * 0.58, w * 0.34, h * 0.46)
      ..quadraticBezierTo(w * 0.28, h * 0.42, w * 0.2, h * 0.3)
      ..close();
    canvas
      ..drawPath(
        body,
        Paint()
          ..color = Color.lerp(
            off.withValues(alpha: 0.12),
            Cini.altin.withValues(alpha: 0.55),
            t,
          )!,
      )
      ..drawPath(body, line)
      ..drawLine(Offset(w * 0.36, h * 0.97), Offset(w * 0.64, h * 0.97), line);
    if (t == 0) return;
    // Alev.
    final f = v * w * 0.2;
    final y = h * 0.72;
    canvas.drawPath(
      Path()
        ..moveTo(w / 2, y - f * 1.9)
        ..quadraticBezierTo(w / 2 + f * 1.3, y - f * 0.2, w / 2, y + f * 0.5)
        ..quadraticBezierTo(w / 2 - f * 1.3, y - f * 0.2, w / 2, y - f * 1.9),
      Paint()..color = const Color(0xFFFFF6DC),
    );
  }

  @override
  bool shouldRepaint(_KandilPainter old) => old.v != v || old.off != off;
}
