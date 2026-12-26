import 'dart:async';

import 'package:e_medrese/core/constants/esma.dart';
import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/presentation/features/worship/esma_name_page.dart';
import 'package:e_medrese/presentation/features/worship/worship_text.dart';
import 'package:flutter/material.dart';

/// Esmaül Hüsna: 99 isim, aranabilir liste.
class EsmaPage extends StatefulWidget {
  /// Sayfa.
  const EsmaPage({super.key});

  @override
  State<EsmaPage> createState() => _EsmaPageState();
}

class _EsmaPageState extends State<EsmaPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final q = foldTr(_query);
    final found = [
      for (final (i, e) in esma.indexed)
        if (foldTr(e.name).contains(q) || foldTr(e.meaning).contains(q))
          (i + 1, e),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Esmaül Hüsna')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'İsim ya da anlam ara',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: found.isEmpty
                ? const Center(child: Text('Aradığın isim bulunamadı.'))
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 32),
                    itemCount: found.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, indent: 60),
                    itemBuilder: (context, i) {
                      final (number, e) = found[i];
                      return ListTile(
                        leading: SizedBox(
                          width: 30,
                          child: Text(
                            '$number',
                            textAlign: TextAlign.end,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        title: Text(e.name),
                        subtitle: Text(e.meaning),
                        trailing: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 110),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              e.arabic,
                              locale: const Locale('ar'),
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontSize: 24,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ),
                        onTap: () => unawaited(
                          context.push(EsmaNamePage(number: number, name: e)),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
