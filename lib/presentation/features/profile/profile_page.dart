import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/data/repositories/profile_repository.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/presentation/features/journey/journey_page.dart';
import 'package:e_medrese/presentation/features/profile/edit_name_page.dart';
import 'package:e_medrese/presentation/features/profile/profile_photo_page.dart';
import 'package:e_medrese/presentation/features/settings/settings_page.dart';
import 'package:e_medrese/presentation/widgets/notification_bell.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/presentation/widgets/user_avatar.dart';
import 'package:e_medrese/services/push_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Profil sekmesi: kişisel bilgiler. Ayarlar sağ üstteki düğmeyle açılır.
class ProfilePage extends ConsumerWidget {
  /// Profil sayfası.
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final name = currentUserName(ref);
    final email = currentUserEmail(ref);
    final profile = ref.watch(myProfileProvider).valueOrNull;
    final medreses = switch (ref.watch(myMedresesProvider)) {
      AsyncData(value: Ok(:final value)) => value,
      _ => const <Medrese>[],
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            tooltip: 'Ayarlar',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(const SettingsPage()),
          ),
          const NotificationBell(),
        ],
      ),
      body: ListView(
        // Alttaki menünün arkasında kalmasın.
        padding: const EdgeInsets.only(top: 12, bottom: 110),
        children: [
          Center(
            child: Semantics(
              button: true,
              label: 'Profil fotoğrafını değiştir',
              excludeSemantics: true,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => context.push(const ProfilePhotoPage()),
                child: const UserAvatar(radius: 56),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              name.isNotEmpty ? name : email,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium,
            ),
          ),
          const SizedBox(height: 24),
          if (medreses.isNotEmpty)
            Panel(
              title: 'Medreselerin',
              children: [
                for (final m in medreses)
                  ListTile(
                    leading: const ArchIcon(
                      icon: Icons.mosque,
                      color: Cini.zumrut,
                    ),
                    title: Text(m.name),
                    subtitle: Text(m.myRole.label),
                  ),
              ],
            ),
          Panel(
            title: 'Senin sayfan',
            children: [
              if (medreses.any((m) => m.myRole == MemberRole.student))
                const NavRow(
                  icon: Icons.local_fire_department,
                  color: Cini.mercan,
                  title: 'Yolculuğum',
                  subtitle: 'Serin ve rozetlerin',
                  page: JourneyPage(),
                ),
              NavRow(
                icon: Icons.badge,
                color: Cini.lacivert,
                title: 'Ad soyad',
                subtitle: displayName(name),
                page: const EditNamePage(),
              ),
              NavRow(
                icon: Icons.photo_camera,
                color: Cini.firuze,
                title: 'Profil fotoğrafı',
                subtitle: profile?.photoPath == null ? 'Eklenmedi' : 'Eklendi',
                page: const ProfilePhotoPage(),
              ),
            ],
          ),
          Panel(
            title: 'Hesabın',
            children: [
              ListTile(
                leading: const ArchIcon(icon: Icons.mail, color: Cini.zeytin),
                title: const Text('Google hesabın'),
                subtitle: Text(email),
              ),
              if (profile != null)
                ListTile(
                  leading: const ArchIcon(
                    icon: Icons.event,
                    color: Cini.erguvan,
                  ),
                  title: const Text('Üyelik tarihi'),
                  subtitle: Text(
                    DateFormat('dd.MM.yyyy').format(profile.createdAt),
                  ),
                ),
              ListTile(
                leading: ArchIcon(
                  icon: Icons.logout,
                  color: theme.colorScheme.outline,
                ),
                title: Text(
                  'Çıkış yap',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                onTap: () async {
                  // Çıkıştan önce: token silmek için oturum gerekiyor.
                  await ref.read(pushServiceProvider).unregister();
                  await ref.read(authRepositoryProvider).signOut();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
