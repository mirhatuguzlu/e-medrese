import 'dart:async';

import 'package:e_medrese/presentation/features/worship/kaza_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bir vaktin kaza sayısını elle yazma.
class KazaCountPage extends ConsumerStatefulWidget {
  /// Sayfa.
  const KazaCountPage({required this.vakit, super.key});

  /// Vakit.
  final KazaVakit vakit;

  @override
  ConsumerState<KazaCountPage> createState() => _KazaCountPageState();
}

class _KazaCountPageState extends ConsumerState<KazaCountPage> {
  late final _count = TextEditingController(
    text: '${ref.read(kazaProvider).left[widget.vakit]}',
  );

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  void _save() {
    unawaited(
      ref
          .read(kazaProvider.notifier)
          .setCount(widget.vakit, int.tryParse(_count.text) ?? 0),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('${widget.vakit.label} kazası')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        const Text('Kılman gereken kaç kaza var?'),
        const SizedBox(height: 12),
        TextField(
          controller: _count,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          decoration: const InputDecoration(labelText: 'Kalan kaza sayısı'),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 20),
        FilledButton(onPressed: _save, child: const Text('Kaydet')),
      ],
    ),
  );
}
