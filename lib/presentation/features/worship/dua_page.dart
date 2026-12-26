import 'dart:async';

import 'package:e_medrese/core/constants/duas.dart';
import 'package:e_medrese/presentation/features/worship/duas_page.dart';
import 'package:e_medrese/presentation/widgets/celebration.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bir dua ya da sure: Arapçası, okunuşu, anlamı ve ezber işareti.
class DuaPage extends ConsumerWidget {
  /// Sayfa.
  const DuaPage({required this.dua, super.key});

  /// Dua.
  final Dua dua;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memorised = ref.watch(memorisedDuasProvider).contains(dua.id);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Scaffold(
      appBar: AppBar(title: Text(dua.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Text(dua.when, style: muted),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, line) in dua.arabic.indexed) ...[
                    if (i > 0) const SizedBox(height: 10),
                    Text(
                      line,
                      locale: const Locale('ar'),
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontSize: 28,
                        height: 1.9,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Okunuşu', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            dua.reading,
            style: theme.textTheme.bodyLarge?.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 24),
          Text('Anlamı', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            dua.meaning,
            style: theme.textTheme.bodyLarge?.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 16),
          Text(
            'Anlam kısaca anlatılmıştır, meal değildir. Doğru okuyuş için '
            'hocandan dinle.',
            style: muted,
          ),
          const SizedBox(height: 4),
          Text(dua.source, style: muted),
          const SizedBox(height: 24),
          if (memorised)
            OutlinedButton(
              onPressed: () =>
                  ref.read(memorisedDuasProvider.notifier).toggle(dua.id),
              child: const Text('Ezber işaretini kaldır'),
            )
          else
            FilledButton(
              onPressed: () {
                unawaited(
                  ref.read(memorisedDuasProvider.notifier).toggle(dua.id),
                );
                unawaited(
                  celebrate(
                    context,
                    title: '${dua.title} ezberinde',
                    message: 'Namazda okudukça daha da yerleşir.',
                  ),
                );
              },
              child: const Text('Ezberledim'),
            ),
        ],
      ),
    );
  }
}
