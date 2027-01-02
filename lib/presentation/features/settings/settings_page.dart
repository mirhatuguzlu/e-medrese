import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/presentation/features/courses/course_consent_page.dart';
import 'package:e_medrese/presentation/features/legal/insight_consent_page.dart';
import 'package:e_medrese/presentation/features/legal/legal_text_page.dart';
import 'package:e_medrese/presentation/features/legal/task_consent_page.dart';
import 'package:e_medrese/presentation/features/live/live_consent_page.dart';
import 'package:e_medrese/presentation/features/profile/delete_account_page.dart';
import 'package:e_medrese/presentation/features/settings/about_page.dart';
import 'package:e_medrese/presentation/features/settings/cache_page.dart';
import 'package:e_medrese/presentation/features/settings/notification_permission_page.dart';
import 'package:e_medrese/presentation/features/settings/text_size_page.dart';
import 'package:e_medrese/presentation/features/settings/theme_page.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:flutter/material.dart';

/// Ayarlar listesi; her ayar kendi sayfasında açılır.
class SettingsPage extends StatelessWidget {
  /// Ayarlar.
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ayarlar')),
    body: ListView(
      padding: EdgeInsets.only(
        top: 8,
        bottom: 16 + MediaQuery.paddingOf(context).bottom,
      ),
      children: const [
        Panel(
          title: 'Görünüm',
          children: [
            NavRow(
              icon: Icons.dark_mode,
              color: Cini.lacivert,
              title: 'Tema',
              page: ThemePage(),
            ),
            NavRow(
              icon: Icons.format_size,
              color: Cini.lacivert,
              title: 'Yazı boyutu',
              page: TextSizePage(),
            ),
          ],
        ),
        Panel(
          title: 'Telefon',
          children: [
            NavRow(
              icon: Icons.notifications,
              color: Cini.firuze,
              title: 'Bildirim izni',
              page: NotificationPermissionPage(),
            ),
            NavRow(
              icon: Icons.cleaning_services,
              color: Cini.firuze,
              title: 'Önbellek',
              page: CachePage(),
            ),
          ],
        ),
        Panel(
          title: 'Gizlilik ve hukuk',
          children: [
            NavRow(
              icon: Icons.privacy_tip,
              color: Cini.zumrut,
              title: 'Aydınlatma metni',
              page: LegalTextPage(
                title: 'Aydınlatma metni',
                asset: privacyNoticeAsset,
              ),
            ),
            NavRow(
              icon: Icons.fact_check,
              color: Cini.zumrut,
              title: 'Görev takibi rızası',
              page: TaskConsentPage(),
            ),
            NavRow(
              icon: Icons.psychology,
              color: Cini.zumrut,
              title: 'Alışkanlık analizi rızası',
              page: InsightConsentPage(),
            ),
            NavRow(
              icon: Icons.school,
              color: Cini.zumrut,
              title: 'Online Medrese rızası',
              page: CourseConsentPage(),
            ),
            NavRow(
              icon: Icons.groups,
              color: Cini.zumrut,
              title: 'Canlı oyun rızası',
              page: LiveConsentPage(),
            ),
            NavRow(
              icon: Icons.info,
              color: Cini.zumrut,
              title: 'Künye ve iletişim',
              page: LegalTextPage(
                title: 'Künye ve iletişim',
                asset: imprintAsset,
              ),
            ),
          ],
        ),
        Panel(
          title: 'Uygulama ve hesap',
          children: [
            NavRow(
              icon: Icons.system_update,
              color: Cini.zeytin,
              title: 'Uygulama hakkında',
              page: AboutPage(),
            ),
            NavRow(
              icon: Icons.person_remove,
              color: Cini.mercan,
              title: 'Hesabı sil',
              page: DeleteAccountPage(),
            ),
          ],
        ),
      ],
    ),
  );
}
