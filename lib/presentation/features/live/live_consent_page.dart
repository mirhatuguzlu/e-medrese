import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/live_repository.dart';
import 'package:e_medrese/presentation/features/legal/legal_text_page.dart';
import 'package:e_medrese/presentation/widgets/confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Canlı oyun açık rızasını verme ya da geri alma sayfası. Rıza verilince
/// `true` ile kapanır.
class LiveConsentPage extends ConsumerStatefulWidget {
  /// Rıza sayfası.
  const LiveConsentPage({super.key});

  @override
  ConsumerState<LiveConsentPage> createState() => _LiveConsentPageState();
}

class _LiveConsentPageState extends ConsumerState<LiveConsentPage> {
  bool _loading = false;
  bool _agreed = false;

  Future<void> _change({required bool give}) async {
    if (!give &&
        !await confirm(
          context,
          title: 'Rızayı geri al',
          message:
              'Canlı yarışma ve Son kandil kayıtların hemen silinir; süren bir '
              'oyundaysan çıkarsın. Bu geri alınamaz.',
          action: 'Geri al',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => _loading = true);
    final repo = ref.read(liveRepositoryProvider);
    final result = give ? await repo.giveConsent() : await repo.revokeConsent();
    if (!mounted) return;
    setState(() => _loading = false);
    switch (result) {
      case Ok():
        ref.invalidate(liveConsentProvider);
        Navigator.of(context).pop(give);
        context.showMessage(
          give
              ? 'Canlı oyunlar açıldı.'
              : 'Rıza geri alındı, oyun kayıtların silindi.',
        );
      case Err(:final error):
        context.showMessage(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(liveConsentProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Canlı oyun rızası')),
      body: Column(
        children: [
          const Expanded(
            child: LegalText(asset: 'assets/legal/canli_oyun_riza.txt'),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: switch (value) {
                AsyncData(value: Ok(value: final version)) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: version > 0
                      ? [
                          const Text('Rıza verdin; canlı oyunlar açık.'),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: _loading
                                ? null
                                : () => _change(give: false),
                            child: const Text(
                              'Rızamı geri al ve kayıtlarımı sil',
                            ),
                          ),
                        ]
                      : [
                          CheckboxListTile(
                            value: _agreed,
                            onChanged: (v) =>
                                setState(() => _agreed = v ?? false),
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Okudum; canlı oyunlardaki cevaplarımın bu '
                              'metinde yazdığı şekilde işlenmesine açık rıza '
                              'veriyorum.',
                            ),
                          ),
                          FilledButton(
                            onPressed: _agreed && !_loading
                                ? () => _change(give: true)
                                : null,
                            child: const Text('Rıza ver'),
                          ),
                        ],
                ),
                AsyncData(value: Err(:final error)) => OutlinedButton(
                  onPressed: () => ref.invalidate(liveConsentProvider),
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

/// [action]'ı yapar; rıza istenirse rıza sayfasını açar, verilince yineler.
Future<Result<T, AppFailure>> withLiveConsent<T>(
  BuildContext context,
  Future<Result<T, AppFailure>> Function() action,
) async {
  final result = await action();
  if (result case Err(error: ValidationFailure(field: 'consent'))) {
    if (!context.mounted) return result;
    final given = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const LiveConsentPage()));
    if (given ?? false) return action();
  }
  return result;
}
