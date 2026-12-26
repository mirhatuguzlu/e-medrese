import 'dart:async';

import 'package:e_medrese/core/constants/duas.dart';
import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/local_store.dart';
import 'package:e_medrese/presentation/features/worship/dua_page.dart';
import 'package:e_medrese/presentation/features/worship/worship_text.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ezberlenen duaların kimlikleri; yalnız telefonda durur.
final memorisedDuasProvider =
    NotifierProvider<MemorisedDuasNotifier, Set<String>>(
      MemorisedDuasNotifier.new,
    );

/// Ezber işaretlerini tutar.
class MemorisedDuasNotifier extends Notifier<Set<String>> {
  static const _key = 'memorised_duas';

  @override
  Set<String> build() => switch (ref.watch(localStoreProvider).read(_key)) {
    final List<dynamic> ids => ids.whereType<String>().toSet(),
    _ => const {},
  };

  /// İşareti koyar ya da kaldırır.
  Future<void> toggle(String id) {
    state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};
    return ref.read(localStoreProvider).write(_key, state.toList());
  }
}

/// Namaz duaları ve sureler; aranabilir liste.
class DuasPage extends ConsumerStatefulWidget {
  /// Sayfa.
  const DuasPage({super.key});

  @override
  ConsumerState<DuasPage> createState() => _DuasPageState();
}

class _DuasPageState extends ConsumerState<DuasPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final memorised = ref.watch(memorisedDuasProvider);
    final theme = Theme.of(context);
    final q = foldTr(_query);
    final found = duas.where((d) => foldTr(d.title).contains(q)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Dualar ve sureler')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Text(
            memorised.isEmpty
                ? 'Birini seç, okuya okuya ezberle. Ezberlediğinin kandili '
                      'yanar.'
                : '${duas.length} dua ve sureden ${memorised.length} tanesi '
                      'ezberinde.',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(
              hintText: 'Dua ya da sure ara',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 12),
          if (found.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Bu adla bir dua bulunamadı.',
                textAlign: TextAlign.center,
              ),
            )
          else
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (i, d) in found.indexed) ...[
                    if (i > 0) const Divider(height: 1, indent: 64),
                    ListTile(
                      leading: Semantics(
                        label: memorised.contains(d.id) ? 'Ezberinde' : null,
                        child: Kandil(lit: memorised.contains(d.id), size: 24),
                      ),
                      title: Text(d.title),
                      subtitle: Text(d.when),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => unawaited(context.push(DuaPage(dua: d))),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
