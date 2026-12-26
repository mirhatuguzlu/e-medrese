import 'dart:async';
import 'dart:math' as math;

import 'package:adhan_dart/adhan_dart.dart' show Coordinates, Qibla;
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/prayer_repository.dart';
import 'package:e_medrese/domain/entities/prayer.dart';
import 'package:e_medrese/presentation/features/worship/city_page.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/services/compass_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Kıble: telefon çevrildikçe ok Kâbe'yi gösterir, hizalanınca kandil yanar.
class QiblaPage extends ConsumerWidget {
  /// Sayfa.
  const QiblaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final city = ref.watch(cityProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Kıble')),
      body: city == null
          ? const NoCityView(
              message:
                  'Kıble yönü şehrine göre hesaplanır; konum izni istemeyiz.',
            )
          : _QiblaView(key: ValueKey(city.name), city: city),
    );
  }
}

class _QiblaView extends ConsumerStatefulWidget {
  const _QiblaView({required this.city, super.key});

  final City city;

  @override
  ConsumerState<_QiblaView> createState() => _QiblaViewState();
}

class _QiblaViewState extends ConsumerState<_QiblaView> {
  late final double _bearing = Qibla.qibla(
    Coordinates(widget.city.latitude, widget.city.longitude),
  );

  /// Telefonun yönü, 360'ta sıfırlanmadan biriken; ilk ölçüme kadar `null`.
  double? _heading;
  bool _aligned = false;

  void _onHeading(double heading) {
    final off = turnTo(0, _bearing - heading).abs();
    // Eşikte titremesin: 3°'de yanar, 6°'yi geçince söner.
    final aligned = off <= (_aligned ? 6 : 3);
    if (aligned && !_aligned) unawaited(HapticFeedback.heavyImpact());
    setState(() {
      _heading = turnTo(_heading ?? 0, heading);
      _aligned = aligned;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(compassProvider, (_, next) {
      if (next case AsyncData(:final value)) _onHeading(value);
    });
    final noSensor = ref.watch(compassProvider).hasError;
    final theme = Theme.of(context);
    final heading = _heading;
    final degrees = _bearing.round();
    final (title, message) = switch (heading) {
      _ when noSensor => (
        'Kuzeyden $degrees derece',
        'Telefonunda pusula sensörü yok, bu yüzden ok dönmez. Kuzeyi '
            'bulup saat yönünde $degrees derece dön: kıble '
            '${_direction(_bearing)} yönünde.',
      ),
      null => (
        'Pusula hazırlanıyor',
        'Telefonunu düz tut ve havada sekiz çizer gibi çevir.',
      ),
      _ when _aligned => (
        'Kıbleye dönüksün',
        'Telefonun üst kenarı Kâbe’yi gösteriyor.',
      ),
      final h => switch (turnTo(0, _bearing - h).round()) {
        final d when d > 0 => ('Sağa dön', 'Kıbleye $d derece kaldı.'),
        final d => ('Sola dön', 'Kıbleye ${-d} derece kaldı.'),
      },
    };
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 32),
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedRotation(
                      turns: -(heading ?? 0) / 360,
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: _DialPainter(
                          bearing: _bearing,
                          colors: theme.colorScheme,
                          aligned: _aligned,
                        ),
                      ),
                    ),
                    Kandil(lit: _aligned, size: 72),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
            ],
          ),
        ),
        Panel(
          children: [
            if (!noSensor)
              const ListTile(
                leading: Icon(Icons.all_inclusive),
                title: Text('Ok şaşarsa'),
                subtitle: Text(
                  'Mıknatıslı kılıftan, metalden ve hoparlörden uzaklaş; '
                  'telefonu havada sekiz çizer gibi birkaç kez çevir.',
                ),
              ),
            NavRow(
              icon: Icons.location_city,
              color: Cini.firuze,
              title: 'Şehir',
              subtitle: '${widget.city.name}, kuzeyden $degrees derece',
              page: const CityPage(),
            ),
          ],
        ),
      ],
    );
  }
}

String _direction(double bearing) => const [
  'kuzey',
  'kuzeydoğu',
  'doğu',
  'güneydoğu',
  'güney',
  'güneybatı',
  'batı',
  'kuzeybatı',
][(bearing / 45).round() % 8];

/// Yön halkası: çentikler, kuzey harfi ve Kâbe'yi gösteren kemerli ok.
class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.bearing,
    required this.colors,
    required this.aligned,
  });

  final double bearing;
  final ColorScheme colors;
  final bool aligned;

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width / 2;
    canvas
      ..drawCircle(c, r, Paint()..color = colors.surfaceContainerLow)
      ..drawCircle(
        c,
        r - 1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = colors.outlineVariant,
      );
    final tick = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2;
    for (var i = 0; i < 72; i++) {
      final a = i * math.pi / 36;
      final major = i % 18 == 0;
      final dir = Offset(math.sin(a), -math.cos(a));
      canvas.drawLine(
        c + dir * (r - 8),
        c + dir * (r - (major ? 20 : 14)),
        tick..color = major ? colors.onSurface : colors.outline,
      );
    }
    const letters = {'K': 0, 'D': 90, 'G': 180, 'B': 270};
    for (final MapEntry(key: letter, value: degrees) in letters.entries) {
      final a = degrees * math.pi / 180;
      final text = TextPainter(
        text: TextSpan(
          text: letter,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: letter == 'K' ? colors.error : colors.onSurfaceVariant,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(
        canvas,
        c +
            Offset(math.sin(a), -math.cos(a)) * (r - 34) -
            text.size.center(Offset.zero),
      );
    }
    // Kıble: halkanın içinde mihrap kemeri, tepesi Kâbe'ye bakar.
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(bearing * math.pi / 180);
    final color = aligned ? Cini.altin : colors.primary;
    final arch = Rect.fromLTWH(-20, -r + 26, 40, 46);
    canvas
      ..drawPath(const ArchBorder().getOuterPath(arch), Paint()..color = color)
      ..drawRect(
        Rect.fromCenter(
          center: arch.center.translate(0, 7),
          width: 17,
          height: 17,
        ),
        Paint()..color = const Color(0xFF14181A),
      )
      ..drawRect(
        Rect.fromCenter(
          center: arch.center.translate(0, 4),
          width: 17,
          height: 3,
        ),
        Paint()..color = Cini.alev,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.bearing != bearing || old.colors != colors || old.aligned != aligned;
}
