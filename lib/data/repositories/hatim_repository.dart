import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/supabase_guard.dart';
import 'package:e_medrese/domain/entities/hatim.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Uygulama genelindeki [HatimRepository].
final hatimRepositoryProvider = Provider<HatimRepository>(
  (ref) => HatimRepository(Supabase.instance.client),
);

/// Medresenin hatimleri, en yeni önce; en çok biri açık.
final AutoDisposeFutureProviderFamily<Result<List<Hatim>, AppFailure>, String>
hatimsProvider = FutureProvider.autoDispose.family(
  (ref, medreseId) => ref.watch(hatimRepositoryProvider).list(medreseId),
);

/// Bir hatmin 30 cüzü.
final AutoDisposeFutureProviderFamily<
  Result<List<HatimPart>, AppFailure>,
  String
>
hatimPartsProvider = FutureProvider.autoDispose.family(
  (ref, hatimId) => ref.watch(hatimRepositoryProvider).parts(hatimId),
);

/// Medrese hatmi.
class HatimRepository {
  /// Supabase istemcisiyle oluşturur.
  HatimRepository(this._client);

  final SupabaseClient _client;

  /// Medresenin hatimleri.
  Future<Result<List<Hatim>, AppFailure>> list(String medreseId) =>
      guardSupabase(() async {
        final rows = await _client
            .from('hatims')
            .select('id, title, created_at, finished_at')
            .eq('medrese_id', medreseId)
            .order('created_at', ascending: false);
        return rows.map(Hatim.fromJson).toList();
      });

  /// Hatim açar (hoca).
  Future<Result<void, AppFailure>> open({
    required String medreseId,
    required String title,
  }) => guardSupabase(
    () => _client.from('hatims').insert({
      'medrese_id': medreseId,
      'title': title.trim(),
    }),
  );

  /// Hatmi siler (hoca).
  Future<Result<void, AppFailure>> delete(String id) =>
      guardSupabase(() => _client.from('hatims').delete().eq('id', id));

  /// Cüzler, sırasıyla.
  Future<Result<List<HatimPart>, AppFailure>> parts(String hatimId) =>
      guardSupabase(() async {
        final rows = await _client.rpc<List<dynamic>>(
          'hatim_parts_of',
          params: {'h': hatimId},
        );
        return rows
            .cast<Map<String, dynamic>>()
            .map(HatimPart.fromJson)
            .toList();
      });

  /// Cüzü üstüne alır.
  Future<Result<void, AppFailure>> take(String hatimId, int part) =>
      _part('take_hatim_part', hatimId, part);

  /// Okunmamış cüzü bırakır; hoca başkasınınkini de bırakabilir.
  Future<Result<void, AppFailure>> release(String hatimId, int part) =>
      _part('release_hatim_part', hatimId, part);

  /// Cüzü okundu işaretler; son cüzse hatim biter.
  Future<Result<void, AppFailure>> complete(String hatimId, int part) =>
      _part('complete_hatim_part', hatimId, part);

  Future<Result<void, AppFailure>> _part(String fn, String id, int part) =>
      guardSupabase(() => _client.rpc<void>(fn, params: {'h': id, 'n': part}));
}
