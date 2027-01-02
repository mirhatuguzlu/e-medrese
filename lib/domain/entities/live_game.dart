import 'dart:math';

import 'package:e_medrese/core/constants/game_quiz.dart';
import 'package:e_medrese/core/constants/game_spies.dart';

/// Meydan'daki canlı oyunlar.
enum LiveKind {
  /// Herkes aynı soruyu aynı anda cevaplar.
  yarisma('yarisma', 'Canlı yarışma', 2),

  /// Üç kandille başlanır, yanlışta biri söner.
  sonKandil('son_kandil', 'Son kandil', 3),

  /// Kelimeyi bilmeyen kişi bulunur.
  casus('casus', 'Casus', 4);

  const LiveKind(this.id, this.label, this.minPlayers);

  /// Sunucudaki ad.
  final String id;

  /// Ekranda görünen ad.
  final String label;

  /// Başlamak için en az oyuncu.
  final int minPlayers;

  /// Dini sorulu oyunlar canlı oyun rızası ister.
  bool get needsConsent => this != casus;
}

/// Oyunun sunucudaki adımı; adlar sunucuyla aynıdır.
enum LivePhase {
  /// Oyuncular toplanıyor.
  lobby,

  /// 3-2-1.
  countdown,

  /// Soru açık.
  question,

  /// Doğru cevap ve açıklaması.
  reveal,

  /// Casus: gizli kart.
  secret,

  /// Casus: sırayla ipucu.
  clue,

  /// Casus: tartışma.
  discuss,

  /// Casus: oylama.
  vote,

  /// Casus: yakalanan casusun son şansı.
  guess,

  /// Casus: turun sonucu.
  result,

  /// Oyun bitti.
  podium,
}

/// Casus'ta bir konuşmacı.
typedef LivePerson = ({String id, String name});

/// Kişinin kendi durumu.
typedef LiveMine = ({int score, int correct, int lights, bool out});

/// Kürsüde ya da ilk üçte bir ad.
typedef LiveTop = ({String name, int score, bool winner});

/// En çok zorlanılan soru.
typedef LiveHardest = ({int n, String text, int rightPercent});

/// Hocanın gördüğü oyuncu. Lobide yalnız kimlik ve ad gelir.
typedef LivePlayer = ({
  String id,
  String name,
  bool answered,
  bool? correct,
  int? ms,
  int score,
  int lights,
});

