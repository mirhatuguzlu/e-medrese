import 'dart:async';

import 'package:e_medrese/core/constants/cities.dart';
import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/prayer_repository.dart';
import 'package:e_medrese/domain/entities/prayer.dart';
import 'package:e_medrese/presentation/features/worship/worship_text.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/services/prayer_alert_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Vakit ve kıble için şehir seçimi.
class CityPage extends ConsumerStatefulWidget {
  /// Sayfa.
  const CityPage({super.key});

  @override
  ConsumerState<CityPage> createState() => _CityPageState();
}

class _CityPageState extends ConsumerState<CityPage> {
  String _query = '';

  void _select(City city) {
    unawaited(ref.read(cityProvider.notifier).select(city));
    unawaited(ref.read(prayerAlertServiceProvider).sync());
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(cityProvider);
    final found = cities
        .where((c) => foldTr(c.name).contains(foldTr(_query)))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Şehrini seç')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Şehir ara',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: found.isEmpty
                ? const Center(child: Text('Bu adla bir il bulunamadı.'))
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 32),
                    itemCount: found.length,
                    itemBuilder: (context, i) => ListTile(
                      title: Text(found[i].name),
                      selected: found[i] == selected,
                      trailing: found[i] == selected
                          ? const Icon(Icons.check)
                          : null,
                      onTap: () => _select(found[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Şehir seçilmemişken gösterilen davet.
class NoCityView extends StatelessWidget {
  /// [message] şehrin ne için gerektiğini söyler.
  const NoCityView({required this.message, super.key});

  /// Açıklama.
  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const ArchIcon(
            icon: Icons.location_city,
            color: Cini.firuze,
            size: 88,
          ),
          const SizedBox(height: 24),
          Text(
            'Hangi şehirdesin?',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => context.push(const CityPage()),
            child: const Text('Şehrini seç'),
          ),
        ],
      ),
    ),
  );
}
