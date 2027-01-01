import 'package:e_medrese/core/constants/game_quiz.dart';

/// Hicret yolundaki durak.
class HicretStop {
  /// Durak.
  const HicretStop(this.name, this.info, this.levels);

  /// Yerin adı.
  final String name;

  /// Durağa varınca okunan kısa bilgi.
  final String info;

  /// Bu durağa varmak için sorulan soruların zorlukları.
  final List<QuizLevel> levels;
}

/// Mekke’den sonraki duraklar, yol sırasıyla.
const hicretStops = <HicretStop>[
  HicretStop(
    'Sevr Mağarası',
    'Peygamberimiz ve Hz. Ebû Bekir, Mekke’nin güneyindeki bu mağarada üç '
        'gece kaldı.',
    [QuizLevel.kolay],
  ),
  HicretStop(
    'Kudeyd',
    'Yolda Ümmü Ma‘bed’in çadırına uğradılar. Sütü çekilmiş bir koyun '
        'bereketle süt verdi.',
    [QuizLevel.kolay],
  ),
  HicretStop(
    'Cuhfe',
    'Mekke ile Medine arasında eski bir konak yeriydi. Şam ve Mısır '
        'yönünden gelen hacıların mîkat yeridir.',
    [QuizLevel.kolay, QuizLevel.orta],
  ),
  HicretStop(
    'Kubâ',
    'Medine’ye varmadan burada birkaç gün kaldılar ve Kubâ Mescidi’ni '
        'yaptılar.',
    [QuizLevel.orta],
  ),
  HicretStop(
    'Rânûnâ Vadisi',
    'Peygamberimiz ilk cuma namazını bu vadide kıldırdı.',
    [QuizLevel.orta, QuizLevel.zor],
  ),
  HicretStop(
    'Medine',
    'Medineliler onları sevinçle karşıladı. Hicret, hicri takvimin '
        'başlangıcı oldu.',
    [QuizLevel.orta, QuizLevel.zor],
  ),
];
