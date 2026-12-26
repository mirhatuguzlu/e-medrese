import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/supabase_guard.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Uygulama genelindeki [JourneyRepository].
final journeyRepositoryProvider = Provider<JourneyRepository>(
  (ref) => JourneyRepository(Supabase.instance.client),
);

/// Öğrencinin bütün medreselerdeki bütün görev girdileri (seri ve rozetler
/// için), en yeni önce. İşaretleyince geçersiz kılınır.
final AutoDisposeFutureProvider<Result<List<TaskEntry>, AppFailure>>
myEntriesProvider =
    FutureProvider.autoDispose<Result<List<TaskEntry>, AppFailure>>((ref) {
      final me = ref.watch(sessionProvider).valueOrNull?.user.id;
      if (me == null) return const Ok([]);
      return ref.watch(journeyRepositoryProvider).entries(me);
    });

/// Öğrencinin kendi yolculuğu.
class JourneyRepository {
  /// Supabase istemcisiyle oluşturur.
  JourneyRepository(this._client);

  final SupabaseClient _client;

  /// PostgREST bir istekte en çok bu kadar satır döner.
  static const _page = 1000;

  /// Kullanıcının bütün girdileri.
  Future<Result<List<TaskEntry>, AppFailure>> entries(String userId) =>
      guardSupabase(() async {
        final all = <TaskEntry>[];
        while (true) {
          final rows = await _client
              .from('task_entries')
              .select('student_id, task_id, day, item, value')
              .eq('student_id', userId)
              .order('day', ascending: false)
              .order('medrese_id')
              .order('task_id')
              .order('item')
              .range(all.length, all.length + _page - 1);
          all.addAll(rows.map(TaskEntry.fromJson));
          if (rows.length < _page) return all;
        }
      });
}
