import 'dart:math';

import 'package:e_medrese/domain/entities/student_insight.dart';

/// Hocanın bir talebe hakkında okuduğu cümleler.
final class InsightReport {
  /// Rapor.
  const InsightReport({
    required this.headline,
    required this.paragraphs,
    required this.suggestion,
    required this.draft,
    required this.attention,
  });

  /// Listede de görünen tek kısa cümle.
  final String headline;

  /// 3–5 kısa paragraf.
  final List<String> paragraphs;

  /// Hocanın bu hafta yapabileceği.
  final String suggestion;

  /// Talebeye gidecek hazır mesaj. Analizi talebe görmediği için buradaki
  /// gözlemlerden söz etmez.
  final String draft;

  /// Hocanın hâlini sorması iyi olur.
  final bool attention;
}

/// Raporun ana havası; başlığı, öneriyi ve mesajı belirler.
enum _Mood {
  unknown,
  silent,
  falling,
  browsing,
  slow,
  homework,
  rising,
  steady,
  weekend,
  wavy,
  visitor;

  bool get attention => switch (this) {
    silent || falling || browsing || slow || homework => true,
    _ => false,
  };
}

enum _Trend { up, flat, down }

/// [i] özetini hocanın okuyacağı cümlelere çevirir. Yalnız görülen
/// alışkanlığı söyler; teşhis koymaz, inancı yargılamaz, sayı yazmaz.
InsightReport describeStudent(StudentInsight i, String name) {
  final o = _Observation(i);
  final mood = o.mood;
  return InsightReport(
    headline: o.headline(mood),
    paragraphs: switch (mood) {
      _Mood.unknown => o.unknownStory(),
      _Mood.silent => o.silentStory(),
      _ => o.portrait(),
    },
    suggestion: o.suggestion(mood),
    draft: _draft(mood, name),
    attention: mood.attention,
  );
}

String _draft(_Mood mood, String name) {
  final first = name.trim().split(RegExp(r'\s+')).first;
  final hello = first.isEmpty ? 'Selamün aleyküm' : 'Selamün aleyküm $first';
  return switch (mood) {
    _Mood.unknown =>
      '$hello, nasılsın? Seni daha yakından tanımak isterim. '
          'Hangi saatlerde çalışmak sana iyi geliyor, neler okumayı '
          'seviyorsun?',
    _Mood.silent || _Mood.falling || _Mood.slow || _Mood.browsing =>
      '$hello, nasılsın? Aklıma geldin, hâlini hatırını sormak istedim. '
          'Yapabileceğim bir şey olursa buradayım.',
    _Mood.homework =>
      '$hello, nasılsın? Ödevlerde takıldığın bir yer varsa birlikte '
          'bakalım, çekinmeden yaz.',
    _Mood.rising || _Mood.steady =>
      '$hello, nasılsın? Gayretin beni sevindiriyor, Allah razı olsun. '
          'Bir ara oturup okuduklarını konuşalım.',
    _Mood.weekend || _Mood.wavy || _Mood.visitor =>
      '$hello, nasılsın? Çalışmaların nasıl gidiyor? Bu hafta birlikte '
          'küçük bir hedef seçelim mi?',
  };
}

const _prayers = ['sabah', 'öğle', 'ikindi', 'akşam', 'yatsı'];

const _readings = {
  'cuz': 'Kur’an',
  'risale': 'Risale-i Nur',
  'kitap': 'İslami kitap',
  'cevsen': 'Cevşen',
};

/// Dilimin adı ve o saatlerde giren birinin bıraktığı izlenim.
(String, String) _slotWords(VisitSlot s) => switch (s) {
  VisitSlot.seher => ('seher vaktinde', 'Güne erken başlıyor'),
  VisitSlot.sabah => (
    'sabah saatlerinde',
    'İşini günün başında halletmeyi seviyor gibi',
  ),
  VisitSlot.ogle => ('öğle saatlerinde', 'Günün ortasında kendine yer açıyor'),
  VisitSlot.ikindi => (
    'ikindi sularında',
    'Günün telaşı azalınca vakit ayırıyor gibi',
  ),
  VisitSlot.aksam => ('akşam saatlerinde', 'Gününü akşam toparlıyor'),
  VisitSlot.gece => ('gece geç saatlerde', 'Sessiz saatleri seviyor gibi'),
};

/// Sayıların kelimeye dökülmeden önceki yorumu.
final class _Observation {
  _Observation(this.i);

  final StudentInsight i;

