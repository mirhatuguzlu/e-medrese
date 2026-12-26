import 'dart:async';
import 'dart:math' as math;

import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/local_store.dart';
import 'package:e_medrese/presentation/widgets/confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Çekilen zikirler; toplamlar sıraya göre değil ada göre saklanır.
const tesbihPhrases = [
  'Sübhanallah',
  'Elhamdülillah',
  'Allahü ekber',
  'La ilahe illallah',
  'Salavat',
  'Estağfirullah',
];

/// Seçilebilen hedefler; 0 serbest.
const tesbihTargets = [33, 99, 100, 0];

/// Tesbihin durumu.
@immutable
final class Tesbih {
  /// Durum.
  const Tesbih({
    this.phrase = 'Sübhanallah',
    this.target = 33,
    this.count = 0,
    this.totals = const {},
  });

  /// Telefondaki kayıttan; kayıt yoksa boş tesbih.
  factory Tesbih.fromJson(Object? json) => switch (json) {
    {
      'phrase': final String phrase,
      'target': final int target,
      'count': final int count,
      'totals': final Map<String, dynamic> totals,
    } =>
      Tesbih(
        phrase: phrase,
        target: target,
        count: count,
        totals: totals.cast<String, int>(),
      ),
    _ => const Tesbih(),
  };

  /// Çekilen zikir.
  final String phrase;

  /// Tur hedefi; 0 serbest.
  final int target;

  /// Bu turda çekilen.
  final int count;

  /// Zikir -> bugüne kadarki toplam.
  final Map<String, int> totals;

  /// Seçili zikrin toplamı.
  int get total => totals[phrase] ?? 0;

  /// Tur tamamlandı mı.
  bool get done => target > 0 && count == target;

  Tesbih _with({required int count, required int total}) => Tesbih(
    phrase: phrase,
    target: target,
    count: count,
    totals: {...totals, phrase: total},
  );

  /// Bir tane çeker; biten turdan sonra yeni tur başlar.
  Tesbih add() => _with(count: done ? 1 : count + 1, total: total + 1);

  /// Son çekileni geri alır; tur boşsa bir şey yapmaz.
  Tesbih undo() =>
      count == 0 ? this : _with(count: count - 1, total: total - 1);

  /// Seçili zikrin turunu ve toplamını sıfırlar.
  Tesbih reset() => _with(count: 0, total: 0);

  /// Zikri ya da hedefi değiştirir; tur baştan başlar, toplamlar kalır.
  Tesbih choose({String? phrase, int? target}) => Tesbih(
    phrase: phrase ?? this.phrase,
    target: target ?? this.target,
    totals: totals,
  );

  /// Telefona yazılan hâli.
  Map<String, Object> toJson() => {
    'phrase': phrase,
    'target': target,
    'count': count,
    'totals': totals,
  };
}

/// Tesbih: ekrana dokundukça sayar.
class TesbihPage extends ConsumerStatefulWidget {
  /// Sayfa.
  const TesbihPage({super.key});

  @override
  ConsumerState<TesbihPage> createState() => _TesbihPageState();
}

class _TesbihPageState extends ConsumerState<TesbihPage> {
  static const _key = 'tesbih';

  late Tesbih _tesbih = Tesbih.fromJson(
    ref.read(localStoreProvider).read(_key),
  );

  void _set(Tesbih next) {
    setState(() => _tesbih = next);
    unawaited(ref.read(localStoreProvider).write(_key, next.toJson()));
  }

  void _add() {
    _set(_tesbih.add());
    unawaited(
      _tesbih.done
          ? HapticFeedback.heavyImpact()
          : HapticFeedback.lightImpact(),
    );
  }

