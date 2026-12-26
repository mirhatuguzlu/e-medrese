import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/supabase_guard.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Uygulama genelindeki [ConsentRepository].
final consentRepositoryProvider = Provider<ConsentRepository>(
  (ref) => ConsentRepository(Supabase.instance.client),
);

/// Kullanıcının rıza verdiği metin sürümü; rızası yoksa 0.
final taskConsentVersionProvider = FutureProvider<Result<int, AppFailure>>((
  ref,
) {
  if (ref.watch(sessionProvider).valueOrNull == null) return const Ok(0);
  return ref.watch(consentRepositoryProvider).taskConsentVersion();
});

/// Giriş yapan kullanıcı görev takibinin güncel metnine açık rıza verdi mi.
final taskConsentProvider = FutureProvider<Result<bool, AppFailure>>(
  (ref) async => switch (await ref.watch(taskConsentVersionProvider.future)) {
    Ok(:final value) => Ok(value >= ConsentRepository.consentVersion),
    Err(:final error) => Err(error),
  },
);

/// Görev takibi açık rızası (KVKK m.6). Rıza yoksa sunucu girdi yazdırmaz.
class ConsentRepository {
  /// Supabase istemcisiyle oluşturur.
  ConsentRepository(this._client);

  final SupabaseClient _client;

  /// Güncel metin (sürüm 2: ödevler ve medrese hatmi de var). Eski metne
  /// rıza verenlere bir kez yeniden sorulur.
  static const consentVersion = 2;

  /// Kullanıcının rıza verdiği sürüm; rızası yoksa 0.
  Future<Result<int, AppFailure>> taskConsentVersion() =>
      guardSupabase(() async {
        final row = await _client
            .from('task_consents')
            .select('version')
            .maybeSingle();
        return row?['version'] as int? ?? 0;
      });

  /// Rıza verir.
  Future<Result<void, AppFailure>> giveTaskConsent() => guardSupabase(
    () => _client.rpc<void>('give_task_consent', params: {'v': consentVersion}),
  );

  /// Rızayı geri alır; görev girdileri, haftalık puanlar, ödevler
  /// ve alışkanlık analizi silinir.
  Future<Result<void, AppFailure>> revokeTaskConsent() =>
      guardSupabase(() => _client.rpc<void>('revoke_task_consent'));
}
