import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/hatim_repository.dart';
import 'package:e_medrese/domain/entities/hatim.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/presentation/features/hatim/hatim_part_page.dart';
import 'package:e_medrese/presentation/features/hatim/new_hatim_page.dart';
import 'package:e_medrese/presentation/widgets/confirm_dialog.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/presentation/widgets/result_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sayıya gelen iyelik eki (1–99): 3'ü, 6'sı, 10'u, 12'si.
String countOf(int n) {
  const ones = ['', 'i', 'si', 'ü', 'ü', 'i', 'sı', 'si', 'i', 'u'];
  const tens = ['', 'u', 'si', 'u', 'ı', 'si', 'ı', 'i', 'i', 'ı'];
  return "$n'${n % 10 == 0 ? tens[n ~/ 10] : ones[n % 10]}";
}

/// Hatmin gidişatı bir cümlede.
String hatimSentence(List<HatimPart> parts) {
  final done = parts.where((p) => p.done).length;
  final free = parts.where((p) => !p.taken).length;
  final reading = parts.length - done - free;
  if (done == parts.length) return '30 cüzün hepsi okundu. Allah kabul etsin.';
  final first = done == 0
      ? 'Hatim yeni başladı'
      : '30 cüzden ${countOf(done)} okundu';
  return free > 0
      ? '$first, $free cüz seni bekliyor.'
      : '$first, kalan $reading cüz okunuyor.';
}

/// Medrese hatmi: 30 cüz, 30 kandil. Okunan cüzün kandili yanar.
class HatimPage extends ConsumerWidget {
  /// Sayfa.
  const HatimPage({required this.medrese, super.key});

  /// Medrese.
  final Medrese medrese;

