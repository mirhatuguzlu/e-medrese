/// Harfin kelimedeki yeri.
enum LetterPlace {
  /// Kelimenin başı.
  bas('Kelimenin başında'),

  /// Kelimenin ortası.
  orta('Kelimenin ortasında'),

  /// Kelimenin sonu.
  son('Kelimenin sonunda');

  const LetterPlace(this.label);

  /// Ekranda görünen ad.
  final String label;
}

/// Kur’an harfi.
class ArabicLetter {
  /// Harf.
  const ArabicLetter(this.char, this.name, this.shape, {this.joins = true});

  /// Yalın yazılışı.
  final String char;

  /// Türkçe adı.
  final String name;

  /// Benzer yazılan harflerin ortak sayısı; yanlış şıklar önce buradan gelir.
  final int shape;

  /// Kendinden sonraki harfe bitişir mi. Bitişmeyen harflerin başta ve ortada
  /// ayrı bir biçimi yoktur.
  final bool joins;

  /// Sorulabilecek yerler.
  List<LetterPlace> get places =>
      joins ? LetterPlace.values : const [LetterPlace.son];

  /// [place]'teki yazılışı; uzatma çizgisi (ـ) harfi o biçimde çizdirir.
  String at(LetterPlace place) => switch (place) {
    LetterPlace.bas => '$charـ',
    LetterPlace.orta => 'ـ$charـ',
    LetterPlace.son => 'ـ$char',
  };
}

/// Elif-ba’nın 28 harfi. Lamelif iki harfin birleşimi, hemze ise ayrı bir
/// işaret olduğu için oyuna alınmadı.
const arabicLetters = <ArabicLetter>[
  ArabicLetter('ا', 'Elif', 0, joins: false),
  ArabicLetter('ب', 'Be', 1),
  ArabicLetter('ت', 'Te', 1),
  ArabicLetter('ث', 'Se', 1),
  ArabicLetter('ج', 'Cim', 2),
  ArabicLetter('ح', 'Ha', 2),
  ArabicLetter('خ', 'Hı', 2),
  ArabicLetter('د', 'Dal', 3, joins: false),
  ArabicLetter('ذ', 'Zel', 3, joins: false),
  ArabicLetter('ر', 'Ra', 3, joins: false),
  ArabicLetter('ز', 'Ze', 3, joins: false),
  ArabicLetter('س', 'Sin', 4),
  ArabicLetter('ش', 'Şın', 4),
  ArabicLetter('ص', 'Sad', 4),
  ArabicLetter('ض', 'Dad', 4),
  ArabicLetter('ط', 'Tı', 5),
  ArabicLetter('ظ', 'Zı', 5),
  ArabicLetter('ع', 'Ayn', 6),
  ArabicLetter('غ', 'Gayn', 6),
  ArabicLetter('ف', 'Fe', 7),
  ArabicLetter('ق', 'Kaf', 7),
  ArabicLetter('ك', 'Kef', 0),
  ArabicLetter('ل', 'Lam', 0),
  ArabicLetter('م', 'Mim', 8),
  ArabicLetter('ن', 'Nun', 1),
  ArabicLetter('ه', 'He', 8),
  ArabicLetter('و', 'Vav', 7, joins: false),
  ArabicLetter('ي', 'Ye', 1),
];
