import 'dart:async';

import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/prayer_repository.dart';
import 'package:e_medrese/domain/entities/prayer.dart';
import 'package:e_medrese/presentation/features/worship/city_page.dart';
import 'package:e_medrese/presentation/features/worship/prayer_alerts_page.dart';
import 'package:e_medrese/presentation/features/worship/worship_text.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/presentation/widgets/sky_scene.dart';
import 'package:e_medrese/services/prayer_alert_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Namaz vakitleri: bugün, sıradaki vakte kalan süre ve gelecek günler.
class PrayerTimesPage extends ConsumerStatefulWidget {
  /// Sayfa.
  const PrayerTimesPage({super.key});

  @override
  ConsumerState<PrayerTimesPage> createState() => _PrayerTimesPageState();
}

class _PrayerTimesPageState extends ConsumerState<PrayerTimesPage> {
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
    // Kalan süre dakikayla yazılır.
    _timer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final city = ref.watch(cityProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Namaz vakitleri')),
      body: city == null
          ? const NoCityView(
              message:
                  'Vakitler şehre göre değişir. Şehrini bir kez seçmen yeterli; '
                  'konum izni istemeyiz.',
            )
          : _times(context, city, ref.watch(clockProvider)()),
    );
  }

  Widget _times(BuildContext context, City city, DateTime now) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final today = prayerDay(city, now);
    final current = today.current(now);
    final next = nextVakit(city, now);
    final entered = [
      for (final v in Vakit.values) !today.times[v]!.isAfter(now),
    ];
    final alerts = ref.watch(prayerAlertsProvider);
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        SkyScene(
          vakit: current,
          lights: entered,
          semanticsLabel:
              'Bugün ${entered.where((e) => e).length} vakit girdi.',
          sceneHeight: 100,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${vakitDative(next.vakit)} '
                  '${durationWords(next.time.difference(now))} kaldı',
                  style: const TextStyle(
                    fontSize: 28,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${city.name}, ${dayName(now)}',
                  style: const TextStyle(fontSize: 16),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Panel(
          children: [
            for (final v in Vakit.values)
              ColoredBox(
                color: v == current
                    ? colors.primaryContainer
                    : Colors.transparent,
                child: Semantics(
                  selected: v == current,
                  child: ListTile(
                    leading: SizedBox(
                      width: 40,
                      child: Center(child: Kandil(lit: v == current, size: 22)),
                    ),
                    title: Text(v.label),
                    trailing: Text(
                      clockText(today.times[v]!),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        Panel(
          children: [
            NavRow(
              icon: Icons.notifications_active,
              color: Cini.firuze,
              title: 'Vakit hatırlatmaları',
              subtitle: alerts.isEmpty
                  ? 'Vakit girince haber verelim'
                  : [
                      for (final v in alertVakits)
                        if (alerts.contains(v)) v.label,
                    ].join(', '),
              page: const PrayerAlertsPage(),
            ),
            NavRow(
              icon: Icons.location_city,
              color: Cini.firuze,
              title: 'Şehir',
              subtitle: city.name,
              page: const CityPage(),
            ),
          ],
        ),
        Panel(
          title: 'Gelecek günler',
          children: [
            for (var i = 1; i <= 7; i++)
              _DayRow(
                city: city,
                day: DateTime(now.year, now.month, now.day + i),
                tomorrow: i == 1,
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Bu saatler telefonunda hesaplanır, Diyanet takviminden birkaç '
            'dakika farklı olabilir. Bulunduğun yerin ezanına uy.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// Bir günün altı vakti tek satırda.
class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.city,
    required this.day,
    required this.tomorrow,
  });

  final City city;
  final DateTime day;
  final bool tomorrow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final times = prayerDay(city, day).times;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tomorrow ? 'Yarın, ${dayName(day)}' : dayName(day),
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final v in Vakit.values)
                Expanded(
                  child: MergeSemantics(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            v.label,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            clockText(times[v]!),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