  /// Görev düzeni; birkaç günden kısa programda `null`. Program yeniden
  /// başlatıldıysa işaretli gün, mümkün günü aşabilir.
  late final double? rate = i.possible < 3
      ? null
      : min(i.marked, i.possible) / i.possible;

  late final double? _ratePrev = i.possiblePrev < 7
      ? null
      : min(i.markedPrev, i.possiblePrev) / i.possiblePrev;

  /// Giriş kaydı ancak rızayla başlar; sorgu bugünle birlikte 29 gündür.
  late final int _window = min(i.daysKnown, 28) + 1;
  late final double _visitRate = i.visitDays / _window;

  /// En son iz (giriş ya da işaret) kaç gün önce. Girişe 28 gün geriye
  /// bakılır; hiç yoksa rızadan beri görünmüyor demektir.
  late final int _silence = min(
    i.lastVisit ?? i.daysKnown,
    i.lastMark ?? i.daysKnown,
  );

  late final _Trend? _trend = switch ((rate, _ratePrev)) {
    (final now?, final prev?) when now - prev >= 0.2 => _Trend.up,
    (final now?, final prev?) when prev - now >= 0.2 => _Trend.down,
    (_?, _?) => _Trend.flat,
    _ => null,
  };

  /// En çok girilen dilim ve girilen günlerdeki payı (dilimler çakışabilir).
  late final VisitSlot _slot = VisitSlot.values.reduce(
    (a, b) => _count(b) > _count(a) ? b : a,
  );
  late final double _slotShare = i.visitDays < 3
      ? 0
      : _count(_slot) / i.visitDays;

  int _count(VisitSlot s) => i.slots[s] ?? 0;

  late final bool _weekend =
      _window >= 14 && i.visitDays >= 4 && i.weekendDays * 2 >= i.visitDays;

  late final bool _homeworkPiles =
      i.homeworkLate >= 2 && i.homeworkLate * 2 >= i.homeworkGiven;

  late final _Mood mood = switch (rate) {
    _ when i.daysKnown < 7 => _Mood.unknown,
    _ when _silence >= 7 => _Mood.silent,
    _ when i.visitDays < 3 && i.marked < 3 => _Mood.unknown,
    null => _homeworkPiles ? _Mood.homework : _Mood.visitor,
    < 0.6 when _trend == _Trend.down => _Mood.falling,
    < 0.25 => _visitRate >= 0.5 ? _Mood.browsing : _Mood.slow,
    _ when _homeworkPiles => _Mood.homework,
    _ when _trend == _Trend.up => _Mood.rising,
    >= 0.8 => _Mood.steady,
    _ => _weekend ? _Mood.weekend : _Mood.wavy,
  };

  String headline(_Mood mood) => switch (mood) {
    _Mood.unknown => 'Onu henüz yeterince tanımıyoruz.',
    _Mood.silent => 'Bir süredir görünmüyor, bir selamın iyi gelir.',
    _Mood.falling => 'Temposu düştü, bir selamın iyi gelir.',
    _Mood.browsing => 'Sık uğruyor ama görev işaretlediği gün az.',
    _Mood.slow => 'Düzeni henüz oturmamış, yanında birini isteyebilir.',
    _Mood.homework =>
      (rate ?? 0) >= 0.5
          ? 'Görevlerinde düzenli ama ödevleri birikiyor.'
          : 'Ödevleri birikiyor, bir el uzatmak iyi gelir.',
    _Mood.rising => 'Yükselişte, son haftaları öncekinden canlı.',
    _Mood.steady when _slotShare >= 0.6 => switch (_slot) {
      VisitSlot.seher || VisitSlot.sabah => 'İstikrarlı bir sabah insanı.',
      VisitSlot.aksam ||
      VisitSlot.gece => 'Gününü akşam toparlayan, istikrarlı biri.',
      _ => 'İstikrarlı, işini gün içinde bitiriyor.',
    },
    _Mood.steady => 'Düzenli ve sessiz ilerleyen biri gibi görünüyor.',
    _Mood.weekend => 'Hafta içi sakin, hafta sonu toparlıyor.',
    _Mood.wavy =>
      _visitRate >= 0.6
          ? 'Coşkulu ama temposu dalgalı.'
          : 'Gayreti var, temposu dalgalı.',
    _Mood.visitor => 'Uygulamaya $_often uğruyor.',
  };

  String get _often => switch (_visitRate) {
    >= 0.8 => 'neredeyse her gün',
    >= 0.5 => 'haftanın çoğu günü',
    >= 0.25 => 'haftada birkaç gün',
    _ => 'arada bir',
  };

