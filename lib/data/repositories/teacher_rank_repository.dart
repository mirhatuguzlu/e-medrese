import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/supabase_guard.dart';
import 'package:e_medrese/domain/entities/teacher_rank.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Uygulama genelindeki [TeacherRankRepository].
final teacherRankRepositoryProvider = Provider<TeacherRankRepository>(
  (ref) => TeacherRankRepository(Supabase.instance.client),
);

/// Medresedeki hocaların rütbeleri (hoca -> rütbe); bütün üyeler görür.
final AutoDisposeFutureProviderFamily<
  Result<Map<String, TeacherRank>, AppFailure>,
  String
>
teacherRanksProvider = FutureProvider.autoDispose.family(
  (ref, medreseId) => ref.watch(teacherRankRepositoryProvider).ranks(medreseId),
);

/// Giriş yapan hocanın medresedeki ilerlemesi.
final AutoDisposeFutureProviderFamily<
  Result<TeacherProgress, AppFailure>,
  String
>
teacherProgressProvider = FutureProvider.autoDispose.family(
  (ref, medreseId) =>
      ref.watch(teacherRankRepositoryProvider).myProgress(medreseId),
);

/// Hoca rütbeleri.
class TeacherRankRepository {
  /// Supabase istemcisiyle oluşturur.
  TeacherRankRepository(this._client);

  final SupabaseClient _client;

  /// Medresedeki rütbeler.
  Future<Result<Map<String, TeacherRank>, AppFailure>> ranks(
    String medreseId,
  ) => guardSupabase(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'teacher_ranks',
      params: {'m': medreseId},
    );
    return {
      for (final r in rows.cast<Map<String, dynamic>>())
        r['teacher_id'] as String: TeacherRank.fromLevel(r['level'] as int),
    };
  });

  /// Kendi ilerlemen.
  Future<Result<TeacherProgress, AppFailure>> myProgress(String medreseId) =>
      guardSupabase(
        () async => TeacherProgress.fromJson(
          await _client.rpc<Map<String, dynamic>>(
            'my_teacher_progress',
            params: {'m': medreseId},
          ),
        ),
      );
}
