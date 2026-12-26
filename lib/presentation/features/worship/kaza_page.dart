import 'dart:async';

import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/local_store.dart';
import 'package:e_medrese/presentation/features/worship/kaza_count_page.dart';
import 'package:e_medrese/presentation/features/worship/kaza_help_page.dart';
import 'package:e_medrese/presentation/widgets/celebration.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Kazası tutulan namazlar.
enum KazaVakit {
  /// Sabah.
  sabah('Sabah'),

  /// Öğle.
  ogle('Öğle'),

  /// İkindi.
  ikindi('İkindi'),

  /// Akşam.
  aksam('Akşam'),

  /// Yatsı.
  yatsi('Yatsı'),

  /// Vitir.
  vitir('Vitir');

  const KazaVakit(this.label);

  /// Ekranda görünen ad.
  final String label;
}

/// Bir yılı 365, ayı 30 gün sayarak gün sayısı.
int kazaDays({required int years, required int months}) =>
    years * 365 + months * 30;

/// Kalan kazalar ve bu uygulamada kılınanlar.
typedef Kaza = ({Map<KazaVakit, int> left, int done});

/// Kaza kayıtları; yalnız telefonda durur.
final kazaProvider = NotifierProvider<KazaNotifier, Kaza>(KazaNotifier.new);

/// Kaza sayılarını değiştirir ve saklar.
class KazaNotifier extends Notifier<Kaza> {
  static const _key = 'kaza';

  @override
  Kaza build() {
    final saved = ref.watch(localStoreProvider).read(_key);
    int read(String name) =>
        saved is Map<String, dynamic> ? saved[name] as int? ?? 0 : 0;
    return (
      left: {for (final v in KazaVakit.values) v: read(v.name)},
      done: read('done'),
    );
  }

  Future<void> _save(Map<KazaVakit, int> left, int done) {
    state = (left: left, done: done);
    return ref.read(localStoreProvider).write(_key, {
      for (final v in KazaVakit.values) v.name: left[v]!,
      'done': done,
    });
  }

  /// Bir kaza kılındı; kalan yoksa bir şey yapmaz.
  Future<void> prayed(KazaVakit vakit) async {
    final n = state.left[vakit]!;
    if (n == 0) return;
    await _save({...state.left, vakit: n - 1}, state.done + 1);
  }

  /// [vakit] sayısını elle yazar.
  Future<void> setCount(KazaVakit vakit, int count) =>
      _save({...state.left, vakit: count}, state.done);

  /// Her vakte [days] ekler.
  Future<void> addDays(int days) => _save({
    for (final MapEntry(:key, :value) in state.left.entries) key: value + days,
  }, state.done);
}

/// Kaza namazları: vakit vakit kalan ve "Kıldım".
class KazaPage extends ConsumerWidget {
  /// Sayfa.
  const KazaPage({super.key});

  Future<void> _prayed(
    BuildContext context,
    WidgetRef ref,
    KazaVakit vakit,
  ) async {
    unawaited(HapticFeedback.mediumImpact());
    unawaited(ref.read(kazaProvider.notifier).prayed(vakit));
    final left = ref.read(kazaProvider).left;
    if (left[vakit]! > 0) return;
    final all = left.values.every((n) => n == 0);
    await celebrate(
      context,
      title: all ? 'Kaza borcun bitti' : '${vakit.label} kazaların bitti',
      message: all
          ? 'Hepsini tamamladın. Allah kabul etsin.'
          : 'Bir vakti tamamladın. Allah kabul etsin.',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:left, :done) = ref.watch(kazaProvider);
    final theme = Theme.of(context);
    final total = left.values.fold(0, (a, b) => a + b);
    return Scaffold(
      appBar: AppBar(title: const Text('Kaza namazları')),
      body: ListView(
        padding: const EdgeInsets.only(top: 4, bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  done > 0
                      ? '$done kaza kıldın'
                      : total > 0
                      ? 'Bir vakitle başla'
                      : 'Kaza borcunu yaz',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  total == 0
                      ? done > 0
                            ? 'Yazılı kazan kalmadı. Allah kabul etsin.'
                            : 'Bir vakte dokunup sayısını yaz ya da yıl ve '
                                  'aydan hesapla. Kıldıkça buradan eksilt.'
                      : 'Her vaktin ardından bir kaza kılmak bile borcu '
                            'düzenli eritir. Az ama devamlı olsun.',
                  style: theme.textTheme.bodyLarge,
                ),
              ],
            ),
          ),
          Panel(
            children: [
              for (final v in KazaVakit.values)
                ListTile(
                  title: Text(v.label),
                  subtitle: Text(
                    left[v] == 0 ? 'Kaza yok' : '${left[v]} kaldı',
                  ),
                  trailing: left[v] == 0
                      ? const Icon(Icons.edit_outlined)
                      : FilledButton.tonal(
                          onPressed: () => _prayed(context, ref, v),
                          child: Text(
                            'Kıldım',
                            semanticsLabel: '${v.label} kazası kıldım',
                          ),
                        ),
                  onTap: () => context.push(KazaCountPage(vakit: v)),
                ),
            ],
          ),
          const Panel(
            children: [
              NavRow(
                icon: Icons.calculate,
                color: Cini.firuze,
                title: 'Yıl ve aydan hesapla',
                subtitle: 'Kılmadığın süreyi yaz, sayıyı biz çıkaralım',
                page: KazaHelpPage(),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Sayıyı düzeltmek için vaktin adına dokun. Bu kayıt yalnız '
              'senin telefonunda durur, hocan görmez.',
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
