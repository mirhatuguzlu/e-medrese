import 'dart:async';

import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/presentation/features/worship/kaza_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Kılınmayan süreden kaza sayısı hesaplama.
class KazaHelpPage extends ConsumerStatefulWidget {
  /// Sayfa.
  const KazaHelpPage({super.key});

  @override
  ConsumerState<KazaHelpPage> createState() => _KazaHelpPageState();
}

class _KazaHelpPageState extends ConsumerState<KazaHelpPage> {
  final _years = TextEditingController();
  final _months = TextEditingController();

  @override
  void dispose() {
    _years.dispose();
    _months.dispose();
    super.dispose();
  }

  int get _days => kazaDays(
    years: int.tryParse(_years.text) ?? 0,
    months: int.tryParse(_months.text) ?? 0,
  );

  void _add() {
    unawaited(ref.read(kazaProvider.notifier).addDays(_days));
    context.showMessage('Her vakte $_days kaza eklendi.');
    Navigator.pop(context);
  }

  Widget _field(TextEditingController controller, String label) => TextField(
    controller: controller,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(2),
    ],
    decoration: InputDecoration(labelText: label),
    onChanged: (_) => setState(() {}),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Yıl ve aydan hesapla')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'Ergenlikten bu yana namaz kılmadığın süre yaklaşık ne kadar?',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _field(_years, 'Yıl')),
              const SizedBox(width: 12),
              Expanded(child: _field(_months, 'Ay')),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            _days == 0 ? 'Süreyi yaz' : 'Her vakit için $_days kaza',
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          const Text(
            'Yıl 365, ay 30 gün sayılır. Sayı beş vakte ve vitre, şu an yazılı '
            'olanın üstüne eklenir. Emin olamadığın günleri hocana sor.',
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _days == 0 ? null : _add,
            child: const Text('Kazalarıma ekle'),
          ),
        ],
      ),
    );
  }
}
