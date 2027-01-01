import 'dart:async';
import 'dart:math';

import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/local_store.dart';
import 'package:e_medrese/domain/entities/game_logic.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Oyunun aşaması.
enum GamePhase {
  /// Başlangıç ekranı.
  intro,

  /// Oynanıyor.
  play,

  /// Sonuç ekranı.
  end,
}

/// Telefondaki rekor; yoksa `null`.
int? watchRecord(WidgetRef ref, String key) =>
    ref.watch(localStoreProvider).read(key) as int?;

/// [value] rekorsa yazar ve `true` döner. Oyun yarıda bırakılsa da rekor
/// kalsın diye oyun sürerken çağrılır.
bool saveRecord(WidgetRef ref, String key, int value, {bool lower = false}) {
  final store = ref.read(localStoreProvider);
  final better = isRecord(store.read(key) as int?, value, lower: lower);
  if (better) unawaited(store.write(key, value));
  return better;
}

/// Doğruda hafif, yanlışta belirgin titreşim.
void gameHaptic({required bool right}) => unawaited(
  right ? HapticFeedback.lightImpact() : HapticFeedback.mediumImpact(),
);

/// Başlangıç ekranı: oyunun ne olduğu, rekor ve başlatma düğmeleri.
class GameIntro extends StatelessWidget {
  /// Başlangıç.
  const GameIntro({
    required this.icon,
    required this.color,
    required this.title,
    required this.text,
    required this.record,
    required this.buttons,
    this.options,
    super.key,
  });

  /// Simge.
  final IconData icon;

  /// Oyunun rengi.
  final Color color;

  /// Kısa davet.
  final String title;

  /// Nasıl oynanır.
  final String text;

  /// Rekor cümlesi; henüz yoksa `null`.
  final String? record;

  /// Alttaki düğmeler.
  final List<Widget> buttons;

  /// Oyundan önceki seçim.
  final Widget? options;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _Framed(
      buttons: buttons,
      children: [
        ArchIcon(icon: icon, color: color, size: 96),
        const SizedBox(height: 24),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        Text(
          text,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (options != null) ...[const SizedBox(height: 24), options!],
        const SizedBox(height: 24),
        _Record(record ?? 'İlk rekorunu bugün kırabilirsin.'),
      ],
    );
  }
}

/// Sonuç ekranı.
class GameEnd extends StatelessWidget {
  /// Sonuç.
  const GameEnd({
    required this.title,
    required this.text,
    required this.record,
    required this.buttons,
    this.lights,
    super.key,
  });

  /// Sonucun kısa adı.
  final String title;

  /// Sonuç cümlesi.
  final String text;

  /// Rekor cümlesi.
  final String? record;

  /// Alttaki düğmeler.
  final List<Widget> buttons;

  /// Tek kandil yerine çizilen kandil dizisi.
  final List<bool>? lights;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _Framed(
      buttons: buttons,
      children: [
        if (lights == null)
          const Kandil(lit: true, size: 88)
        else
          KandilRow(lights: lights!, size: 26),
        const SizedBox(height: 32),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        Text(
          text,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
        if (record != null) ...[const SizedBox(height: 24), _Record(record!)],
      ],
    );
  }
}

class _Record extends StatelessWidget {
  const _Record(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.emoji_events, color: scheme.tertiary),
        const SizedBox(width: 8),
        Flexible(
          child: Text(text, style: Theme.of(context).textTheme.titleMedium),
        ),
      ],
    );
  }
}

/// Ortada içerik, altta sabit düğmeler; içerik sığmazsa kayar.
class _Framed extends StatelessWidget {
  const _Framed({required this.children, required this.buttons});

  final List<Widget> children;
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(children: children),
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final b in buttons)
          Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 12), child: b),
      ],
    ),
  );
}

/// Yan yana kandiller; doğru cevaplar yanar.
class KandilRow extends StatelessWidget {
  /// Dizi.
  const KandilRow({required this.lights, this.size = 20, super.key});

  /// Hangileri yanık.
  final List<bool> lights;

  /// Bir kandilin genişliği.
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${lights.length} kandilden ${lights.where((l) => l).length} yanık',
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [for (final l in lights) Kandil(lit: l, size: size)],
    ),
  );
}

