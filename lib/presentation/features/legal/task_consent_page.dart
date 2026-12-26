import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/consent_repository.dart';
import 'package:e_medrese/data/repositories/homework_repository.dart';
import 'package:e_medrese/data/repositories/insight_repository.dart';
import 'package:e_medrese/data/repositories/journey_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/presentation/features/legal/legal_text_page.dart';
import 'package:e_medrese/presentation/widgets/confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Görev takibi açık rızasını verme ya da geri alma sayfası.
class TaskConsentPage extends ConsumerStatefulWidget {
  /// Rıza sayfası.
  const TaskConsentPage({super.key});

  @override
  ConsumerState<TaskConsentPage> createState() => _TaskConsentPageState();
}

class _TaskConsentPageState extends ConsumerState<TaskConsentPage> {
  bool _loading = false;
  bool _agreed = false;

  Future<void> _change({required bool give}) async {
    if (!give &&
        !await confirm(
          context,
          title: 'Rızayı geri al',
          message:
              'Bütün görev girdilerin, haftalık puanların, ödev kayıtların ve '
              'varsa alışkanlık analizin silinecek. Bu geri alınamaz.',
          action: 'Geri al',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => _loading = true);
    final repo = ref.read(consentRepositoryProvider);
    final result = give
        ? await repo.giveTaskConsent()
        : await repo.revokeTaskConsent();
    if (!mounted) return;
    setState(() => _loading = false);
    switch (result) {
      case Ok():
        ref
          ..invalidate(taskConsentVersionProvider)
          ..invalidate(periodEntriesProvider)
          ..invalidate(insightConsentProvider)
          ..invalidate(myEntriesProvider)
          ..invalidate(homeworksProvider);
        Navigator.of(context).pop();
        context.showMessage(
          give ? 'Görev takibi açıldı.' : 'Rıza geri alındı, veriler silindi.',
        );
      case Err(:final error):
        context.showMessage(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(taskConsentVersionProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Görev takibi rızası')),
      body: Column(
        children: [
          const Expanded(child: LegalText(asset: taskConsentAsset)),
          const Divider(height: 1),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: switch (value) {
                AsyncData(value: Ok(value: final state)) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state == 2)
                      const Text(
                        style: TextStyle(fontWeight: FontWeight.w700),
                        'Rıza verdin; görev takibi açık.',
                      )
                    else ...[
                      if (state == 1)
                        const Text(
                          'Metin değişti: ödevler ve medrese hatmi eklendi. '
                          'Onlar için yeni metne rıza verebilir '
                          'ya da rızanı geri alabilirsin.',
                        ),
                      CheckboxListTile(
                        value: _agreed,
                        onChanged: (v) => setState(() => _agreed = v ?? false),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Okudum; görev takibi verilerimin bu metinde yazdığı '
                          'şekilde işlenmesine açık rıza veriyorum.',
                        ),
                      ),
                      FilledButton(
                        onPressed: _agreed && !_loading
                            ? () => _change(give: true)
                            : null,
                        child: const Text('Rıza ver'),
                      ),
                    ],
                    if (state > 0) ...[
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _loading ? null : () => _change(give: false),
                        child: const Text('Rızamı geri al ve verilerimi sil'),
                      ),
                    ],
                  ],
                ),
                AsyncData(value: Err(:final error)) => OutlinedButton(
                  onPressed: () => ref.invalidate(taskConsentVersionProvider),
                  child: Text('${error.message} Tekrar dene'),
                ),
                _ => const SizedBox.shrink(),
              },
            ),
          ),
        ],
      ),
    );
  }
}
