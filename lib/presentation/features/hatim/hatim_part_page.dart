import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/hatim_repository.dart';
import 'package:e_medrese/domain/entities/hatim.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/presentation/features/homework/consent_notice.dart';
import 'package:e_medrese/presentation/widgets/celebration.dart';
import 'package:e_medrese/presentation/widgets/confirm_dialog.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bir cüzü alma, okudum deme ve bırakma sayfası.
class HatimPartPage extends ConsumerStatefulWidget {
  /// [hatim]'in [part]. cüzü.
  const HatimPartPage({
    required this.medrese,
    required this.hatim,
    required this.part,
    super.key,
  });

  /// Medrese.
  final Medrese medrese;

  /// Hatim.
  final Hatim hatim;

  /// Cüz numarası.
  final int part;

  @override
  ConsumerState<HatimPartPage> createState() => _HatimPartPageState();
}

class _HatimPartPageState extends ConsumerState<HatimPartPage> {
  bool _loading = false;

  /// [action]'ı yapıp cüzleri yeniler; başkası aldıysa da yeni hali görünsün.
  Future<bool> _run(
    Future<Result<void, AppFailure>> Function(HatimRepository repo) action,
  ) async {
    setState(() => _loading = true);
    final result = await action(ref.read(hatimRepositoryProvider));
    if (!mounted) return false;
    ref.invalidate(hatimPartsProvider(widget.hatim.id));
    await ref.read(hatimPartsProvider(widget.hatim.id).future);
    if (!mounted) return false;
    setState(() => _loading = false);
    if (result case Err(:final error)) context.showMessage(error.message);
    return result.isOk;
  }

  Future<void> _take() async {
    if (await _run((r) => r.take(widget.hatim.id, widget.part)) && mounted) {
      context.showMessage('Cüz senin. Okuyunca buradan işaretle.');
    }
  }

  Future<void> _release() async {
    if (await _run((r) => r.release(widget.hatim.id, widget.part)) && mounted) {
      context.showMessage('Cüz yeniden boşta.');
    }
  }

  Future<void> _free(String reader) async {
    if (!await confirm(
      context,
      title: 'Cüzü boşa çıkar',
      message:
          '${widget.part}. cüz $reader adlı kişiden alınsın mı? '
          'Başkası seçebilecek.',
      action: 'Boşa çıkar',
    )) {
      return;
    }
    if (mounted) await _release();
  }

  Future<void> _complete() async {
    if (!await _run((r) => r.complete(widget.hatim.id, widget.part))) return;
    if (!mounted) return;
    final parts = await ref.read(hatimPartsProvider(widget.hatim.id).future);
    if (!mounted) return;
    final finished = parts.valueOrNull?.every((p) => p.done) ?? false;
    await celebrate(
      context,
      title: finished ? 'Hatim tamamlandı' : 'Allah kabul etsin',
      message: finished
          ? 'Son kandili sen yaktın. Medresenin hatmi mübarek olsun.'
          : '${widget.part}. cüzün kandili yandı.',
    );
    // Biten hatim listede geçmişe iner; kutlama bitmeden altı değişmesin.
    ref.invalidate(hatimsProvider(widget.medrese.id));
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final staff = widget.medrese.myRole.isStaff;
    final value = ref.watch(hatimPartsProvider(widget.hatim.id));
    final part = value.valueOrNull?.valueOrNull
        ?.where((p) => p.part == widget.part)
        .firstOrNull;
    if (part == null) {
      return Scaffold(
        appBar: AppBar(title: Text('${widget.part}. cüz')),
        body: Center(
          child: value.isLoading
              ? const CircularProgressIndicator()
              : OutlinedButton(
                  onPressed: () =>
                      ref.invalidate(hatimPartsProvider(widget.hatim.id)),
                  child: const Text('Tekrar dene'),
                ),
        ),
      );
    }

    final reader = part.reader == null ? null : displayName(part.reader!);
    final sentence = switch (part) {
      HatimPart(done: true, mine: true) => 'Bu cüzü okudun. Allah kabul etsin.',
      HatimPart(done: true) when reader != null => '$reader okudu.',
      HatimPart(done: true) => 'Bu cüz okundu.',
      HatimPart(mine: true) => 'Bu cüz sende. Okuyunca kandilini yak.',
      HatimPart(taken: true) when reader != null => '$reader okuyor.',
      HatimPart(taken: true) => 'Bu cüzü bir arkadaşın okuyor.',
      _ => 'Bu cüz bir okuyucu bekliyor.',
    };
    final acts = !part.done && (part.mine || !part.taken);
    return Scaffold(
      appBar: AppBar(title: Text(widget.hatim.title)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Kandil(lit: part.done, size: 112),
              const SizedBox(height: 28),
              Text('${widget.part}. cüz', style: theme.textTheme.headlineLarge),
              const SizedBox(height: 8),
              Text(
                sentence,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (acts && needsTaskConsent(ref))
                const ConsentNotice(
                  text:
                      'Cüz almak ve okudum demek için görev takibi rızan '
                      'gerekiyor. Metinde hatim de anlatılıyor.',
                )
              else if (acts)
                FilledButton(
                  onPressed: _loading
                      ? null
                      : part.mine
                      ? _complete
                      : _take,
                  child: Text(part.mine ? 'Okudum' : 'Bu cüzü al'),
                ),
              if (part.mine && !part.done) ...[
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _loading ? null : _release,
                  child: const Text('Bırak'),
                ),
              ] else if (staff && part.taken && !part.done)
                OutlinedButton(
                  onPressed: _loading ? null : () => _free(reader ?? 'okuyan'),
                  child: const Text('Cüzü boşa çıkar'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
