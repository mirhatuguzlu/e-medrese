/// Bir hoca ile bir öğrenci arasındaki sohbetin listedeki özeti.
final class Chat {
  /// Sohbet.
  const Chat({
    required this.id,
    required this.otherId,
    required this.otherName,
    required this.lastBody,
    required this.lastAt,
    required this.lastMine,
    required this.unread,
  });

  /// `my_chats` satırından oluşturur.
  factory Chat.fromJson(Map<String, dynamic> json) => Chat(
    id: json['conversation_id'] as String,
    otherId: json['other_id'] as String,
    otherName: json['other_name'] as String,
    lastBody: json['last_body'] as String,
    lastAt: DateTime.parse(json['last_at'] as String).toLocal(),
    lastMine: json['last_mine'] as bool,
    unread: json['unread'] as int,
  );

  /// Kimlik.
  final String id;

  /// Karşı taraf.
  final String otherId;

  /// Karşı tarafın adı (boş olabilir).
  final String otherName;

  /// Son mesaj.
  final String lastBody;

  /// Son mesajın zamanı.
  final DateTime lastAt;

  /// Son mesajı giriş yapan kullanıcı mı yazdı.
  final bool lastMine;

  /// Okunmamış mesaj sayısı.
  final int unread;
}

/// Mesaj.
final class ChatMessage {
  /// Mesaj.
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.body,
    required this.createdAt,
  });

  /// `messages` satırından oluşturur.
  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: json['id'] as String,
    senderId: json['sender_id'] as String,
    body: json['body'] as String,
    createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
  );

  /// Kimlik.
  final String id;

  /// Yazan.
  final String senderId;

  /// Metin.
  final String body;

  /// Zaman.
  final DateTime createdAt;
}
