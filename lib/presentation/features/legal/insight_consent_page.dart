import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/insight_repository.dart';
import 'package:e_medrese/presentation/features/legal/legal_text_page.dart';
import 'package:e_medrese/presentation/widgets/confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Alışkanlık analizi açık rızasını verme ya da geri alma sayfası.
class InsightConsentPage extends ConsumerStatefulWidget {
  /// Rıza sayfası.
  const InsightConsentPage({super.key});

  @override
  ConsumerState<InsightConsentPage> createState() => _InsightConsentPageState();
}

class _InsightConsentPageState extends ConsumerState<InsightConsentPage> {
  bool _loading = false;
  bool _agreed = false;

  Future<void> _change({required bool give}) async {
    if (!give &&
        !await confirm(
          context,
          title: 'Rızayı geri al',
          message:
              'Giriş kayıtların hemen silinir ve hocan hakkındaki cümleleri '
              'artık okuyamaz. Bu geri alınamaz.',
          action: 'Geri al',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => _loading = true);
    final repo = ref.read(insightRepositoryProvider);
    final result = give ? await repo.giveConsent() : await repo.revokeConsent();
    if (!mounted) return;
    setState(() => _loading = false);
    switch (result) {
      case Ok():
        ref.invalidate(insightConsentProvider);
        Navigator.of(context).pop();
        context.showMessage(
          give
              ? 'Alışkanlık analizi açıldı.'
              : 'Rıza geri alındı, giriş kayıtların silindi.',
        );
      case Err(:final error):
        context.showMessage(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(insightConsentProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Alışkanlık analizi rızası')),
      body: Column(
        children: [
          const Expanded(
            child: LegalText(asset: 'assets/legal/analiz_riza.txt'),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: switch (value) {
                AsyncData(value: Ok(value: final state)) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state == 2)
                      const Text('Rıza verdin; alışkanlık analizi açık.')
                    else ...[
                      if (state == 1)
                        const Text(
                          'Rızan sonradan girdiğin medreseyi kapsamıyor. '
                          'Orada da açmak için yeniden rıza verebilirsin.',
                        ),
                      CheckboxListTile(
                        value: _agreed,
                        onChanged: (v) => setState(() => _agreed = v ?? false),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Okudum; alışkanlıklarımın bu metinde yazdığı şekilde '
                          'analiz edilmesine açık rıza veriyorum.',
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
                        child: const Text('Rızamı geri al ve kayıtlarımı sil'),
                      ),
                    ],
                  ],
                ),
                AsyncData(value: Err(:final error)) => OutlinedButton(
                  onPressed: () => ref.invalidate(insightConsentProvider),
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