/// Bir kişinin oyunda o an görebildiği her şey. Sunucu, görmemesi gerekeni
/// yollamaz; yollanmayan alan `null` ya da boş listedir.
final class LiveView {
  /// `live_view` cevabını okur.
  factory LiveView.fromJson(Map<String, dynamic> json) {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) read) => [
      for (final e in json[key] as List<dynamic>? ?? const [])
        read(e as Map<String, dynamic>),
    ];
    List<String> texts(String key) =>
        (json[key] as List<dynamic>? ?? const []).cast();
    return LiveView._(
      id: json['id'] as String,
      kind: LiveKind.values.firstWhere(
        (k) => k.id == json['kind'],
        orElse: () => throw const FormatException('unknown live kind'),
      ),
      code: json['code'] as String,
      phase: LivePhase.values.firstWhere(
        (p) => p.name == json['phase'],
        orElse: () => throw const FormatException('unknown live phase'),
      ),
      round: json['round'] as int,
      rounds: json['rounds'] as int,
      speaker: json['speaker'] as int,
      seconds: json['seconds'] as int,
      held: json['held'] as bool,
      endsAt: switch (json['ends_at']) {
        final String s => DateTime.parse(s),
        _ => null,
      },
      now: DateTime.parse(json['now'] as String),
      me: json['me'] as String,
      isHost: json['is_host'] as bool,
      plays: json['plays'] as bool,
      playerCount: json['player_count'] as int,
      names: texts('names'),
      players: list(
        'players',
        (p) => (
          id: p['id'] as String,
          name: p['name'] as String,
          answered: p['answered'] as bool? ?? false,
          correct: p['correct'] as bool?,
          ms: p['ms'] as int?,
          score: p['score'] as int? ?? 0,
          lights: p['lights'] as int? ?? 0,
        ),
      ),
      question: json['question'] as String?,
      options: texts('options'),
      myChoice: json['my_choice'] as String?,
      my: switch (json['my']) {
        final Map<String, dynamic> m => (
          score: m['score'] as int,
          correct: m['correct'] as int,
          lights: m['lights'] as int,
          out: m['out'] as bool,
        ),
        _ => null,
      },
      standing: json['standing'] as int?,
      answer: json['answer'] as String?,
      why: json['why'] as String?,
      rightPercent: json['right_percent'] as int?,
      supportGiven: json['support_given'] as bool? ?? false,
      top: list(
        'top',
        (t) => (
          name: t['name'] as String,
          score: t['score'] as int,
          winner: t['winner'] as bool,
        ),
      ),
      hardest: switch (json['hardest']) {
        final Map<String, dynamic> h => (
          n: h['n'] as int,
          text: h['text'] as String,
          rightPercent: h['right_percent'] as int? ?? 0,
        ),
        _ => null,
      },
      topic: json['topic'] as String?,
      iAmSpy: json['i_am_spy'] as bool? ?? false,
      word: json['word'] as String?,
      waiting: json['waiting'] as bool? ?? false,
      speakers: list(
        'speakers',
        (s) => (id: s['id'] as String, name: s['name'] as String? ?? ''),
      ),
      guessOptions: texts('guess_options'),
      classWins: json['class_wins'] as int? ?? 0,
      spyWins: json['spy_wins'] as int? ?? 0,
      spyName: json['spy_name'] as String?,
      outcome: json['outcome'] as String?,
      votes: list(
        'votes',
        (v) => (
          voter: v['voter'] as String? ?? '',
          target: v['target'] as String? ?? '',
        ),
      ),
    );
  }

  const LiveView._({
    required this.id,
    required this.kind,
    required this.code,
    required this.phase,
    required this.round,
    required this.rounds,
    required this.speaker,
    required this.seconds,
    required this.held,
    required this.endsAt,
    required this.now,
    required this.me,
    required this.isHost,
    required this.plays,
    required this.playerCount,
    required this.names,
    required this.players,
    required this.question,
    required this.options,
    required this.myChoice,
    required this.my,
    required this.standing,
    required this.answer,
    required this.why,
    required this.rightPercent,
    required this.supportGiven,
    required this.top,
    required this.hardest,
    required this.topic,
    required this.iAmSpy,
    required this.word,
    required this.waiting,
    required this.speakers,
    required this.guessOptions,
    required this.classWins,
    required this.spyWins,
    required this.spyName,
    required this.outcome,
    required this.votes,
  });

  /// Oyunun kimliği.
  final String id;

  /// Tür.
  final LiveKind kind;

  /// Katılma kodu.
  final String code;

  /// Adım.
  final LivePhase phase;

  /// Kaçıncı soru ya da tur; başlamadıysa 0.
  final int round;

  /// Toplam soru ya da tur.
  final int rounds;

  /// Casus'ta konuşanın sırası, 1'den; ipucu adımı dışında 0.
  final int speaker;

  /// Sorunun süresi.
  final int seconds;

  /// Hoca bekletiyor mu.
  final bool held;

  /// Adımın bitişi, sunucu saatiyle; süresiz adımda `null`.
  final DateTime? endsAt;

  /// Cevabın hazırlandığı sunucu saati.
  final DateTime now;

  /// Kişinin kendi kimliği.
  final String me;

  /// Oyunu bu kişi mi başlattı.
  final bool isHost;

  /// Oyuncu mu; yöneten hocada `false`.
  final bool plays;

  /// Oyuncu sayısı.
  final int playerCount;

  /// Lobidekilerin adları.
  final List<String> names;

  /// Oyuncular; yalnız hocaya gelir.
  final List<LivePlayer> players;

  /// Soru.
  final String? question;

  /// Şıklar.
  final List<String> options;

  /// Verdiği cevap ya da oy.
  final String? myChoice;

  /// Kişinin kendi durumu; oynamayanda `null`.
  final LiveMine? my;

  /// Son kandil'de ayakta kalan.
  final int? standing;

  /// Doğru cevap; yalnız açıklamada.
  final String? answer;

  /// Açıklama.
  final String? why;

  /// Sınıfın doğru yüzdesi.
  final int? rightPercent;

  /// Bu turda elenenlerin desteği kandil yaktı mı.
  final bool supportGiven;

  /// İlk üç ya da kürsü.
  final List<LiveTop> top;

  /// En çok zorlanılan soru; yalnız hocaya, kürsüde.
  final LiveHardest? hardest;

  /// Casus'un konusu.
  final String? topic;

  /// Casus bu kişi mi.
  final bool iAmSpy;

  /// Gizli kelime; casusa sonuçtan önce gelmez.
  final String? word;

  /// Tur ortasında katıldı, sonrakini bekliyor.
  final bool waiting;

  /// Konuşma sırası.
  final List<LivePerson> speakers;

  /// Casusun son şans kelimeleri.
  final List<String> guessOptions;

  /// Sınıfın kazandığı tur.
  final int classWins;

  /// Casusların kazandığı tur.
  final int spyWins;

  /// Casusun adı.
  final String? spyName;

  /// Turun sonucu: `sinif`, `casus` ya da `iptal`.
  final String? outcome;

  /// Oylar; yalnız yöneten hocaya.
  final List<({String voter, String target})> votes;
}

/// Seçilen konulardan rastgele [count] soru, kolaydan zora.
List<Map<String, dynamic>> quizContent(
  Set<QuizTopic> topics,
  int count,
  Random random,
) {
  final pool = quizQuestions.where((q) => topics.contains(q.topic)).toList()
    ..shuffle(random);
  final picked = pool.take(count).toList()
    ..sort((a, b) => a.level.index.compareTo(b.level.index));
  return [
    for (final q in picked)
      {'text': q.text, 'answer': q.answer, 'wrong': q.wrong, 'why': q.why},
  ];
}

/// Her tur için ayrı konudan bir kelime ve aynı konudan 5 yanlış kelime.
List<Map<String, dynamic>> spyContent(int rounds, Random random) {
  final topics = spyWords.keys.toList()..shuffle(random);
  return [
    for (final t in topics.take(rounds))
      () {
        final words = [...spyWords[t]!]..shuffle(random);
        return {
          'topic': t,
          'word': words.first,
          'decoys': words.sublist(1, 6),
        };
      }(),
  ];
}
