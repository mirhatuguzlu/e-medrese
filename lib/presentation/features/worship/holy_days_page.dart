import 'package:e_medrese/core/constants/holy_days.dart';
import 'package:e_medrese/data/repositories/prayer_repository.dart';
import 'package:e_medrese/domain/entities/prayer.dart';
import 'package:e_medrese/presentation/features/worship/worship_text.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/presentation/widgets/sky_scene.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Dini günler: sıradaki gün en üstte, kalanlar yıl yıl.
class HolyDaysPage extends ConsumerWidget {
  /// Sayfa.
  const HolyDaysPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final days = upcomingHolyDays(now);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Dini günler')),
      body: days.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Yeni yılın dini günleri uygulamanın sonraki sürümünde '
                  'eklenecek.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                _Next(day: days.first, left: daysUntil(days.first, now)),
                const SizedBox(height: 16),
                for (final year in {for (final d in days) d.date.year})
                  Panel(
                    title: '$year',
                    children: [
                      for (final d in days.where((d) => d.date.year == year))
                        ListTile(title: Text(d.name), subtitle: Text(_when(d))),
                    ],
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Tarihler Diyanet İşleri Başkanlığı’nın dini günler '
                    'listesindendir. Kandiller yazan günün akşamı başlar.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

String _when(HolyDay d) => d.night
    ? '${dayName(d.date)} akşamı'
    : d.days == 1
    ? dayName(d.date)
    : '${dayName(d.date)} başlar, ${d.days} gün sürer';

/// Sıradaki gün; yaklaştıkça mahyanın ışıkları birer birer yanar.
class _Next extends StatelessWidget {
  const _Next({required this.day, required this.left});

  final HolyDay day;
  final int left;

  @override
  Widget build(BuildContext context) => SkyScene(
    vakit: day.night ? Vakit.yatsi : Vakit.aksam,
    lights: [for (var i = 7; i >= 1; i--) left < i],
    sceneHeight: 110,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            left > 0
                ? '$left gün kaldı'
                : day.night
                ? 'Bu akşam'
                : 'Bugün',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            day.name,
            style: const TextStyle(
              fontSize: 30,
              height: 1.15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(_when(day), style: const TextStyle(fontSize: 16)),
        ],
      ),
    ),
  );
}
