# Meydan 1. paket: Oda, Canlı yarışma, Son kandil, Casus

Hedef sürüm: 3.2.0+41. Durum: onay bekliyor.

İşaretler: **[S]** kullanıcının kararı, **[Ö]** benim önerim, değiştirilebilir.

## 1. Neden

Öğrenciler oyunları bugün tek başına oynuyor. Meydan'da medrese derste birlikte oynar: hoca başlatır, herkes kendi telefonundan kodla girer, hoca oyun sürerken öğrencileri izler. [S]

His: modern oyunların hızı, gerilimi ve gösterişi, medrese arkadaşlarıyla. Çocuk oyunu değil, genç oyunu. [S]

**Hedefler**
- Kodla girip oyuna başlamak bir dakikayı geçmez.
- Bir telefonun, hocanınki dahil, kopması oyunu durdurmaz.
- Geride kalan öğrenci sınıfa teşhir edilmez.

**Bu pakette yok:** Medrese hedefi, öğrenci takibine ekleme, Kale, Emin misin?, Emanet, Fitil, Kim o?, Ayet tamamlama, hocanın kendi sorusunu yazması, ses, bildirim, takım, öğrencinin oyun başlatması, geçmiş oyunlar.

**Olursa başarısız sayılır:** bahis ya da şans kutusu, sonuncunun adının görünmesi, oyun puanının sıralama ya da ödüle karışması, yalan söylemenin ödüllendirilmesi.

## 2. Yaklaşımlar

| Yol | Artısı | Eksisi |
|---|---|---|
| **Supabase (seçildi)** | Cevap anahtarı sunucuda gizli, hoca kopsa da oyun sürer, yeni sistem yok | Her adımda sunucuya gidilir, internet şart |
| Hocanın telefonu yönetir | Sunucu işi az | O telefon kapanınca oyun biter, hile kolay |
| Ayrı oyun sunucusu | En hızlısı | Ek masraf ve bakım |

## 3. Ortak kurallar

- Oyunu yalnız kurucu ve hoca başlatır, aynı anda bir açık oyunu olur. [Ö]
- Kod 5 karakterdir. Karışan karakterler (0, O, 1, I, İ, L, Q) kullanılmaz. Kod yalnız açık oyunlar arasında tekildir ve yalnız o medresenin üyesinde çalışır.
- Hoca açarken "Yönetiyorum" ya da "Ben de oynuyorum" seçer. Oynuyorsa cevapları ve casusu tur bitene kadar göremez. Oyunda olmak onu izleme ekranından eder, tur sonunda sonuçları yine görür. [Ö]
- **Bitir:** hoca istediği an oyunu keser, süren tur sayılmaz, kürsü açılır. **Kapat:** yalnız kürsüde (ya da başlamamış lobide) çıkar, oyunu ve kayıtlarını siler.
- Hoca lobide ya da oyunda bir kişiyi çıkarır. Çıkarılan aynı kodla geri giremez. Medreseden ayrılan ya da çıkarılan, açık oyunlardan da düşer.
- İlk cevap kesindir, değiştirilemez.
- Öğrenci kendi sonucunu ve ilk üçü görür. Hoca herkesi görür. [S]
- İlk üç listesi hiçbir zaman herkesi saymaz: en çok 3, en fazla oyuncu sayısının bir eksiği kadar ad yazar. Yalnız birlikte kazananların hepsi yazılır. [Ö]

**Kopma.** Süreleri sunucu tutar. Süre dolunca odadaki herhangi bir telefon sonraki adımı ister, sunucu yalnız bir kez ilerletir. Uygulamaya dönen kişi Meydan'da "Oyuna dön" görür ve kaldığı adıma girer.

**Geç kalan.** Canlı yarışmaya 0 puanla girer. Casus'a sonraki turda girer. Son kandil'e başladıktan sonra girilmez.

**Açıklama arası.** Doğru cevap 8 saniye kalır. Hoca "Beklet" deyip konuyu anlatabilir, "Devam" ile geçer. Bekletme en çok 5 dakika sürer, sonra oyun kendi ilerler.