  List<String> unknownStory() {
    final why = i.daysKnown < 7
        ? 'Alışkanlık analizine yeni izin verdi. Hakkında cümle kuracak kadar '
              'gün geçmedi.'
        : 'Son haftalarda çok az iz bıraktı. Bu kadarından bir huy çıkarmak '
              'doğru olmaz.';
    const later =
        'Kayıtlar biriktikçe hangi saatlerde çalıştığını ve neye ilgi '
        'duyduğunu burada okuyabilirsin.';
    const meanwhile =
        'O zamana kadar en iyi kaynak kendisi. Kısa bir sohbet, her özetten '
        'fazlasını söyler.';
    return [why, later, meanwhile];
  }

  List<String> silentStory() {
    final since = switch (_silence) {
      >= 21 => 'Haftalardır',
      >= 14 => 'İki haftadır',
      _ => 'Bir haftadır',
    };
    const before =
        'Daha önce görevlerini düzenli işaretliyordu. Araya bir şey girmiş '
        'olabilir.';
    const reason =
        'Sebebini buradan bilemeyiz. Sınav, yol, hastalık ya da yalnızca '
        'yoğunluk olabilir.';
    return [
      '$since uygulamada izi yok.',
      if ((_ratePrev ?? 0) >= 0.5) before,
      reason,
      'Dönüşler çoğu zaman küçük bir selamla başlar.',
    ];
  }

  List<String> portrait() {
    const noProgram =
        'Görev programı kapalı ya da yeni başladı. Görev düzeni hakkında '
        'konuşmak için erken.';
    const noHomework =
        'Yakın zamanda verilmiş bir ödevi de yok. Bu yönünü henüz görmedik.';
    final homework = _homework();
    return [
      _rhythm(),
      if (rate case final r?) ...[
        _consistency(r),
        ?_prayer(),
        _reading(),
        ?homework,
      ] else ...[
        noProgram,
        homework ?? noHomework,
      ],
    ];
  }

  String _rhythm() {
    if (i.visitDays < 3) {
      return 'Giriş saatlerinden bir alışkanlık çıkaracak kadar kaydı yok.';
    }
    final (time, impression) = _slotWords(_slot);
    final sentence = switch (_slotShare) {
      >= 0.6 => '$impression; uygulamaya $_often, çoğu zaman $time giriyor.',
      >= 0.4 => 'Uygulamaya $_often uğruyor, en çok da $time.',
      _ =>
        'Uygulamaya $_often, günün farklı saatlerinde uğruyor. Belli bir '
            'saati yok gibi.',
    };
    return [
      sentence,
      if (_weekend)
        'Hafta içi daha sakin, asıl toparlanması hafta sonunda.'
      else if (_window >= 14 && i.visitDays >= 8 && i.weekendDays <= 1)
        'Ritmi hafta içine kurulu, hafta sonları daha az uğruyor.',
    ].join(' ');
  }

  String _consistency(double r) => [
    switch (r) {
      >= 0.8 =>
        'Görevlerini neredeyse her gün işaretliyor. İstikrar en belirgin '
            'huyu gibi.',
      >= 0.5 => 'Görevlerini çoğu gün işaretliyor, arada boş günleri oluyor.',
      >= 0.25 =>
        'Görevlerini haftada birkaç gün işaretliyor. Başlamak ona kolay, '
            'sürdürmek zor geliyor olabilir.',
      > 0 => 'Görevlerini arada bir işaretliyor.',
      _ =>
        'Bu aralar görev işaretlememiş. Yapıp yazmayı unutuyor da '
            'olabilir.',
    },
    ?switch (_trend) {
      _Trend.up => 'Önceki iki haftaya göre yükselişte.',
      _Trend.down => 'Önceki iki haftaya göre yavaşlamış.',
      _Trend.flat => 'Temposu önceki iki haftayla aynı çizgide.',
      null => null,
    },
  ].join(' ');

  /// Yalnız işaretlerden söz eder; işaretsiz vakit kılınmamış demek değildir.
  String? _prayer() {
    final marks = i.namaz;
    if (i.marked < 4 || marks.length != 5) return null;
    final high = marks.reduce(max);
    final low = marks.reduce(min);
    if (high == 0) return null;
    if (low >= i.possible * 0.8) {
      return 'Beş vakti de düzenli işaretliyor. Günü namaz vakitlerine göre '
          'kurulmuş gibi.';
    }
    String names(int count) => [
      for (final (n, c) in marks.indexed)
        if (c == count) _prayers[n],
    ].join(' ve ');
    final weak = marks.where((c) => c == low).length;
    if (high - low < 3 || weak > 2) {
      return 'Namaz işaretlerinde bir vakit ötekilerden belirgin biçimde '
          'ayrılmıyor.';
    }
    final strong = marks.where((c) => c == high).length <= 2
        ? 'Namaz işaretlerinde en düzenli yeri ${names(high)} tutuyor, '
        : 'Namaz işaretlerinde ötekilere göre ';
    return '$strong'
        '${names(low)} daha çok boş kalıyor. Boş kalması kılmadığı anlamına '
        'gelmez, yazmayı unutmuş olabilir.';
  }