  Future<void> _reset() async {
    final ok = await confirm(
      context,
      title: 'Sayaç sıfırlansın mı?',
      message:
          '${_tesbih.phrase} için bu tur ve ${_tesbih.total} olan toplam '
          'silinir. Geri alınamaz.',
      action: 'Sıfırla',
    );
    if (ok && mounted) _set(_tesbih.reset());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = _tesbih;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tesbih'),
        actions: [
          IconButton(
            tooltip: 'Son çekileni geri al',
            onPressed: t.count == 0 ? null : () => _set(t.undo()),
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            tooltip: 'Sıfırla',
            onPressed: t.total == 0 && t.count == 0 ? null : _reset,
            icon: const Icon(Icons.restart_alt),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _chips([
              for (final p in tesbihPhrases)
                ChoiceChip(
                  label: Text(p),
                  selected: t.phrase == p,
                  onSelected: (_) => _set(t.choose(phrase: p)),
                ),
            ]),
            Expanded(
              child: Semantics(
                button: true,
                label: '${t.phrase}, ${t.count}. Saymak için dokun',
                excludeSemantics: true,
                onTap: _add,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _add,
                  child: _Beads(
                    total: t.total,
                    count: t.count,
                    beads: t.target == 0 ? 33 : t.target,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${t.count}',
                          style: theme.textTheme.displaySmall?.copyWith(
                            fontSize: 84,
                            height: 1,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(t.phrase, style: theme.textTheme.titleLarge),
                        const SizedBox(height: 4),
                        Text(
                          t.done
                              ? 'Tur tamamlandı, Allah kabul etsin'
                              : t.target == 0
                              ? 'Dokundukça sayar'
                              : 'Bu turda ${t.target - t.count} kaldı',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Text(
              t.total == 0
                  ? 'İlk taneyi çekmek için ekrana dokun'
                  : 'Bugüne kadar ${t.total} kez çektin',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            _chips([
              for (final n in tesbihTargets)
                ChoiceChip(
                  label: Text(n == 0 ? 'Serbest' : '$n'),
                  selected: t.target == n,
                  onSelected: (_) => _set(t.choose(target: n)),
                ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _chips(List<Widget> chips) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(spacing: 8, children: chips),
  );
}

/// Tane halkası: her dokunuşta bir tane ilerler, çekilenler yanar.
class _Beads extends StatelessWidget {
  const _Beads({
    required this.total,
    required this.count,
    required this.beads,
    required this.child,
  });

  final int total;
  final int count;
  final int beads;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // Serbestte halka her 33'te bir baştan dolar.
    final lit = count == 0 ? 0 : (count - 1) % beads + 1;
    return TweenAnimationBuilder<double>(
      // Tur değişince geriye sarmasın diye toplamla döner.
      tween: Tween(end: total.toDouble()),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      builder: (context, v, child) => CustomPaint(
        painter: _BeadPainter(
          lag: (total - v).clamp(-1, 1),
          lit: lit,
          beads: beads,
          on: Cini.altin,
          off: colors.surfaceContainerHighest,
          line: colors.outline,
        ),
        child: child,
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(56),
          child: FittedBox(fit: BoxFit.scaleDown, child: child),
        ),
      ),
    );
  }
}

class _BeadPainter extends CustomPainter {
  _BeadPainter({
    required this.lag,
    required this.lit,
    required this.beads,
    required this.on,
    required this.off,
    required this.line,
  });

  /// Halkanın yeni yerine varmasına kalan pay (tane cinsinden).
  final double lag;
  final int lit;
  final int beads;
  final Color on;
  final Color off;
  final Color line;

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.shortestSide / 2 - 26;
    final step = 2 * math.pi / beads;
    final radius = math.min(11, r * step * 0.42).toDouble();
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = line,
    );
    Offset at(double i) {
      // Son çekilen tane en üstte durur, öncekiler sola doğru dizilir.
      final a = -math.pi / 2 + (i - lit + lag) * step;
      return c + Offset(math.cos(a), math.sin(a)) * r;
    }

    for (var i = 1; i <= beads; i++) {
      final p = at(i.toDouble());
      final isLit = i <= lit;
      if (i == lit) {
        canvas.drawCircle(
          p,
          radius * 2,
          Paint()..color = Cini.alev.withValues(alpha: 0.35),
        );
      }
      canvas
        ..drawCircle(p, radius, Paint()..color = isLit ? on : off)
        ..drawCircle(
          p,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = isLit ? on : line,
        );
    }
    // İmame: turun başladığı yer.
    final a = -math.pi / 2 + (0.5 - lit + lag) * step;
    final dir = Offset(math.cos(a), math.sin(a));
    canvas.drawLine(
      c + dir * (r - 4),
      c + dir * (r + 18),
      Paint()
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = Cini.zumrut,
    );
  }

  @override
  bool shouldRepaint(_BeadPainter old) =>
      old.lag != lag ||
      old.lit != lit ||
      old.beads != beads ||
      old.off != off ||
      old.line != line;
}
