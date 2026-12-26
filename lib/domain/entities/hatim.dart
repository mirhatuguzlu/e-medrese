/// Medresenin birlikte okuduğu hatim.
final class Hatim {
  /// Hatim.
  const Hatim({
    required this.id,
    required this.title,
    required this.createdAt,
    this.finishedAt,
  });

  /// `hatims` satırından oluşturur.
  factory Hatim.fromJson(Map<String, dynamic> json) => Hatim(
    id: json['id'] as String,
    title: json['title'] as String,
    createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    finishedAt: DateTime.tryParse(
      json['finished_at'] as String? ?? '',
    )?.toLocal(),
  );

  /// Kimlik.
  final String id;

  /// Ad.
  final String title;

  /// Başladığı zaman.
  final DateTime createdAt;

  /// Bittiği zaman; sürüyorsa `null`.
  final DateTime? finishedAt;
}

/// Hatmin bir cüzü.
final class HatimPart {
  /// Cüz.
  const HatimPart({
    required this.part,
    required this.taken,
    required this.done,
    required this.mine,
    this.reader,
  });

  /// `hatim_parts_of` satırından oluşturur.
  factory HatimPart.fromJson(Map<String, dynamic> json) => HatimPart(
    part: json['part'] as int,
    taken: json['taken'] as bool,
    done: json['done'] as bool,
    mine: json['mine'] as bool,
    reader: json['reader'] as String?,
  );

  /// Cüz numarası (1–30).
  final int part;

  /// Biri aldı.
  final bool taken;

  /// Okundu.
  final bool done;

  /// Giriş yapan kullanıcı aldı.
  final bool mine;

  /// Alanın adı; yalnız hocalara gelir.
  final String? reader;
}
