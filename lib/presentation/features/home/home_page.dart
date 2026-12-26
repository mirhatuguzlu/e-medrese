import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/presentation/features/medrese/create_medrese_page.dart';
import 'package:e_medrese/presentation/features/medrese/join_medrese_page.dart';
import 'package:e_medrese/presentation/features/medrese/medrese_page.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/presentation/widgets/notification_bell.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/presentation/widgets/result_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Medreselerim sekmesi: medrese listesi. Tek medrese varsa doğrudan o
/// medresenin sayfası açılır.
class HomePage extends ConsumerWidget {
  /// Medreselerim.
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Liste boşken de görünsün diye üst çubukta.
    final actions = [
      IconButton(
        tooltip: 'Koda katıl',
        icon: const Icon(Icons.vpn_key_outlined),
        onPressed: () => context.push(const JoinMedresePage()),
      ),
      IconButton(
        tooltip: 'Medrese kur',
        icon: const Icon(Icons.add),
        onPressed: () => context.push(const CreateMedresePage()),
      ),
      const NotificationBell(),
    ];
    final value = ref.watch(myMedresesProvider);
    if (value case AsyncData(value: Ok(value: [final m]))) {
      return MedresePage(medrese: m, actions: actions);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Medreselerim'), actions: actions),
      body: switch (value) {
        AsyncData(value: Ok(value: [])) => const _FirstStep(),
        AsyncData(value: Ok(value: final medreses)) => RefreshIndicator(
          onRefresh: () => ref.refresh(myMedresesProvider.future),
          child: ListView(
            // Alttaki menünün arkasında kalmasın.
            padding: const EdgeInsets.only(top: 8, bottom: 110),
            children: [
              Panel(
                children: [
                  for (final m in medreses)
                    NavRow(
                      icon: Icons.mosque,
                      color: Cini.zumrut,
                      title: m.name,
                      subtitle: 'Rolün: ${m.myRole.label}',
                      page: MedresePage(medrese: m),
                    ),
                ],
              ),
            ],
          ),
        ),
        _ => ResultListView<Medrese>(
          value: value,
          onRefresh: () => ref.refresh(myMedresesProvider.future),
          emptyIcon: Icons.mosque_outlined,
          emptyText: '',
          itemBuilder: (_, _) => const SizedBox.shrink(),
        ),
      },
    );
  }
}

/// Medresesi olmayana ilk adım: koda katılmak ya da medrese kurmak.
class _FirstStep extends StatelessWidget {
  const _FirstStep();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: Kandil(lit: false, size: 72)),
            const SizedBox(height: 28),
            Text(
              'Henüz bir medresen yok',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            Text(
              'Hocandan aldığın kodla katıl ya da kendi medreseni kur.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: () => context.push(const JoinMedresePage()),
              child: const Text('Koda katıl'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.push(const CreateMedresePage()),
              child: const Text('Medrese kur'),
            ),
          ],
        ),
      ),
    );
  }
}
