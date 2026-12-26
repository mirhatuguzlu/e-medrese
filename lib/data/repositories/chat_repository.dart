import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/supabase_guard.dart';
import 'package:e_medrese/domain/entities/chat.dart';
import 'package:e_medrese/domain/entities/feed.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Uygulama genelindeki [ChatRepository].
final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepository(Supabase.instance.client),
);

/// Medresedeki sohbetlerim, son mesaja göre.
final AutoDisposeFutureProviderFamily<Result<List<Chat>, AppFailure>, String>
chatsProvider = FutureProvider.autoDispose.family(
  (ref, medreseId) => ref.watch(chatRepositoryProvider).chats(medreseId),
);

/// Bir sohbetin mesajları, en yeni önce; yeni mesaj gelince güncellenir.
final AutoDisposeStreamProviderFamily<List<ChatMessage>, String>
messagesProvider = StreamProvider.autoDispose.family(
  (ref, chatId) => ref.watch(chatRepositoryProvider).messages(chatId),
);

/// Hoca-öğrenci mesajlaşması.
class ChatRepository {
  /// Supabase istemcisiyle oluşturur.
  ChatRepository(this._client);

  final SupabaseClient _client;

  /// Medresedeki sohbetlerim.
  Future<Result<List<Chat>, AppFailure>> chats(String medreseId) =>
      guardSupabase(() async {
        final rows = await _client.rpc<List<dynamic>>(
          'my_chats',
          params: {'m': medreseId},
        );
        return rows.cast<Map<String, dynamic>>().map(Chat.fromJson).toList();
      });

  /// [otherId] ile sohbeti açar (yoksa kurar); kimliğini döner.
  Future<Result<String, AppFailure>> open({
    required String medreseId,
    required String otherId,
  }) => guardSupabase(
    () => _client.rpc<String>(
      'open_direct_chat',
      params: {'m': medreseId, 'other': otherId},
    ),
  );

  // shortcut: son 200 mesaj; eskiler için sayfalama gerekince ekle.
  /// Sohbetin mesajları, canlı.
  Stream<List<ChatMessage>> messages(String chatId) => _client
      .from('messages')
      .stream(primaryKey: ['id'])
      .eq('conversation_id', chatId)
      .order('created_at')
      .limit(200)
      .map((rows) => rows.map(ChatMessage.fromJson).toList());

  /// Mesaj yazar.
  Future<Result<void, AppFailure>> send(String chatId, String body) =>
      guardSupabase(
        () => _client.from('messages').insert({
          'conversation_id': chatId,
          'body': body.trim(),
        }),
      );

  /// Kendi mesajını siler.
  Future<Result<void, AppFailure>> deleteMessage(String id) =>
      guardSupabase(() => _client.from('messages').delete().eq('id', id));

  /// Sohbeti okundu sayar.
  Future<Result<void, AppFailure>> markRead(String chatId) => guardSupabase(
    () => _client.rpc<void>('mark_chat_read', params: {'c': chatId}),
  );

  /// Karşı tarafın mesajını şikayet eder (5651).
  Future<Result<void, AppFailure>> report({
    required String messageId,
    required ReportReason reason,
    required String note,
  }) => guardSupabase(
    () => _client.rpc<void>(
      'report_message',
      params: {'msg': messageId, 'reason': reason.name, 'note': note},
    ),
  );
}
