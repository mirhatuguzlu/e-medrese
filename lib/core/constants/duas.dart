// Dua metinleri tek parça kalsın; bölünürse karşılaştırması zorlaşır.
// ignore_for_file: lines_longer_than_80_chars

/// Namazda okunan sureler ve kısa dualar.
///
/// Ayetler Tanzil.net'ten değiştirilmeden alındı; dualar hadis
/// kaynaklarından ([Dua.source]). Anlamlar bir mealden alınmadı, kısaca
/// kendi cümlelerimizle yazıldı.
library;

/// Bir sure ya da dua.
final class Dua {
  /// Dua.
  const Dua({
    required this.id,
    required this.title,
    required this.when,
    required this.arabic,
    required this.reading,
    required this.meaning,
    required this.source,
  });

  /// Ezber kaydında duran kimlik.
  final String id;

  /// Ad.
  final String title;

  /// Ne zaman okunur.
  final String when;

  /// Harekeli Arapça metin; her öğe bir ayet ya da cümle.
  final List<String> arabic;

  /// Türkçe harflerle okunuş.
  final String reading;

  /// Kısaca anlamı.
  final String meaning;

  /// Metnin kaynağı.
  final String source;
}

/// Bütün dualar ve sureler, namazdaki sıraya yakın.
const duas = [
  Dua(
    id: 'subhaneke',
    title: 'Sübhaneke',
    when: 'Namazın başında, ilk tekbirden sonra',
    arabic: [
      'سُبْحَانَكَ اللَّهُمَّ وَبِحَمْدِكَ وَتَبَارَكَ اسْمُكَ وَتَعَالَى جَدُّكَ وَلَا إِلَهَ غَيْرُكَ',
    ],
    reading:
        'Sübhânekellâhümme ve bihamdik, ve tebârakesmük, ve teâlâ ceddük, ve lâ ilâhe ğayrük.',
    meaning:
        'Allah’ım, seni her eksiklikten uzak bilir, sana hamd ederim. Adın mübarek, şanın yücedir. Senden başka ilah yoktur.',
    source: 'Tirmizi, hadis no 242',
  ),
  Dua(
    id: 'fatiha',
    title: 'Fatiha suresi',
    when: 'Namazın her rekâtında',
    arabic: [
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
      'الرَّحْمَٰنِ الرَّحِيمِ',
      'مَالِكِ يَوْمِ الدِّينِ',
      'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ',
      'اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ',
      'صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ',
    ],
    reading:
        'Bismillâhirrahmânirrahîm. Elhamdü lillâhi rabbil âlemîn. Errahmânirrahîm. Mâliki yevmiddîn. İyyâke na’büdü ve iyyâke nesteîn. İhdinessırâtal müstekîm. Sırâtallezîne en’amte aleyhim, ğayril mağdûbi aleyhim ve leddâllîn.',
    meaning:
        'Her övgü, bütün varlıkları yetiştirip yöneten Allah’a aittir. O’nun merhameti sonsuzdur, hesap gününün sahibi O’dur. Yalnız O’na kulluk eder, yardımı yalnız O’ndan isteriz. O’ndan bizi dosdoğru yola, nimet verdiği kimselerin yoluna iletmesini dileriz; gazaba uğrayanların ve yolunu şaşıranların yoluna değil.',
    source: 'Kur’an-ı Kerim, 1. sure. Metin: Tanzil.net',
  ),
  Dua(
    id: 'ettehiyyatu',
    title: 'Ettehiyyatü',
    when: 'Namazın oturuşlarında',
    arabic: [
      'التَّحِيَّاتُ لِلَّهِ، وَالصَّلَوَاتُ وَالطَّيِّبَاتُ، السَّلَامُ عَلَيْكَ أَيُّهَا النَّبِيُّ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ، السَّلَامُ عَلَيْنَا وَعَلَى عِبَادِ اللَّهِ الصَّالِحِينَ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ، وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ',
    ],
    reading:
        'Ettehiyyâtü lillâhi vessalevâtü vettayyibât. Esselâmü aleyke eyyühennebiyyü ve rahmetullâhi ve berakâtüh. Esselâmü aleynâ ve alâ ibâdillâhissâlihîn. Eşhedü en lâ ilâhe illallâh ve eşhedü enne Muhammeden abdühû ve rasûlüh.',
    meaning:
        'Dille, bedenle ve malla yapılan bütün ibadetler Allah içindir. Ey Peygamber, selam, Allah’ın rahmeti ve bereketi senin üzerine olsun. Selam bizim ve Allah’ın iyi kullarının üzerine de olsun. Allah’tan başka ilah olmadığına, Muhammed’in O’nun kulu ve elçisi olduğuna şahitlik ederim.',
    source: 'Buhari, hadis no 831',
  ),
  Dua(
    id: 'salli',
    title: 'Allahümme salli',
    when: 'Son oturuşta, Ettehiyyatü’den sonra',
    arabic: [
      'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ، وَعَلَى آلِ مُحَمَّدٍ، كَمَا صَلَّيْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ',
    ],
    reading:
        'Allâhümme salli alâ Muhammedin ve alâ âli Muhammed. Kemâ salleyte alâ İbrâhîme ve alâ âli İbrâhîm. İnneke hamîdün mecîd.',
    meaning:
        'Allah’ım, İbrahim’e ve ailesine rahmet ettiğin gibi Muhammed’e ve ailesine de rahmet et. Övülmeye layık olan, şanı yüce olan sensin.',
    source: 'Buhari, hadis no 3370',
  ),
  Dua(
    id: 'barik',
    title: 'Allahümme barik',
    when: 'Son oturuşta, Allahümme salli’den sonra',
    arabic: [
      'اللَّهُمَّ بَارِكْ عَلَى مُحَمَّدٍ، وَعَلَى آلِ مُحَمَّدٍ، كَمَا بَارَكْتَ عَلَى إِبْرَاهِيمَ، وَعَلَى آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ',
    ],
    reading:
        'Allâhümme bârik alâ Muhammedin ve alâ âli Muhammed. Kemâ bârekte alâ İbrâhîme ve alâ âli İbrâhîm. İnneke hamîdün mecîd.',
    meaning:
        'Allah’ım, İbrahim’e ve ailesine bereket verdiğin gibi Muhammed’e ve ailesine de bereket ver. Övülmeye layık olan, şanı yüce olan sensin.',
    source: 'Buhari, hadis no 3370',
  ),
  Dua(
    id: 'rabbena-atina',
    title: 'Rabbena atina',
    when: 'Son oturuşta, salavatlardan sonra',
    arabic: [
      'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
    ],
    reading:
        'Rabbenâ âtinâ fiddünyâ haseneten ve fil âhirati haseneten ve kınâ azâbennâr.',
    meaning:
        'Rabbimiz, bize dünyada da ahirette de iyilik ver ve bizi ateşin azabından koru.',
    source: 'Kur’an-ı Kerim, Bakara 201. Metin: Tanzil.net',
  ),
  Dua(
    id: 'rabbenagfirli',
    title: 'Rabbenağfirli',
    when: 'Son oturuşta, selamdan önce',
    arabic: [
      'رَبَّنَا اغْفِرْ لِي وَلِوَالِدَيَّ وَلِلْمُؤْمِنِينَ يَوْمَ يَقُومُ الْحِسَابُ',
    ],
    reading:
        'Rabbenağfirlî ve li vâlideyye ve lil mü’minîne yevme yekûmül hisâb.',
    meaning:
        'Rabbimiz, hesabın görüleceği gün beni, annemi, babamı ve bütün inananları bağışla.',
    source: 'Kur’an-ı Kerim, İbrahim 41. Metin: Tanzil.net',
  ),
  Dua(
    id: 'kunut1',
    title: 'Kunut duası 1',
    when: 'Vitir namazının üçüncü rekâtında',
    arabic: [
      'اللَّهُمَّ إِنَّا نَسْتَعِينُكَ وَنَسْتَغْفِرُكَ وَنَسْتَهْدِيكَ وَنُؤْمِنُ بِكَ وَنَتُوبُ إِلَيْكَ وَنَتَوَكَّلُ عَلَيْكَ وَنُثْنِي عَلَيْكَ الْخَيْرَ كُلَّهُ نَشْكُرُكَ وَلَا نَكْفُرُكَ وَنَخْلَعُ وَنَتْرُكُ مَنْ يَفْجُرُكَ',
    ],
    reading:
        'Allâhümme innâ nesteînüke ve nestağfirüke ve nestehdîk. Ve nü’minü bike ve netûbü ileyk. Ve netevekkelü aleyke ve nüsnî aleykel hayra küllehû neşkürüke ve lâ nekfürük. Ve nahleu ve netrükü men yefcürük.',
    meaning:
        'Allah’ım, yardımı, bağışlanmayı ve doğru yolu senden isteriz. Sana inanır, sana yönelir, sana güveniriz. Bütün iyilikler için seni över, şükrederiz; nimetini inkâr etmeyiz. Sana isyan edenin yolundan ayrılırız.',
    source: 'Hanefi mezhebinde okunan yaygın metin',
  ),
  Dua(
    id: 'kunut2',
    title: 'Kunut duası 2',
    when: 'Vitirde, birinci kunuttan sonra',
    arabic: [
      'اللَّهُمَّ إِيَّاكَ نَعْبُدُ وَلَكَ نُصَلِّي وَنَسْجُدُ وَإِلَيْكَ نَسْعَى وَنَحْفِدُ نَرْجُو رَحْمَتَكَ وَنَخْشَى عَذَابَكَ إِنَّ عَذَابَكَ بِالْكُفَّارِ مُلْحِقٌ',
    ],
    reading:
        'Allâhümme iyyâke na’büdü ve leke nüsallî ve nescüdü ve ileyke nes’â ve nahfid. Nercû rahmeteke ve nahşâ azâbek. İnne azâbeke bil küffâri mülhık.',
    meaning:
        'Allah’ım, yalnız sana kulluk eder, senin için namaz kılar ve secde ederiz. Sana koşar, sana yaklaşmaya çalışırız. Rahmetini umar, azabından çekiniriz. Azabın inkâr edenlere ulaşır.',
    source: 'Hanefi mezhebinde okunan yaygın metin',
  ),
  Dua(
    id: 'ayetel-kursi',
    title: 'Ayetel Kürsi',
    when: 'Namazdan sonra ve yatarken',
    arabic: [
      'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ',
    ],
    reading:
        'Allâhü lâ ilâhe illâ hüvel hayyül kayyûm. Lâ te’huzühû sinetün ve lâ nevm. Lehû mâ fissemâvâti ve mâ fil ard. Men zellezî yeşfeu indehû illâ bi iznih. Ya’lemü mâ beyne eydîhim ve mâ halfehüm. Ve lâ yühîtûne bi şey’in min ilmihî illâ bimâ şâ’. Vesia kürsiyyühüssemâvâti vel ard. Ve lâ yeûdühû hıfzuhümâ ve hüvel aliyyül azîm.',
    meaning:
        'Allah’tan başka ilah yoktur. O hep diridir, her şey varlığını O’nunla sürdürür. O’nu ne uyuklama ne uyku tutar. Göklerde ve yerde ne varsa O’nundur. İzni olmadan kimse O’nun katında aracılık edemez. Kullarının geçmişini de geleceğini de bilir; kimse O’nun bilgisinden, O’nun dilediğinden fazlasını kavrayamaz. Kürsüsü (hükümranlığı) gökleri ve yeri kaplar, bunları korumak O’na ağır gelmez. O pek yüce, pek büyüktür.',
    source: 'Kur’an-ı Kerim, Bakara 255. Metin: Tanzil.net',
  ),
  Dua(
    id: 'fil',
    title: 'Fil suresi',
    when: 'Namazda, Fatiha’dan sonra',
    arabic: [
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'أَلَمْ تَرَ كَيْفَ فَعَلَ رَبُّكَ بِأَصْحَابِ الْفِيلِ',
      'أَلَمْ يَجْعَلْ كَيْدَهُمْ فِي تَضْلِيلٍ',
      'وَأَرْسَلَ عَلَيْهِمْ طَيْرًا أَبَابِيلَ',
      'تَرْمِيهِمْ بِحِجَارَةٍ مِنْ سِجِّيلٍ',
      'فَجَعَلَهُمْ كَعَصْفٍ مَأْكُولٍ',
    ],
    reading:
        'Bismillâhirrahmânirrahîm. Elem tera keyfe feale rabbüke bi ashâbil fîl. Elem yec’al keydehüm fî tadlîl. Ve ersele aleyhim tayran ebâbîl. Termîhim bi hıcâratin min siccîl. Fe cealehüm ke asfin me’kûl.',
    meaning:
        'Kâbe’yi yıkmaya gelen fil ordusunun sonunu anlatır: Allah planlarını boşa çıkardı, üzerlerine sürü sürü kuşlar gönderdi. Kuşlar onlara pişmiş çamurdan taşlar attı; ordu, yenmiş ekin yaprağı gibi dağıldı.',
    source: 'Kur’an-ı Kerim, 105. sure. Metin: Tanzil.net',
  ),
  Dua(
    id: 'kureys',
    title: 'Kureyş suresi',
    when: 'Namazda, Fatiha’dan sonra',
    arabic: [
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'لِإِيلَافِ قُرَيْشٍ',
      'إِيلَافِهِمْ رِحْلَةَ الشِّتَاءِ وَالصَّيْفِ',
      'فَلْيَعْبُدُوا رَبَّ هَٰذَا الْبَيْتِ',
      'الَّذِي أَطْعَمَهُمْ مِنْ جُوعٍ وَآمَنَهُمْ مِنْ خَوْفٍ',
    ],
    reading:
        'Bismillâhirrahmânirrahîm. Li îlâfi kurayş. Îlâfihim rıhleteşşitâi vessayf. Felya’büdû rabbe hâzel beyt. Ellezî at’amehüm min cûin ve âmenehüm min havf.',
    meaning:
        'Kureyş’e kışın ve yazın güven içinde yolculuk etme alışkanlığı verilmişti. Öyleyse kendilerini açken doyuran, korkudan emin kılan bu evin, Kâbe’nin Rabbine kulluk etsinler.',
    source: 'Kur’an-ı Kerim, 106. sure. Metin: Tanzil.net',
  ),
  Dua(
    id: 'maun',
    title: 'Maun suresi',
    when: 'Namazda, Fatiha’dan sonra',
    arabic: [
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'أَرَأَيْتَ الَّذِي يُكَذِّبُ بِالدِّينِ',
      'فَذَٰلِكَ الَّذِي يَدُعُّ الْيَتِيمَ',
      'وَلَا يَحُضُّ عَلَىٰ طَعَامِ الْمِسْكِينِ',
      'فَوَيْلٌ لِلْمُصَلِّينَ',
      'الَّذِينَ هُمْ عَنْ صَلَاتِهِمْ سَاهُونَ',
      'الَّذِينَ هُمْ يُرَاءُونَ',
      'وَيَمْنَعُونَ الْمَاعُونَ',
    ],
    reading:
        'Bismillâhirrahmânirrahîm. Era’eytellezî yükezzibü biddîn. Fe zâlikellezî yedu’ul yetîm. Ve lâ yehuddu alâ taâmil miskîn. Fe veylün lil musallîn. Ellezîne hüm an salâtihim sâhûn. Ellezîne hüm yürâûn. Ve yemneûnel mâûn.',
    meaning:
        'Hesap gününü yalanlayan kimse yetimi iter, yoksulu doyurmaya özendirmez. Namazını önemsemeden, gösteriş için kılanlara ve küçücük bir yardımı bile esirgeyenlere yazık.',
    source: 'Kur’an-ı Kerim, 107. sure. Metin: Tanzil.net',
  ),
  Dua(
    id: 'kevser',
    title: 'Kevser suresi',
    when: 'Namazda, Fatiha’dan sonra',
    arabic: [
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'إِنَّا أَعْطَيْنَاكَ الْكَوْثَرَ',
      'فَصَلِّ لِرَبِّكَ وَانْحَرْ',
      'إِنَّ شَانِئَكَ هُوَ الْأَبْتَرُ',
    ],
    reading:
        'Bismillâhirrahmânirrahîm. İnnâ a’taynâkel kevser. Fe salli li rabbike venhar. İnne şânieke hüvel ebter.',
    meaning:
        'Allah, Peygamberimize bol nimet, Kevser’i verdiğini bildirir ve ondan Rabbi için namaz kılıp kurban kesmesini ister. Asıl sonu kesik olan, ona kin besleyendir.',
    source: 'Kur’an-ı Kerim, 108. sure. Metin: Tanzil.net',
  ),
  Dua(
    id: 'kafirun',
    title: 'Kafirun suresi',
    when: 'Namazda, Fatiha’dan sonra',
    arabic: [
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'قُلْ يَا أَيُّهَا الْكَافِرُونَ',
      'لَا أَعْبُدُ مَا تَعْبُدُونَ',
      'وَلَا أَنْتُمْ عَابِدُونَ مَا أَعْبُدُ',
      'وَلَا أَنَا عَابِدٌ مَا عَبَدْتُمْ',
      'وَلَا أَنْتُمْ عَابِدُونَ مَا أَعْبُدُ',
      'لَكُمْ دِينُكُمْ وَلِيَ دِينِ',
    ],
    reading:
        'Bismillâhirrahmânirrahîm. Kul yâ eyyühel kâfirûn. Lâ a’büdü mâ ta’büdûn. Ve lâ entüm âbidûne mâ a’büd. Ve lâ ene âbidün mâ abedtüm. Ve lâ entüm âbidûne mâ a’büd. Leküm dînüküm ve liye dîn.',
    meaning:
        'Peygamberimizden inkâr edenlere şunu söylemesi istenir: Ben sizin taptıklarınıza tapmam, siz de benim kulluk ettiğime kulluk etmiyorsunuz. Sizin dininiz size, benim dinim bana.',
    source: 'Kur’an-ı Kerim, 109. sure. Metin: Tanzil.net',
  ),
  Dua(
    id: 'nasr',
    title: 'Nasr suresi',
    when: 'Namazda, Fatiha’dan sonra',
    arabic: [
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'إِذَا جَاءَ نَصْرُ اللَّهِ وَالْفَتْحُ',
      'وَرَأَيْتَ النَّاسَ يَدْخُلُونَ فِي دِينِ اللَّهِ أَفْوَاجًا',
      'فَسَبِّحْ بِحَمْدِ رَبِّكَ وَاسْتَغْفِرْهُ ۚ إِنَّهُ كَانَ تَوَّابًا',
    ],
    reading:
        'Bismillâhirrahmânirrahîm. İzâ câe nasrullâhi vel feth. Ve raeytennâse yedhulûne fî dînillâhi efvâcâ. Fe sebbih bi hamdi rabbike vestağfirh. İnnehû kâne tevvâbâ.',
    meaning:
        'Allah’ın yardımı ve fetih geldiğinde, insanların topluca O’nun dinine girdiğini gördüğünde Rabbini hamd ile an, O’ndan bağışlanma dile. O, tövbeleri çok kabul edendir.',
    source: 'Kur’an-ı Kerim, 110. sure. Metin: Tanzil.net',
  ),
  Dua(
    id: 'tebbet',
    title: 'Tebbet suresi',
    when: 'Namazda, Fatiha’dan sonra',
    arabic: [
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'تَبَّتْ يَدَا أَبِي لَهَبٍ وَتَبَّ',
      'مَا أَغْنَىٰ عَنْهُ مَالُهُ وَمَا كَسَبَ',
      'سَيَصْلَىٰ نَارًا ذَاتَ لَهَبٍ',
      'وَامْرَأَتُهُ حَمَّالَةَ الْحَطَبِ',
      'فِي جِيدِهَا حَبْلٌ مِنْ مَسَدٍ',
    ],
    reading:
        'Bismillâhirrahmânirrahîm. Tebbet yedâ ebî lehebin ve tebb. Mâ ağnâ anhü mâlühû ve mâ keseb. Seyaslâ nâran zâte leheb. Vemraetühû hammâletel hatab. Fî cîdihâ hablün min mesed.',
    meaning:
        'Peygamberimize düşmanlık eden Ebu Leheb’in sonunu bildirir: Uğraşı boşa çıktı, kendisi de helak oldu. Malı da kazandıkları da ona fayda vermedi, alevli ateşe girecektir. Boynunda bükülmüş bir iple odun taşıyan karısı da onunla olacaktır.',
    source: 'Kur’an-ı Kerim, 111. sure. Metin: Tanzil.net',
  ),
  Dua(
    id: 'ihlas',
    title: 'İhlas suresi',
    when: 'Namazda ve her fırsatta',
    arabic: [
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'قُلْ هُوَ اللَّهُ أَحَدٌ',
      'اللَّهُ الصَّمَدُ',
      'لَمْ يَلِدْ وَلَمْ يُولَدْ',
      'وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ',
    ],
    reading:
        'Bismillâhirrahmânirrahîm. Kul hüvallâhü ehad. Allâhüssamed. Lem yelid ve lem yûled. Ve lem yekün lehû küfüven ehad.',
    meaning:
        'Allah tektir. O hiçbir şeye muhtaç değildir, her şey O’na muhtaçtır. Doğurmamış, doğurulmamıştır. Hiçbir şey O’nun dengi olamaz.',
    source: 'Kur’an-ı Kerim, 112. sure. Metin: Tanzil.net',
  ),
  Dua(
    id: 'felak',
    title: 'Felak suresi',
    when: 'Namazda, sabah, akşam ve yatarken',
    arabic: [
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ',
      'مِنْ شَرِّ مَا خَلَقَ',
      'وَمِنْ شَرِّ غَاسِقٍ إِذَا وَقَبَ',
      'وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ',
      'وَمِنْ شَرِّ حَاسِدٍ إِذَا حَسَدَ',
    ],
    reading:
        'Bismillâhirrahmânirrahîm. Kul eûzü bi rabbil felak. Min şerri mâ halak. Ve min şerri ğâsikın izâ vekab. Ve min şerrinneffâsâti fil ukad. Ve min şerri hâsidin izâ hased.',
    meaning:
        'Sabahın Rabbine sığınmayı öğretir: yarattıklarının kötülüğünden, çöken karanlığın kötülüğünden, düğümlere üfleyenlerin ve kıskanan kimsenin kötülüğünden.',
    source: 'Kur’an-ı Kerim, 113. sure. Metin: Tanzil.net',
  ),
  Dua(
    id: 'nas',
    title: 'Nas suresi',
    when: 'Namazda, sabah, akşam ve yatarken',
    arabic: [
      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
      'قُلْ أَعُوذُ بِرَبِّ النَّاسِ',
      'مَلِكِ النَّاسِ',
      'إِلَٰهِ النَّاسِ',
      'مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ',
      'الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ',
      'مِنَ الْجِنَّةِ وَالنَّاسِ',
    ],
    reading:
        'Bismillâhirrahmânirrahîm. Kul eûzü bi rabbinnâs. Melikinnâs. İlâhinnâs. Min şerril vesvâsil hannâs. Ellezî yüvesvisü fî sudûrinnâs. Minel cinneti vennâs.',
    meaning:
        'İnsanların Rabbine, hükümdarına ve ilahına sığınmayı öğretir: cinlerden ya da insanlardan olsun, kalplere sinsice kötü düşünce fısıldayanın kötülüğünden.',
    source: 'Kur’an-ı Kerim, 114. sure. Metin: Tanzil.net',
  ),
  Dua(
    id: 'amentu',
    title: 'Amentü',
    when: 'İman esaslarını hatırlamak için',
    arabic: [
      'آمَنْتُ بِاللَّهِ وَمَلَائِكَتِهِ وَكُتُبِهِ وَرُسُلِهِ وَالْيَوْمِ الْآخِرِ وَبِالْقَدَرِ خَيْرِهِ وَشَرِّهِ مِنَ اللَّهِ تَعَالَى وَالْبَعْثُ بَعْدَ الْمَوْتِ حَقٌّ أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ',
    ],
    reading:
        'Âmentü billâhi ve melâiketihî ve kütübihî ve rusülihî vel yevmil âhiri ve bil kaderi hayrihî ve şerrihî minallâhi teâlâ vel ba’sü ba’del mevti hakkun. Eşhedü en lâ ilâhe illallâh ve eşhedü enne Muhammeden abdühû ve rasûlüh.',
    meaning:
        'Allah’a, meleklerine, kitaplarına, peygamberlerine, ahiret gününe ve kadere, hayrın da şerrin de Allah’ın yaratmasıyla olduğuna inandım. Öldükten sonra dirilmek gerçektir. Allah’tan başka ilah olmadığına, Muhammed’in O’nun kulu ve elçisi olduğuna şahitlik ederim.',
    source: 'İman esaslarını toplayan yaygın metin; ayet değildir',
  ),
  Dua(
    id: 'yemek',
    title: 'Yemek duası',
    when: 'Yemekten sonra',
    arabic: [
      'الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنَا وَسَقَانَا وَجَعَلَنَا مُسْلِمِينَ',
    ],
    reading: 'Elhamdü lillâhillezî at’amenâ ve sekânâ ve cealenâ müslimîn.',
    meaning: 'Bizi yediren, içiren ve Müslüman kılan Allah’a hamd olsun.',
    source: 'Ebu Davud, hadis no 3850',
  ),
  Dua(
    id: 'uyku',
    title: 'Uyku duası',
    when: 'Yatağa girince',
    arabic: ['بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا'],
    reading: 'Bismikellâhümme emûtü ve ahyâ.',
    meaning:
        'Allah’ım, senin adınla ölür, senin adınla dirilirim (uyur ve uyanırım).',
    source: 'Buhari, hadis no 6324',
  ),
  Dua(
    id: 'uyanma',
    title: 'Uyanınca',
    when: 'Sabah uyanınca',
    arabic: [
      'الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا، وَإِلَيْهِ النُّشُورُ',
    ],
    reading: 'Elhamdü lillâhillezî ahyânâ ba’de mâ emâtenâ ve ileyhinnüşûr.',
    meaning:
        'Bizi uykudan sonra yeniden hayata döndüren Allah’a hamd olsun. Ölümden sonra dirilip dönüş de O’nadır.',
    source: 'Buhari, hadis no 6324',
  ),
  Dua(
    id: 'evden-cikis',
    title: 'Evden çıkış duası',
    when: 'Evden çıkarken',
    arabic: [
      'بِسْمِ اللَّهِ تَوَكَّلْتُ عَلَى اللَّهِ لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
    ],
    reading:
        'Bismillâhi tevekkeltü alallâh, lâ havle ve lâ kuvvete illâ billâh.',
    meaning:
        'Allah’ın adıyla çıkıyor, Allah’a güveniyorum. Güç ve kuvvet ancak Allah’tandır.',
    source: 'Ebu Davud, hadis no 5095',
  ),
];