## 4. Oyunlar

### Canlı yarışma (en az 2 kişi)
- Hoca konu, soru sayısı (10, 15, 20) ve süre (10, 20, 30 sn) seçer. Sorular mevcut `quizQuestions` havuzundan, kolaydan zora gelir.
- Akış: 3-2-1, soru, doğru cevap ile açıklaması ve ilk 3, sonraki soru, kürsü.
- Puan: doğru cevap 500 + kalan sürenin oranına göre en çok 500. Yanlış ve boş 0. Herkes cevaplayınca süre beklenmez.
- Eşit puanda daha çok doğrusu olan, sonra toplamda daha hızlı olan öndedir.

### Son kandil (en az 3 kişi)
- Herkes 3 kandille başlar. Yanlış ya da boş cevap birini söndürür. En çok 20 soru (her konuda en az 21 soru var), süre ve konu yine seçilir.
- Ekranda yalnız "11 kişi ayakta" yazar. Kimin elendiğini hoca ve kişinin kendisi bilir.
- Elenen cevaplamaya devam eder. Elenenlerin toplam her 5 doğrusunda, tek kandili kalan herkesin bir kandili yeniden yanar; herkes oyun boyunca bu desteği en çok bir kez alır, yoksa kimse elenmez. Elenen oyuna geri dönmez.
- Bir kişi kalınca ya da sorular bitince oyun biter. Son kalanların hepsi aynı soruda sönerse hepsi birlikte kazanır. Soru biterse en çok kandili olan kazanır, eşitlik paylaşılır.
- Kürsü: önce kazananlar, sonra en son elenenler, en çok 3 ad. Eşitlikte doğru sayısı, sonra hız belirler; ad sayısında 3. bölümdeki sınır geçerlidir.

### Casus (en az 4 kişi, aynı ortamda)
- Dini içerik yoktur, rıza istemez. Kelimeler yeni sabit listeden gelir: 10 konu, konu başına 12 kelime (ör. yemek, şehir, meslek, okul, spor).
- Hoca tur sayısını seçer: 1, 3, 5.
- Her turda en çok 10 konuşmacı seçilir; önce hiç konuşmamış olanlar. Casus hep konuşmacılardan biridir. Böylece 30 kişilik sınıfta da oynanır: konuşmayanlar kelimeyi bilir, dinler, oy verir.

| Adım | Süre | Ne olur |
|---|---|---|
| Gizli kart | 10 sn | Basılı tutunca kelime görünür. Casus yalnız konuyu ve "Casus sensin" yazısını görür. |
| İpucu | kişi başı 20 sn | Sıradaki tek kelimelik sözlü ipucu verir, "Söyledim" der. Süre dolarsa sıra geçer. |
| Tartışma | 60 sn | Sözlü. Yöneten hoca erken bitirebilir. |
| Oylama | 20 sn | Herkes bir konuşmacıya oy verir, kendine veremez. |
| Son şans | 15 sn | Yalnız casus yakalandıysa: casus aynı konudan 6 kelimeden birini seçer. |
| Sonuç | 10 sn | Casus ve kelime açılır, tur kime yazıldı görünür. |

- En çok oyu tek başına casus alırsa yakalanır. Eşitlikte ya da başkası seçilirse kaçar.
- Casus kaçarsa ya da yakalanıp kelimeyi bilirse tur casusun, yoksa sınıfındır. Oyun sonunda "Sınıf 2, casuslar 1" yazar, kişi sıralaması çıkmaz.
- Dürüstlük kuralı kartta yazar: "Yalan yok. Sorulursa 'ipucum bu kadar' de." Uygulama bunu denetlemez, hoca denetler.
- Casus oyundan çıkarsa ya da konuşan 3'ün altına düşerse tur iptal olur, kimseye yazılmaz, sonraki tur başlar. 4 kişinin altında oyun biter.
- Yanlış kişiye kaç oy gittiği sınıfa gösterilmez.

