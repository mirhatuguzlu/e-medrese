import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/presentation/features/games/daily_word_page.dart';
import 'package:e_medrese/presentation/features/games/games_page.dart';
import 'package:e_medrese/presentation/features/live/meydan_page.dart';
import 'package:e_medrese/presentation/features/worship/duas_page.dart';
import 'package:e_medrese/presentation/features/worship/esma_page.dart';
import 'package:e_medrese/presentation/features/worship/holy_days_page.dart';
import 'package:e_medrese/presentation/features/worship/kaza_page.dart';
import 'package:e_medrese/presentation/features/worship/prayer_times_page.dart';
import 'package:e_medrese/presentation/features/worship/qibla_page.dart';
import 'package:e_medrese/presentation/features/worship/tesbih_page.dart';
import 'package:e_medrese/presentation/widgets/notification_bell.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:flutter/material.dart';

/// Keşfet sekmesi: gün içinde açılan ibadet araçları, ezberlenecekler ve
/// oyunlar. Her biri kendi sayfasında açılır.
class DiscoverPage extends StatelessWidget {
  /// Keşfet.
  const DiscoverPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Keşfet'),
      actions: const [NotificationBell()],
    ),
    body: ListView(
      // Alttaki menünün arkasında kalmasın.
      padding: const EdgeInsets.only(top: 8, bottom: 110),
      children: const [
        Panel(
          title: 'Vakit ve ibadet',
          children: [
            NavRow(
              icon: Icons.schedule,
              color: Cini.firuze,
              title: 'Namaz vakitleri',
              subtitle: 'Şehrine göre vakitler ve hatırlatma',
              page: PrayerTimesPage(),
            ),
            NavRow(
              icon: Icons.explore,
              color: Cini.firuze,
              title: 'Kıble',
              subtitle: 'Telefonunu çevir, yönü bul',
              page: QiblaPage(),
            ),
            NavRow(
              icon: Icons.radio_button_checked,
              color: Cini.firuze,
              title: 'Tesbih',
              subtitle: 'Say, hedefini tamamla',
              page: TesbihPage(),
            ),
            NavRow(
              icon: Icons.event_repeat,
              color: Cini.firuze,
              title: 'Kaza namazları',
              subtitle: 'Borcunu yaz, kıldıkça eksilt',
              page: KazaPage(),
            ),
            NavRow(
              icon: Icons.nights_stay,
              color: Cini.firuze,
              title: 'Dini günler',
              subtitle: 'Kandiller, Ramazan ve bayramlar',
              page: HolyDaysPage(),
            ),
          ],
        ),
        Panel(
          title: 'Ezberle',
          children: [
            NavRow(
              icon: Icons.front_hand,
              color: Cini.lacivert,
              title: 'Dualar ve sureler',
              subtitle: 'Arapçası, okunuşu ve anlamı',
              page: DuasPage(),
            ),
            NavRow(
              icon: Icons.auto_awesome,
              color: Cini.lacivert,
              title: 'Esmaül Hüsna',
              subtitle: 'Allah’ın 99 güzel ismi',
              page: EsmaPage(),
            ),
          ],
        ),
        Panel(
          title: 'Oyunla öğren',
          children: [
            NavRow(
              icon: Icons.groups,
              color: Cini.erguvan,
              title: 'Meydan',
              subtitle: 'Medresenle birlikte canlı oyna',
              page: MeydanPage(),
            ),
            NavRow(
              icon: Icons.today,
              color: Cini.zumrut,
              title: 'Günün kelimesi',
              subtitle: 'Bugün herkese aynı kelime, 6 hak',
              page: DailyWordPage(),
            ),
            NavRow(
              icon: Icons.sports_esports,
              color: Cini.mercan,
              title: 'Bütün oyunlar',
              subtitle: 'Harf yakala, kelime ara, yola çık, yarış',
              page: GamesPage(),
            ),
          ],
        ),
      ],
    ),
  );
}
