import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/presentation/features/games/elifba_game_page.dart';
import 'package:e_medrese/presentation/features/games/memory_game_page.dart';
import 'package:e_medrese/presentation/features/games/order_game_page.dart';
import 'package:e_medrese/presentation/features/games/quiz_game_page.dart';
import 'package:e_medrese/presentation/features/games/word_game_page.dart';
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
              icon: Icons.quiz,
              color: Cini.mercan,
              title: 'Bilgi yarışması',
              subtitle: '10 soru, her soruda süre',
              page: QuizGamePage(),
            ),
            NavRow(
              icon: Icons.grid_view_rounded,
              color: Cini.erguvan,
              title: 'Eşini bul',
              subtitle: 'Kartları aç, isimle anlamı eşleştir',
              page: MemoryGamePage(),
            ),
            NavRow(
              icon: Icons.swap_vert,
              color: Cini.zeytin,
              title: 'Sıraya diz',
              subtitle: 'Abdest, namaz ve siyer sırası',
              page: OrderGamePage(),
            ),
            NavRow(
              icon: Icons.abc,
              color: Cini.lacivert,
              title: 'Kelimeyi bul',
              subtitle: 'İpucunu oku, harfleri diz',
              page: WordGamePage(),
            ),
            NavRow(
              icon: Icons.translate,
              color: Cini.firuze,
              title: 'Elif-ba',
              subtitle: 'Kur’an harflerini tanı',
              page: ElifbaGamePage(),
            ),
          ],
        ),
      ],
    ),
  );
}