## 5. Ekranlar

Her ekranın tek işi vardır. Giriş: Keşfet'te "Meydan" kartı.

1. **Meydan:** "Kodla katıl", varsa "Oyuna dön", hocaya ek olarak üç oyun.
2. **Kodla katıl:** yalnız kod alanı.
3. **Oyunu kur:** seçilen oyunun ayarları.
4. **Oyun:** lobi, oyun ve kürsü aynı rotada, adıma göre değişir. Geri tuşu çıkmak isteyip istemediğini sorar.
5. **Canlı oyun rızası:** ilk dini sorulu oyundan önce ve Ayarlar'da.

```
LOBİ                     SORU                     HOCA EKRANI
  kod: K7RMP             Soru 4/10      ( 12 )    Soru 4/10     18/25
  🏮 Ali  🏮 Ayşe        ~~~~~~~~~~~~~~~~~~~      Ali     ✓  3,1 sn
     🏮 Ömer             Hangi sure ...?          Ayşe    ✗  5,0 sn
  (kandiller yükselir)   [ A ]                    Ömer    ...
  25 kişi hazır          [ B ]                    En çok zorlanılan: 2
  [ Başlat ]             [ C ]   [ D ]            [ Beklet ] [ Bitir ]
```

**Gösteriş:** gece gökyüzü zemini; katılan herkes için yükselen kandil; dev 3-2-1; son 5 saniyede daralan, hızlanan ışık halkası ve titreşim; doğruda ışık patlaması; Son kandil'de sönen alevden duman; sırayla açılan kürsü. Mevcut `Kandil`, `ChoiceTile`, `flutter_animate` ve titreşim kullanılır, yeni paket yoktur. Animasyonu kapatan telefonda geçişler sade olur. Ekran oyunda kapanmaz (`wakelock_plus`). Doğru ve yanlış yalnız renkle anlatılmaz.

## 6. Sunucu

| Tablo | İçerik | Kim okur |
|---|---|---|
| `live_games` | medrese, tür, kod, hoca, `host_plays`, ayar, adım, tur, `phase_ends_at`, `ended_at` | Oyundaki kişi ve hoca, canlı yayınla |
| `live_players` | kişi, puan, kandil, elendiği tur | Yalnız fonksiyonla |
| `live_rounds` | soru, şıklar, doğru cevap, açıklama ya da kelime, casus, konuşmacılar | Yalnız fonksiyonla |
| `live_answers` | tur, kişi, seçim ya da oy, süre, doğru mu | Yalnız fonksiyonla |
| `live_consents` | kişi, sürüm, tarih | Kişinin kendisi |

İstemci hiçbir tabloya doğrudan yazmaz. Canlı yayına yalnız `live_games` eklenir, bu satırda gizli bilgi bulunmaz.

Fonksiyonlar, hepsi `security definer` ve her çağrıda medrese üyeliğini yeniden denetler:
- `create_live_game`: soruları ya da her tur için konu, kelime ve aynı konudan 5 yanlış kelimeyi hocanın uygulaması seçip yollar; sunucu rolü, sayıyı ve uzunlukları denetler. Böylece içerik iki yerde tutulmaz. Casusu ve konuşmacıları sunucu seçer.
- `join_live_game(kod)`, `my_live_game()` (önce açık, yoksa en son biten), `leave_live_game`, `kick_live_player`.
- `live_view(oyun)`: o kişinin görebileceği hâli ve sunucu saatini döner. Doğru cevap, kelime ve casus kimliği zamanı gelmeden dönmez.
- `live_answer(oyun, tur, seçim)`: süre dolduktan 1 saniye sonrasına kadar kabul eder. Hız puanını sunucu kendi saatiyle hesaplar. `live_advance` gibi oyun satırını kilitler; son iki cevap aynı anda gelse de tur bir kez kapanır, puanlama sırasında cevap girmez.
- `live_advance(oyun, tur, adım)`: oyun satırını kilitler; adım hâlâ aynıysa ve süresi dolduysa ilerletir, değilse bir şey yapmaz. Hoca yalnız açıklama, tartışma ve sonuç adımlarını erken geçebilir; soru ve oylama erken kapanmaz, çünkü cevaplamayan yanlış sayılırdı. Cevap toplanan adımlarda ilerletme de 1 saniyelik paydan sonra olur.
- `hold_live_game`, `finish_live_game` (Bitir), `close_live_game` (Kapat), `give_live_consent(v)`, `revoke_live_consent`.