  String _reading() {
    // Dönem uzunlukları farklı olabilir; günlük ortalama karşılaştırılır.
    double growth(TaskTrend t) =>
        (t.now / i.possible) / (t.prev / i.possiblePrev);
    final read = [
      for (final e in _readings.entries)
        if (i.tasks[e.key] case final t? when t.now > 0) (e.value, t),
    ];
    if (read.isEmpty) {
      return 'Okuma tarafı şimdilik sessiz. Sevdiği bir konudan başlamak '
          'kapıyı açabilir.';
    }
    if (_ratePrev != null) {
      final growing =
          read.where((r) => r.$2.prev > 0 && growth(r.$2) >= 1.3).toList()
            ..sort((a, b) => growth(b.$2).compareTo(growth(a.$2)));
      if (growing.firstOrNull case (final title, _)) {
        return '$title okuması büyüyor. İlgisi bu aralar oraya yönelmiş gibi.';
      }
      if (read.where((r) => r.$2.prev == 0).firstOrNull case (final title, _)) {
        return 'Bu aralar $title okumasına ısınıyor.';
      }
    }
    final (title, most) = read.reduce((a, b) => b.$2.days > a.$2.days ? b : a);
    return most.days >= 3
        ? 'Okumada en sık döndüğü yer $title.'
        : 'Okumaya arada bir uğruyor, bu aralar $title ile.';
  }

  String? _homework() => switch (i) {
    StudentInsight(homeworkGiven: 0) => null,
    _ when _homeworkPiles =>
      'Ödevlerinin günü çoğu zaman geçiyor. Daha kısa parçalar ve erken bir '
          'hatırlatma işini kolaylaştırabilir.',
    StudentInsight(homeworkLate: > 0, homeworkDone: > 0) =>
      'Ödevlerini getiriyor, arada gün kaçırdığı oluyor.',
    StudentInsight(homeworkLate: > 0) => 'Günü geçmiş bir ödevi bekliyor.',
    StudentInsight(homeworkDone: > 0) =>
      'Getirdiği ödevleri gününde getiriyor. Söz verince tutan biri '
          'izlenimi bırakıyor.',
    _ => 'Verilen ödevler henüz bekliyor, günü geçen yok.',
  };

  String suggestion(_Mood mood) => switch (mood) {
    _Mood.unknown =>
      'Tanışmaya vakit ayır. Hangi saatlerde rahat çalıştığını ve ne '
          'okumayı sevdiğini sor.',
    _Mood.silent =>
      'Kısa bir mesaj yaz ya da ara. Dersi sormadan önce hâlini sor.',
    _Mood.falling =>
      'Ona on dakika ayır. Neyin zorlaştığını dinle, hedefi birlikte '
          'küçültün.',
    _Mood.browsing =>
      'İşaretlemeyi bir kez yan yana yapın. Günün hangi saatine yakıştığını '
          'kendisi seçsin.',
    _Mood.homework =>
      'Bir sonraki ödevi küçük parçalara böl, son gününü birlikte seçin.',
    _Mood.rising =>
      'İlerlemesini fark ettiğini söyle. Okuduğundan kısa bir bölümü '
          'arkadaşlarına anlatmasını iste.',
    _Mood.steady =>
      'Ona sorumluluk ver. Yeni bir talebeye eşlik edebilir ya da derste '
          'kısa bir bölüm anlatabilir.',
    _Mood.weekend =>
      'Hafta içine tek bir küçük iş koy. Uzun ödevleri hafta sonuna bırak.',
    _Mood.slow || _Mood.wavy =>
      _slotShare >= 0.4
          ? 'Tek bir küçük hedef verin ve onu en çok uğradığı zamana koyun: '
                '${_slotWords(_slot).$1}.'
          : 'Tek bir küçük hedef verin ve ona sabit bir saat seçin.',
    _Mood.visitor =>
      'Küçük bir ödevle başla. Nasıl çalıştığını en iyi o gösterir.',
  };
}
