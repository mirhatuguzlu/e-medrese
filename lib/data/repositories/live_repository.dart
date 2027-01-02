import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/supabase_guard.dart';
import 'package:e_medrese/domain/entities/live_game.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Uygulama genelindeki [LiveRepository].
final liveRepositoryProvider = Provider<LiveRepository>(
  (ref) => LiveRepository(Supabase.instance.client),
);

/// Canlı oyun rızasının sürümü; yoksa 0.
final liveConsentProvider = FutureProvider<Result<int, AppFailure>>((ref) {
  if (ref.watch(sessionProvider).valueOrNull == null) return const Ok(0);
  return ref.watch(liveRepositoryProvider).consentVersion();
});

/// İçinde olduğum oyun; yoksa `null`.
final AutoDisposeFutureProvider<Result<String?, AppFailure>>
myLiveGameProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(liveRepositoryProvider).mine(),
);

/// Zayıf bağlantıda istek asılı kalmasın; oyun beklemez, yeniden denenir.
/// Hepsi yinelenebilir; yinelenemeyen [LiveRepository.create] sınırsızdır.
const _timeout = Duration(seconds: 4);

/// Meydan'ın canlı oyunları. Kurallar sunucudadır; buradan yalnız istek gider.
class LiveRepository {
  /// Supabase istemcisiyle oluşturur.
  LiveRepository(this._client);

  final SupabaseClient _client;

  Future<Result<void, AppFailure>> _call(
    String fn, [
    Map<String, dynamic>? params,
  ]) => guardSupabase(
    () => _client.rpc<void>(fn, params: params).timeout(_timeout),
  );

  /// Oyun açar; kimliğini döner.
  Future<Result<String, AppFailure>> create({
    required String medreseId,
    required LiveKind kind,
    required bool plays,
    required int seconds,
    required List<Map<String, dynamic>> content,
  }) => guardSupabase(
    () => _client.rpc<String>(
      'create_live_game',
      params: {
        'm': medreseId,
        'kind': kind.id,
        'plays': plays,
        'seconds': seconds,
        'content': content,
      },
    ),
  );

  /// Kodla girer; oyunun kimliğini döner.
  Future<Result<String, AppFailure>> join(String code) => guardSupabase(
    () => _client
        .rpc<String>('join_live_game', params: {'code': code})
        .timeout(_timeout),
  );

  /// Açık oyunum, yoksa en son biten.
  Future<Result<String?, AppFailure>> mine() =>
      guardSupabase(() => _client.rpc<String?>('my_live_game'));

  /// Oyunun benim görebildiğim hâli.
  Future<Result<LiveView, AppFailure>> view(String id) =>
      guardSupabase(() async {
        final json = await _client
            .rpc<Map<String, dynamic>>('live_view', params: {'g': id})
            .timeout(_timeout);
        return LiveView.fromJson(json);
      });

  /// Oyun satırı değiştikçe haber verir.
  Stream<void> changes(String id) => _client
      .from('live_games')
      .stream(primaryKey: ['id'])
      .eq('id', id)
      .map((_) {});

  /// Hoca başlatır.
  Future<Result<void, AppFailure>> start(String id) =>
      _call('start_live_game', {'g': id});

  /// Oyundan çıkar.
  Future<Result<void, AppFailure>> leave(String id) =>
      _call('leave_live_game', {'g': id});

  /// Hoca açıklamayı ya da sonucu bekletir.
  Future<Result<void, AppFailure>> hold(String id) =>
      _call('hold_live_game', {'g': id});

  /// Hoca oyunu bitirir; kürsü açılır.
  Future<Result<void, AppFailure>> finish(String id) =>
      _call('finish_live_game', {'g': id});

  /// Hoca oyunu kapatır; kayıtlar silinir.
  Future<Result<void, AppFailure>> close(String id) =>
      _call('close_live_game', {'g': id});

  /// Hoca bir kişiyi çıkarır.
  Future<Result<void, AppFailure>> kick(String id, String userId) =>
      _call('kick_live_player', {'g': id, 'u': userId});

  /// Cevap, oy ya da tahmin.
  Future<Result<void, AppFailure>> answer(
    String id,
    int round,
    String choice,
  ) => _call('live_answer', {'g': id, 'r': round, 'choice': choice});

  /// [at] adımının geçilmesini ister; adım değiştiyse sunucu bir şey yapmaz.
  Future<Result<void, AppFailure>> advance(String id, LiveView at) => _call(
    'live_advance',
    {'g': id, 'r': at.round, 'p': at.phase.name, 's': at.speaker},
  );

  /// Canlı oyun rızasının sürümü; yoksa 0.
  Future<Result<int, AppFailure>> consentVersion() =>
      guardSupabase(() => _client.rpc<int>('live_consent_version'));

  /// Rıza verir.
  Future<Result<void, AppFailure>> giveConsent() =>
      _call('give_live_consent', {'v': 1});

  /// Rızayı geri alır; yarışma kayıtları silinir.
  Future<Result<void, AppFailure>> revokeConsent() =>
      _call('revoke_live_consent');
}
