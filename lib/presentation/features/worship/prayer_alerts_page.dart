import 'dart:async';

import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/prayer_repository.dart';
import 'package:e_medrese/domain/entities/prayer.dart';
import 'package:e_medrese/presentation/features/settings/notification_permission_page.dart';
import 'package:e_medrese/presentation/features/worship/city_page.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/services/prayer_alert_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

/// Hangi vakitlerde hatırlatma geleceği.
class PrayerAlertsPage extends ConsumerStatefulWidget {
  /// Sayfa.
  const PrayerAlertsPage({super.key});

  @override
  ConsumerState<PrayerAlertsPage> createState() => _PrayerAlertsPageState();
}

class _PrayerAlertsPageState extends ConsumerState<PrayerAlertsPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Telefon ayarlarından dönünce izin durumu yenilensin.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref
        ..invalidate(notificationAllowedProvider)
        ..invalidate(exactAlertsProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _toggle(Vakit vakit, {required bool on}) async {
    await ref.read(prayerAlertsProvider.notifier).toggle(vakit, on: on);
    unawaited(ref.read(prayerAlertServiceProvider).sync());
    if (!on) return;
    await Permission.notification.request();
    if (mounted) ref.invalidate(notificationAllowedProvider);
  }

  @override
  Widget build(BuildContext context) {
    final alerts = ref.watch(prayerAlertsProvider);
    final allowed = ref.watch(notificationAllowedProvider).valueOrNull ?? true;
    final exact = ref.watch(exactAlertsProvider).valueOrNull ?? true;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Vakit hatırlatmaları')),
      body: ref.watch(cityProvider) == null
          ? const NoCityView(
              message: 'Hatırlatmayı doğru saatte kurmak için şehrin gerekli.',
            )
          : ListView(
              padding: const EdgeInsets.only(top: 8, bottom: 32),
              children: [
                if (!allowed && alerts.isNotEmpty)
                  const Panel(
                    children: [
                      NavRow(
                        icon: Icons.notifications_off,
                        color: Cini.mercan,
                        title: 'Bildirim izni kapalı',
                        subtitle: 'Hatırlatma gelmesi için izni aç',
                        page: NotificationPermissionPage(),
                      ),
                    ],
                  ),
                if (!exact && alerts.isNotEmpty)
                  Panel(
                    children: [
                      ListTile(
                        leading: const ArchIcon(
                          icon: Icons.alarm,
                          color: Cini.firuze,
                        ),
                        title: const Text('Tam vaktinde gelsin'),
                        subtitle: const Text(
                          'Şu an Android bir saate kadar geciktirebilir. '
                          'Dokun, telefonunda alarm iznini aç.',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () =>
                            ref.read(prayerAlertServiceProvider).askExact(),
                      ),
                    ],
                  ),
                Panel(
                  children: [
                    for (final v in alertVakits)
                      SwitchListTile(
                        title: Text(v.label),
                        subtitle: v == Vakit.imsak
                            ? const Text('Sabah namazının vakti girince')
                            : null,
                        value: alerts.contains(v),
                        onChanged: (on) => _toggle(v, on: on),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Hatırlatmalar yedi gün ilerisine kadar kurulur; haftada '
                    'bir uygulamayı açman yeterli.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
