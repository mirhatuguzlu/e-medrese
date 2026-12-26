/// Hocanın rütbesi. Eşikler sunucuda (`teacher_level_at`), sırası aynıdır.
/// Adlar Osmanlı ilmiye geleneğinden gelir.
enum TeacherRank {
  /// Göreve yeni başlayan.
  mulazim('Mülazım'),

  /// Müderris yardımcısı.
  muid('Muîd'),

  /// Medrese hocası.
  muderris('Müderris'),

  /// Herkese açık ders okutan.
  dersiam('Dersiâm'),

  /// Huzur derslerinde ders anlatan.
  mukarrir('Mukarrir'),

  /// Müderrislerin başı.
  basmuderris('Başmüderris'),

  /// Alimlerin reisi.
  reisululema('Reisü’l-ulemâ');

  const TeacherRank(this.label);

  /// Sunucudaki kademeden.
  factory TeacherRank.fromLevel(int level) =>
      values[level.clamp(0, values.length - 1)];

  /// Ekranda görünen ad.
  final String label;

  /// Sonraki rütbe; en üstteyse `null`.
  TeacherRank? get next => index + 1 < values.length ? values[index + 1] : null;
}

/// Hizmet puanının geldiği yer; adları `teacher_points.source` ile aynı.
enum TeacherSource {
  /// Talebelerin görev işaretlediği günler.
  gorev('Talebelerin görevlerini işaretledi'),

  /// Onaylanan ödevler.
  odev('Verdiğin ödevler yapıldı'),

  /// Okunan cüzler.
  hatim('Açtığın hatimde cüz okundu'),

  /// Bitirilen dersler.
  kurs('Verdiğin kursta ders bitti');

  const TeacherSource(this.label);

  /// Ekranda görünen ad.
  final String label;
}

/// Hocanın kendi ilerlemesi (`my_teacher_progress`).
final class TeacherProgress {
  /// İlerleme.
  const TeacherProgress({
    required this.points,
    required this.rank,
    required this.levelAt,
    required this.nextAt,
    required this.week,
    required this.sources,
  });

  /// RPC sonucundan oluşturur.
  factory TeacherProgress.fromJson(Map<String, dynamic> json) {
    final sources = json['sources'] as Map<String, dynamic>;
    return TeacherProgress(
      points: json['points'] as int,
      rank: TeacherRank.fromLevel(json['level'] as int),
      levelAt: json['level_at'] as int,
      nextAt: json['next_at'] as int?,
      week: json['week'] as int,
      sources: {
        for (final s in TeacherSource.values)
          if (sources[s.name] case final int p) s: p,
      },
    );
  }

  /// Toplam hizmet puanı.
  final int points;

  /// Rütbe.
  final TeacherRank rank;

  /// Bu rütbenin eşiği.
  final int levelAt;

  /// Sonraki rütbenin eşiği; en üstteyse `null`.
  final int? nextAt;

  /// Son 7 günde kazanılan.
  final int week;

  /// Kaynağa göre puan.
  final Map<TeacherSource, int> sources;

  /// Sonraki rütbeye ilerleme (0–1).
  double get fraction => switch (nextAt) {
    final next? => (points - levelAt) / (next - levelAt),
    null => 1,
  };
}
