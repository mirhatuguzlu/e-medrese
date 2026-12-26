import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/supabase_guard.dart';
import 'package:e_medrese/domain/entities/student_insight.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Uygulama genelindeki [InsightRepository].
final insightRepositoryProvider = Provider<InsightRepository>(
  (ref) => InsightRepository(Supabase.instance.client),
);

/// Alışkanlık analizi rızası: 0 yok, 1 sonradan girilen bir medrese için
/// eksik, 2 bütün medreselerinde açık.
final insightConsentProvider = FutureProvider<Result<int, AppFailure>>((ref) {
  if (ref.watch(sessionProvider).valueOrNull == null) return const Ok(0);
  return ref.watch(insightRepositoryProvider).consentState();
});

/// Medresenin öğrencilerinin özetleri (öğrenci -> özet); rıza vermeyen
/// öğrencinin değeri `null`. Yalnız hocalar okur.
final AutoDisposeFutureProviderFamily<
  Result<Map<String, StudentInsight?>, AppFailure>,
  String
>
insightsProvider = FutureProvider.autoDispose.family(
  (ref, medreseId) => ref.watch(insightRepositoryProvider).insights(medreseId),
);

/// Öğrencinin alışkanlık analizi: ayrı açık rıza, giriş kaydı ve hocanın
/// okuduğu özet.
class InsightRepository {
  /// Supabase istemcisiyle oluşturur.
  InsightRepository(this._client);

  final SupabaseClient _client;

  /// Rızanın durumu (bkz. [insightConsentProvider]).
  Future<Result<int, AppFailure>> consentState() =>
      guardSupabase(() => _client.rpc<int>('insight_consent_state'));

  /// Rıza verir.
  Future<Result<void, AppFailure>> giveConsent() =>
      guardSupabase(() => _client.rpc<void>('give_insight_consent'));

  /// Rızayı geri alır; giriş kayıtları silinir.
  Future<Result<void, AppFailure>> revokeConsent() =>
      guardSupabase(() => _client.rpc<void>('revoke_insight_consent'));

  /// Uygulamaya girildiğini yazar; rıza yoksa sunucu hiçbir şey yazmaz.
  Future<Result<void, AppFailure>> logVisit() =>
      guardSupabase(() => _client.rpc<void>('log_visit'));

  /// Öğrenci özetleri.
  Future<Result<Map<String, StudentInsight?>, AppFailure>> insights(
    String medreseId,
  ) => guardSupabase(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'medrese_insights',
      params: {'m': medreseId},
    );
    return {
      for (final r in rows.cast<Map<String, dynamic>>())
        r['student_id'] as String: switch (r['insight']) {
          final Map<String, dynamic> json => StudentInsight.fromJson(json),
          _ => null,
        },
    };
  });
}