Akış: telefon `live_games` satırını dinler, satır değişince `live_view` çağırır. Uygulama öne gelince ve bağlantı dönünce de çağırır. Tek tek cevaplar satırı değiştirmez, yoksa her cevap bütün sınıfa mesaj olur. Yöneten hocanın ekranı bunun yerine cevap sırasında 2 saniyede bir yenilenir.

## 7. Kişisel veri

- Dini soruların cevabı mevcut aydınlatma metninde özel nitelikli sayılıyor. Bu yüzden Canlı yarışma ve Son kandil, konusu ne olursa olsun, ayrı ve geri alınabilir rıza ister; oynayan hoca da verir. Sunucu rızasız katılımı reddeder. Vermeyen Casus oynar.
- Hoca "Kapat" deyince oyunun bütün kayıtları hemen, demezse oyun bittikten en geç 1 saat sonra silinir. Yarım kalan oyun açılıştan en geç 4 saat sonra silinir. Görev 10 dakikada bir çalışır ve bu sınırların içinde kalacak şekilde ayarlanır. Rıza ve aydınlatma metni aynı süreleri yazar.
- Rıza geri alınınca kişi açık yarışmalardan ve cevaplarından hemen silinir. Hesap silinince de öyle.
- Yeni `canli_oyun_riza.txt` eklenir. Aydınlatma metninde veri, amaç, sebep, aktarım, süre ve geri alma bölümleri aynı commit'te güncellenir. Casus'ta oyun süresince tutulan rol ve oylar da yazılır.
- Kişi yazı yazmadığı için yeni şikayet alanı gerekmez. Yeni SDK ya da yurt dışı alıcı yoktur.
- Rıza metinleri bir hukukçuya doğrulatılmadı.

## 8. Hatalar

- Yanlış kod, başka medresenin kodu ve bitmiş oyun aynı cümleyi verir: "Bu kodla açık oyun yok."
- İnternet giderse üstte "Bağlanıyor" şeridi çıkar, son ekran kalır, süre akmaya devam eder.
- Cevap gitmezse seçim geri açılır ve süre varsa yeniden denenir.
- Hoca oyunu kapatınca öğrencinin sonuç ekranı, çıkana kadar telefonda kalır.

## 9. Bitti sayılması için

- Veritabanı testleri: üye olmayan giremez; öğrenci doğru cevabı, casusu ve başkasının sonucunu zamanından önce alamaz; oynayan hoca da alamaz; geç ve ikinci cevap reddedilir; aynı adım iki kez ilerlemez; rızasız yarışmaya girilmez; puan, kandil ve oylama eşitlikleri; çıkarılan geri giremez; medreseden ayrılan oyundan düşer; kapatma, rıza geri alma ve temizlik kayıt bırakmaz.
- Dart testleri: soru seçimi, kelime listesinin tekrarsızlığı, sunucu cevabının okunması, her adımın ekranı.
- `flutter analyze` ve `flutter test` temiz.
- Gerçek sınıf denemesi kullanıcıda: en az 4 telefon, biri oyun ortasında uçak moduna alınır.

Yayın sırası: önce kullanıcı `supabase db push` çalıştırır, sonra uygulama yayımlanır. Eski sürümler etkilenmez.

## 10. Yapana bırakılan

Kod dosyalarının bölünmesi, animasyonların kesin süresi ve rengi, 120 kelimenin seçimi, ekran cümlelerinin son hâli.