  Future<void> _delete(BuildContext context, WidgetRef ref, Hatim h) async {
    if (!await confirm(
      context,
      title: 'Hatmi sil',
      message:
          '"${h.title}" ve okunan cüzlerin kaydı silinsin mi? '
          'Bu geri alınamaz.',
      action: 'Sil',
    )) {
      return;
    }
    final result = await ref.read(hatimRepositoryProvider).delete(h.id);
    if (!context.mounted) return;
    switch (result) {
      case Ok():
        ref.invalidate(hatimsProvider(medrese.id));
        context.showMessage('Hatim silindi.');
      case Err(:final error):
        context.showMessage(error.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = medrese.myRole.isStaff;
    final value = ref.watch(hatimsProvider(medrese.id));
    final open = value.valueOrNull?.valueOrNull
        ?.where((h) => h.finishedAt == null)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Medrese hatmi'),
        actions: [
          if (staff && open != null)
            IconButton(
              tooltip: 'Hatmi sil',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, ref, open),
            ),
        ],
      ),
      // Bütün sayfa tek satır: hatim yokken de davet çizilsin.
      body: ResultListView<List<Hatim>>(
        value: value.whenData((r) => r.map((all) => [all])),
        onRefresh: () async {
          if (open != null) ref.invalidate(hatimPartsProvider(open.id));
          ref.invalidate(hatimsProvider(medrese.id));
          await ref.read(hatimsProvider(medrese.id).future);
        },
        emptyIcon: Icons.auto_stories,
        emptyText: '',
        itemBuilder: (context, all) {
          final past = all.where((h) => h.finishedAt != null).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (open == null)
                _Invitation(medrese: medrese, first: past.isEmpty)
              else
                _OpenHatim(medrese: medrese, hatim: open),
              if (past.isNotEmpty) ...[
                const SizedBox(height: 16),
                Panel(
                  title: 'Okuduğumuz hatimler',
                  children: [
                    for (final h in past)
                      ListTile(
                        leading: const SizedBox(
                          width: 40,
                          child: Kandil(lit: true, size: 32),
                        ),
                        title: Text(h.title),
                        subtitle: Text(
                          '${formatDay(h.finishedAt!)} günü tamamlandı',
                        ),
                      ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Açık hatim yokken: hocayı başlatmaya, talebeyi beklemeye çağırır.
class _Invitation extends StatelessWidget {
  const _Invitation({required this.medrese, required this.first});

  final Medrese medrese;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final staff = medrese.myRole.isStaff;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Kandil(lit: false, size: 44),
              SizedBox(width: 12),
              Kandil(lit: false, size: 64),
              SizedBox(width: 12),
              Kandil(lit: false, size: 44),
            ],
          ),
          const SizedBox(height: 28),
          Text(
            first ? 'Birlikte bir hatim okuyalım' : 'Yeni bir hatme niyet',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          Text(
            staff
                ? '30 cüzü medresedekiler paylaşır. Her okunan cüz bir kandil '
                      'yakar; otuzu yanınca hatim tamam olur.'
                : 'Hocan hatim başlatınca cüzünü buradan seçeceksin. Her '
                      'okunan cüz bir kandil yakar.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          if (staff) ...[
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => context.push(NewHatimPage(medrese: medrese)),
                child: const Text('Hatim başlat'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OpenHatim extends ConsumerWidget {
  const _OpenHatim({required this.medrese, required this.hatim});

  final Medrese medrese;
  final Hatim hatim;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final parts = ref.watch(hatimPartsProvider(hatim.id));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(hatim.title, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 8),
          ...switch (parts) {
            AsyncData(value: Ok(:final value)) => [
              Text(hatimSentence(value), style: theme.textTheme.bodyLarge),
              const SizedBox(height: 20),
              _Grid(medrese: medrese, hatim: hatim, parts: value),
            ],
            AsyncData(value: Err(:final error)) => _retry(ref, error.message),
            AsyncError() => _retry(ref, 'Cüzler yüklenemedi.'),
            _ => const [
              Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          },
        ],
      ),
    );
  }

  List<Widget> _retry(WidgetRef ref, String message) => [
    const SizedBox(height: 24),
    Text(message, textAlign: TextAlign.center),
    const SizedBox(height: 16),
    OutlinedButton(
      onPressed: () => ref.invalidate(hatimPartsProvider(hatim.id)),
      child: const Text('Tekrar dene'),
    ),
  ];
}

class _Grid extends StatelessWidget {
  const _Grid({
    required this.medrese,
    required this.hatim,
    required this.parts,
  });

  final Medrese medrese;
  final Hatim hatim;
  final List<HatimPart> parts;

  @override
  Widget build(BuildContext context) => GridView(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    padding: EdgeInsets.zero,
    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
      // 360 px telefonda 5 sütun, 6 sıra.
      maxCrossAxisExtent: 72,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      mainAxisExtent: 52 + MediaQuery.textScalerOf(context).scale(44),
    ),
    children: [
      for (final p in parts)
        _PartCell(
          part: p,
          onTap: () => context.push(
            HatimPartPage(medrese: medrese, hatim: hatim, part: p.part),
          ),
        ),
    ],
  );
}

/// Bir cüz: boşken yalnız çerçeve, alınınca dolu zemin, okununca yanan
/// kandil; kendi cüzün kalın çerçeveli.
class _PartCell extends StatelessWidget {
  const _PartCell({required this.part, required this.onTap});

  final HatimPart part;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final label = switch (part) {
      HatimPart(done: true, mine: true) => 'Okudun',
      HatimPart(done: true) => 'Okundu',
      HatimPart(mine: true) => 'Sende',
      HatimPart(taken: true) => 'Alındı',
      _ => 'Boş',
    };
    final free = !part.taken;
    return Semantics(
      button: true,
      label: '${part.part}. cüz, $label',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: part.mine
            ? c.primaryContainer
            : free
            ? Colors.transparent
            : part.done
            ? c.surfaceContainerLow
            : c.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: part.mine
              ? BorderSide(color: c.primary, width: 2)
              : BorderSide(color: free ? c.outline : c.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('${part.part}', style: theme.textTheme.titleMedium),
              const SizedBox(height: 2),
              Kandil(
                lit: part.done,
                size: 24,
                color: part.mine ? c.primary : null,
              ),
              const SizedBox(height: 2),
              FittedBox(child: Text(label, style: theme.textTheme.labelMedium)),
            ],
          ),
        ),
      ),
    );
  }
}
