import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/presentation/features/games/daily_word_page.dart';
import 'package:e_medrese/presentation/features/games/elifba_game_page.dart';
import 'package:e_medrese/presentation/features/games/hicret_game_page.dart';
import 'package:e_medrese/presentation/features/games/lantern_game_page.dart';
import 'package:e_medrese/presentation/features/games/memory_game_page.dart';
import 'package:e_medrese/presentation/features/games/order_game_page.dart';
import 'package:e_medrese/presentation/features/games/quiz_game_page.dart';
import 'package:e_medrese/presentation/features/games/speed_game_page.dart';
import 'package:e_medrese/presentation/features/games/word_game_page.dart';
import 'package:e_medrese/presentation/features/games/word_hunt_page.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:flutter/material.dart';

/// Oyunların listesi; her oyun kendi sayfasında açılır.
class GamesPage extends StatelessWidget {
  /// Oyunlar.
  const GamesPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Oyunlar')),
    body: ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 32),
      children: const [
        Panel(
          title: 'Her gün gel',
          children: [
            NavRow(
              icon: Icons.today,
              color: Cini.zumrut,
              title: 'Günün kelimesi',
              subtitle: 'Bugün herkese aynı kelime, 6 hak',
              page: DailyWordPage(),
            ),
            NavRow(
              icon: Icons.route,
              color: Cini.zeytin,
              title: 'Hicret yolu',
              subtitle: 'Bildikçe Mekke’den Medine’ye ilerle',
              page: HicretGamePage(),
            ),
          ],
        ),
        Panel(
          title: 'Çabuk ol',
          children: [
            NavRow(
              icon: Icons.light_mode,
              color: Cini.lacivert,
              title: 'Kandil uçur',
              subtitle: 'Söylenen harfi kaçmadan yakala',
              page: LanternGamePage(),
            ),
            NavRow(
              icon: Icons.bolt,
              color: Cini.mercan,
              title: 'Hızlı tur',
              subtitle: '60 saniyede doğru mu, yanlış mı',
              page: SpeedGamePage(),
            ),
            NavRow(
              icon: Icons.quiz,
              color: Cini.firuze,
              title: 'Bilgi yarışması',
              subtitle: 'Kolaydan zora 10 soru',
              page: QuizGamePage(),
            ),
          ],
        ),
        Panel(
          title: 'Kafanı çalıştır',
          children: [
            NavRow(
              icon: Icons.search,
              color: Cini.erguvan,
              title: 'Kelime avı',
              subtitle: 'Harflerin arasında saklı 6 kelime',
              page: WordHuntPage(),
            ),
            NavRow(
              icon: Icons.abc,
              color: Cini.lacivert,
              title: 'Kelimeyi bul',
              subtitle: 'İpucunu oku, harfleri diz',
              page: WordGamePage(),
            ),
            NavRow(
              icon: Icons.grid_view_rounded,
              color: Cini.mercan,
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
