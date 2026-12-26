/// Sıraya dizilecek adımlar; [steps] doğru sıradadır.
class OrderSet {
  /// Dizi.
  const OrderSet(this.title, this.steps, this.note);

  /// Ne sıralanacak.
  final String title;

  /// Doğru sıradaki adımlar; hepsi farklıdır.
  final List<String> steps;

  /// Dizi bitince okunan kısa bilgi.
  final String note;
}

/// Sıraya diz oyununun dizileri.
const orderSets = <OrderSet>[
  OrderSet(
    'Abdestin alınışı',
    [
      'Niyet edip besmele çekmek',
      'Elleri bileklere kadar yıkamak',
      'Ağza su vermek',
      'Burna su vermek',
      'Yüzü yıkamak',
      'Kolları dirseklerle birlikte yıkamak',
      'Başı meshetmek',
      'Ayakları topuklarla birlikte yıkamak',
    ],
    'Hanefi mezhebinde bu sırayı gözetmek sünnettir, Şafii mezhebinde farzdır. '
        'Başın ardından kulaklar ve boyun da meshedilir.',
  ),
  OrderSet(
    'Namazın ilk rekâtı',
    [
      'İftitah tekbiri almak',
      'Sübhâneke okumak',
      'Fâtiha okumak',
      'Bir sure ya da birkaç ayet okumak',
      'Rükûya eğilmek',
      'Rükûdan doğrulmak',
      'İki secde yapmak',
    ],
    'Bu sıra Hanefi mezhebine göredir. İkinci rekâta kalkınca Sübhâneke '
        'okunmaz, besmele ve Fâtiha ile başlanır.',
  ),
  OrderSet('Son oturuşta okunanlar', [
    'Ettehiyyâtü',
    'Allâhümme salli',
    'Allâhümme bârik',
    'Rabbenâ duaları',
    'Sağa selam',
    'Sola selam',
  ], 'Selam önce sağa, sonra sola verilir ve namaz tamamlanır.'),
  OrderSet('Günün namaz vakitleri', [
    'Sabah',
    'Öğle',
    'İkindi',
    'Akşam',
    'Yatsı',
  ], 'Sabah imsakla, akşam ise güneşin batmasıyla girer.'),
  OrderSet('Cuma namazı', [
    'Dört rekât ilk sünnet',
    'Minberin önünde okunan iç ezan',
    'Hutbe',
    'İki rekât farz',
    'Dört rekât son sünnet',
  ], 'Bu sıra Hanefi mezhebine göredir. Hutbe okunurken sessizce dinlenir.'),
  OrderSet(
    'Cenaze namazı',
    [
      'Niyet edip ilk tekbiri almak',
      'Sübhâneke okumak',
      'Salli ve Bârik okumak',
      'Cenaze duasını okumak',
      'Selam vermek',
    ],
    'Hanefi mezhebine göre her okuyuştan sonra yeni bir tekbir alınır; toplam '
        'dört tekbir vardır, rükû ve secde yoktur.',
  ),
  OrderSet('Bir Ramazan günü', [
    'Sahur yemeği',
    'İmsak vakti ve orucun başlaması',
    'Öğle namazı',
    'Akşam ezanıyla iftar',
    'Yatsı namazı',
    'Teravih namazı',
  ], 'Vitir namazı da Ramazan’da teravihin ardından cemaatle kılınır.'),
  OrderSet('Umrenin adımları', [
    'İhrama girmek',
    'Mekke’ye varmak',
    'Kâbe’yi tavaf etmek',
    'Tavaf namazı kılmak',
    'Safa ile Merve arasında sa’y yapmak',
    'Tıraş olup ihramdan çıkmak',
  ], 'İhrama, mîkat denilen sınırlar geçilmeden girilir.'),
  OrderSet(
    'Haccın adımları',
    [
      'İhrama girmek',
      'Arafat’ta vakfe yapmak',
      'Müzdelife’de vakfe yapmak',
      'Büyük şeytana taş atmak',
      'Kurban kesmek',
      'Tıraş olup ihramdan çıkmak',
    ],
    'Bu sıra Hanefi mezhebine göredir. Kurban, temettu ve kıran haccı '
        'yapanlar içindir. Haccın farzlarından ziyaret tavafı da bayram '
        'günlerinde yapılır.',
  ),
  OrderSet('Mekke yılları', [
    'Peygamberimizin doğumu',
    'Hz. Hatice ile evlenmesi',
    'İlk vahyin gelmesi',
    'Habeşistan’a hicret',
    'Hüzün yılı',
    'Medine’ye hicret',
  ], 'Peygamberimiz 571’de doğdu, ilk vahiy 610’da geldi, hicret 622’de oldu.'),
  OrderSet(
    'Medine yılları',
    [
      'Mescid-i Nebevî’nin yapılması',
      'Bedir Savaşı',
      'Uhud Savaşı',
      'Hendek Savaşı',
      'Hudeybiye Antlaşması',
      'Mekke’nin fethi',
      'Veda haccı',
    ],
    'Bedir 624, Uhud 625, Hendek 627, Hudeybiye 628, fetih 630, veda haccı '
        '632 yılındadır.',
  ),
  OrderSet(
    'Dört halife',
    ['Hz. Ebu Bekir', 'Hz. Ömer', 'Hz. Osman', 'Hz. Ali'],
    'Dördü birlikte Hulefâ-yi Râşidîn, yani doğru yolda olan halifeler diye '
        'anılır.',
  ),
  OrderSet(
    'Peygamberler',
    [
      'Hz. Âdem',
      'Hz. Nuh',
      'Hz. İbrahim',
      'Hz. Musa',
      'Hz. Davud',
      'Hz. İsa',
      'Hz. Muhammed',
    ],
    'Aralarında başka peygamberler de gelmiştir; burada yaşadıkları sıraya '
        'göre yedisi var.',
  ),
  OrderSet('Dört büyük kitap', [
    'Tevrat',
    'Zebur',
    'İncil',
    'Kur’an-ı Kerim',
  ], 'Sırasıyla Hz. Musa, Hz. Davud, Hz. İsa ve Hz. Muhammed’e indirildi.'),
  OrderSet('Üç ayların mübarek geceleri', [
    'Regaip Kandili',
    'Miraç Kandili',
    'Berat Kandili',
    'Kadir Gecesi',
  ], 'İlk ikisi Recep, Berat Şaban, Kadir Gecesi ise Ramazan ayındadır.'),
  OrderSet('Hicri yılın ilk yarısı', [
    'Muharrem',
    'Safer',
    'Rebiülevvel',
    'Rebiülahir',
    'Cemaziyelevvel',
    'Cemaziyelahir',
  ], 'Peygamberimiz Rebiülevvel ayında doğdu; Mevlit Kandili bu aydadır.'),
  OrderSet(
    'Hicri yılın ikinci yarısı',
    ['Recep', 'Şaban', 'Ramazan', 'Şevval', 'Zilkade', 'Zilhicce'],
    'İlk üçü üç aylardır. Ramazan Bayramı Şevval’de, Kurban Bayramı '
        'Zilhicce’dedir.',
  ),
  OrderSet('Fîl suresinden Nasr suresine', [
    'Fîl',
    'Kureyş',
    'Mâûn',
    'Kevser',
    'Kâfirûn',
    'Nasr',
  ], 'Mushaf’taki sıradır; Fîl 105., Nasr 110. suredir.'),
  OrderSet('Kur’an’ın son beş suresi', [
    'Nasr',
    'Tebbet',
    'İhlâs',
    'Felak',
    'Nâs',
  ], 'Mushaf’taki sıradır; Kur’an 114. sure olan Nâs ile tamamlanır.'),
];
