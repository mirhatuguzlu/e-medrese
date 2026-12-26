import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/supabase_guard.dart';
import 'package:e_medrese/domain/entities/homework.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Uygulama genelindeki [HomeworkRepository].
final homeworkRepositoryProvider = Provider<HomeworkRepository>(
  (ref) => HomeworkRepository(Supabase.instance.client),
);

/// Medresenin ödevleri, en yeni önce. Öğrenci yalnız kendine verilenleri alır.
final AutoDisposeFutureProviderFamily<
  Result<List<Homework>, AppFailure>,
  String
>
homeworksProvider = FutureProvider.autoDispose.family(
  (ref, medreseId) => ref.watch(homeworkRepositoryProvider).list(medreseId),
);

/// Ödevler.
class HomeworkRepository {
  /// Supabase istemcisiyle oluşturur.
  HomeworkRepository(this._client);

  final SupabaseClient _client;

  // shortcut: son 100 ödev, sayfalama yok; liste uzayınca range() ile sayfala.
  static const _limit = 100;

  /// Medresenin ödevleri.
  Future<Result<List<Homework>, AppFailure>> list(String medreseId) =>
      guardSupabase(() async {
        final rows = await _client
            .from('homeworks')
            .select(
              'id, kind, title, body, due_on, created_at, student_id, '
              'homework_submissions(student_id, done_at, approved_at, '
              'feedback)',
            )
            .eq('medrese_id', medreseId)
            .order('created_at', ascending: false)
            .limit(_limit);
        return rows.map(Homework.fromJson).toList();
      });

  /// Ödev verir; [studentId] `null` ise bütün öğrencilere.
  Future<Result<void, AppFailure>> create({
    required String medreseId,
    required HomeworkKind kind,
    required String title,
    required String body,
    String? studentId,
    DateTime? dueOn,
  }) => guardSupabase(
    () => _client.from('homeworks').insert({
      'medrese_id': medreseId,
      'kind': kind.name,
      'title': title.trim(),
      'body': body.trim(),
      'student_id': studentId,
      'due_on': dueOn == null ? null : DateFormat('yyyy-MM-dd').format(dueOn),
    }),
  );

  /// Ödevi siler (hoca).
  Future<Result<void, AppFailure>> delete(String id) =>
      guardSupabase(() => _client.from('homeworks').delete().eq('id', id));

  /// Öğrenci "yaptım" der.
  Future<Result<void, AppFailure>> submit(String id) => guardSupabase(
    () => _client.rpc<void>('submit_homework', params: {'h': id}),
  );

  /// Hoca onaylar ya da notuyla geri çevirir.
  Future<Result<void, AppFailure>> review({
    required String id,
    required String studentId,
    required bool approve,
    required String feedback,
  }) => guardSupabase(
    () => _client.rpc<void>(
      'review_homework',
      params: {
        'h': id,
        's': studentId,
        'approve': approve,
        'feedback': feedback,
      },
    ),
  );
}