/// Şıkkın cevaptan sonraki hâli.
enum ChoiceMark {
  /// Cevap bekliyor ya da bu şıkla ilgisi yok.
  none,

  /// Doğru şık.
  right,

  /// Seçilen yanlış şık.
  wrong,
}

/// Dokunulan büyük şık. Doğru ve yanlış, renk yanında simgeyle de ayrılır.
class ChoiceTile extends StatelessWidget {
  /// Şık.
  const ChoiceTile({
    required this.child,
    required this.onTap,
    this.mark = ChoiceMark.none,
    super.key,
  });

  /// İçerik.
  final Widget child;

  /// Dokununca; cevap verildiyse `null`.
  final VoidCallback? onTap;

  /// Cevaptan sonraki hâli.
  final ChoiceMark mark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final (fill, line, ink) = switch (mark) {
      ChoiceMark.none => (c.surfaceContainerLow, c.outlineVariant, c.onSurface),
      ChoiceMark.right => (c.primaryContainer, c.primary, c.onPrimaryContainer),
      ChoiceMark.wrong => (c.errorContainer, c.error, c.onErrorContainer),
    };
    final tile = Material(
      color: fill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.field),
        side: BorderSide(color: line, width: mark == ChoiceMark.none ? 1 : 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: DefaultTextStyle.merge(
                    style: theme.textTheme.titleMedium?.copyWith(color: ink),
                    child: child,
                  ),
                ),
                if (mark == ChoiceMark.right)
                  Icon(Icons.check_circle, color: ink, semanticLabel: 'Doğru'),
                if (mark == ChoiceMark.wrong)
                  Icon(Icons.cancel, color: ink, semanticLabel: 'Yanlış'),
              ],
            ),
          ),
        ),
      ),
    );
    // Doğru şık büyüyüp döner, yanlış şık iki yana sallanır.
    return TweenAnimationBuilder<double>(
      tween: Tween(end: mark == ChoiceMark.none ? 0 : 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 420),
      builder: (_, t, child) => Transform.translate(
        offset: Offset(
          mark == ChoiceMark.wrong ? sin(t * pi * 6) * 9 * (1 - t) : 0,
          0,
        ),
        child: Transform.scale(
          scale: mark == ChoiceMark.right ? 1 + 0.04 * sin(t * pi) : 1,
          child: child,
        ),
      ),
      child: tile,
    );
  }
}

/// Sorunun şıkları. Cevaptan sonra doğrusu ve seçilen yanlış işaretlenir.
class QuizOptions extends StatelessWidget {
  /// Şıklar.
  const QuizOptions({
    required this.round,
    required this.answered,
    required this.picked,
    required this.onPick,
    this.removed = const {},
    super.key,
  });

  /// Soru.
  final QuizRound round;

  /// Cevap verildi mi.
  final bool answered;

  /// Seçilen şık; süre dolduysa `null`.
  final String? picked;

  /// Şık seçilince.
  final ValueChanged<String> onPick;

  /// Elenen şıklar.
  final Set<String> removed;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final o in round.options)
        if (!removed.contains(o))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ChoiceTile(
              onTap: answered ? null : () => onPick(o),
              mark: !answered
                  ? ChoiceMark.none
                  : o == round.question.answer
                  ? ChoiceMark.right
                  : o == picked
                  ? ChoiceMark.wrong
                  : ChoiceMark.none,
              child: Text(o),
            ),
          ),
    ],
  );
}

/// Cevaptan sonra altta duran açıklama ve devam düğmesi.
class GameFeedback extends StatelessWidget {
  /// Açıklama.
  const GameFeedback({
    required this.right,
    required this.title,
    required this.text,
    required this.button,
    required this.onNext,
    super.key,
  });

  /// Cevap doğru muydu.
  final bool right;

  /// Kısa sonuç.
  final String title;

  /// Açıklama.
  final String text;

  /// Düğme yazısı.
  final String button;

  /// Devam.
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Material(
      color: c.surfaceContainerLow,
      shape: Border(top: BorderSide(color: c.outlineVariant)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          right ? Icons.check_circle : Icons.lightbulb,
                          color: right ? c.primary : c.tertiary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(title, style: theme.textTheme.titleLarge),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(text, style: theme.textTheme.bodyLarge),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(onPressed: onNext, child: Text(button)),
            ],
          ),
        ),
      ),
    );
  }
}
