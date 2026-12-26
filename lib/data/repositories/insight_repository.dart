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

/// Giriş yapan kullanıcı alışkanlık analizine açık rıza verdi mi.
final insightConsentProvider = FutureProvider<Result<bool, AppFailure>>((ref) {
  if (ref.watch(sessionProvider).valueOrNull == null) return const Ok(false);
  return ref.watch(insightRepositoryProvider).hasConsent();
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

  /// Kullanıcının rızası var mı.
  Future<Result<bool, AppFailure>> hasConsent() => guardSupabase(() async {
    final row = await _client
        .from('insight_consents')
        .select('user_id')
        .maybeSingle();
    return row != null;
  });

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
