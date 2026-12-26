import 'dart:async';

import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/chat_repository.dart';
import 'package:e_medrese/data/repositories/homework_repository.dart';
import 'package:e_medrese/data/repositories/insight_repository.dart';
import 'package:e_medrese/data/repositories/notification_repository.dart';
import 'package:e_medrese/data/repositories/reward_repository.dart';
import 'package:e_medrese/presentation/features/courses/online_medrese_page.dart';
import 'package:e_medrese/presentation/features/discover/discover_page.dart';
import 'package:e_medrese/presentation/features/home/home_page.dart';
import 'package:e_medrese/presentation/features/notifications/open_notification.dart';
import 'package:e_medrese/presentation/features/profile/profile_page.dart';
import 'package:e_medrese/presentation/features/tasks/tasks_tab_page.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/services/prayer_alert_service.dart';
import 'package:e_medrese/services/push_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ana sekmeler, menüdeki sırasıyla. Medrese, Dersler, ortadaki düğme ve
/// Profil eski menüdeki yerlerinde durur.
enum MainTab {
  /// Medreselerim.
  medreses,

  /// Online Medrese (kurslar).
  online,

  /// Bugün: görevler (ana sayfa, ortadaki büyük düğme).
  tasks,

  /// Keşfet: vakitler, ibadet araçları ve oyunlar.
  discover,

  /// Profil.
  profile,
}

/// Seçili ana sekme; bildirimler de değiştirir (bkz. openNotification).
/// Kullanıcı değişince Bugün'e döner.
final mainTabProvider = StateProvider<MainTab>((ref) {
  ref.watch(sessionProvider.select((s) => s.valueOrNull?.user.id));
  return MainTab.tasks;
});

/// Giriş yapılmışken açılan iskelet: sekmeler ve altta havada duran menü.
///
/// Yalnızca giriş yapılmışken durduğu için push kaydını ve gelen
/// bildirimleri de burası dinler.
class MainShell extends ConsumerStatefulWidget {
  /// İskelet.
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  late final List<StreamSubscription<Object?>> _subscriptions;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final push = ref.read(pushServiceProvider);
    unawaited(push.register());
    // Giriş saatleri yalnız alışkanlık analizine rıza verildiyse yazılır
    // (kuralı sunucu uygular).
    // Medrese ve Bugün sekmeleri hep açık durur; rozet ve listeler ancak
    // buradan tazelenir.
    void refresh() => ref
      ..invalidate(unreadCountProvider)
      ..invalidate(notificationsProvider)
      ..invalidate(chatsProvider)
      ..invalidate(homeworksProvider)
      ..invalidate(rewardClaimsProvider);
    void onOpen() {
      unawaited(ref.read(insightRepositoryProvider).logVisit());
      // Vakit hatırlatmaları yalnız 7 gün ileriye kurulur.
      unawaited(ref.read(prayerAlertServiceProvider).sync());
    }

    onOpen();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        onOpen();
        refresh();
      },
    );
    _subscriptions = [
      push.received.listen((_) => refresh()),
      // Telefondaki bildirime dokununca doğrudan ilgili sayfa açılır.
      push.opened.listen((n) {
        if (mounted) unawaited(openNotification(context, ref, n));
      }),
    ];
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    super.dispose();
  }

  void _select(MainTab tab) {
    unawaited(HapticFeedback.selectionClick());
    ref.read(mainTabProvider.notifier).state = tab;
  }

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(mainTabProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      // İçerik menünün arkasından akar.
      extendBody: true,
      body: IndexedStack(
        index: tab.index,
        children: const [
          HomePage(),
          OnlineMedresePage(),
          TasksTabPage(),
          DiscoverPage(),
          ProfilePage(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          // Ortadaki düğme şeritten taşar; dokunulabilsin diye yükseklik
          // taşan kısmı da kapsar.
          child: SizedBox(
            height: _barHeight + _lift,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Material(
                  elevation: 6,
                  shadowColor: Colors.black38,
                  color: colors.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                    side: BorderSide(color: colors.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SizedBox(
                    height: _barHeight,
                    child: Row(
                      children: [
                        _item(
                          MainTab.medreses,
                          Icons.mosque_outlined,
                          Icons.mosque,
                          'Medrese',
                        ),
                        _item(
                          MainTab.online,
                          Icons.school_outlined,
                          Icons.school,
                          'Dersler',
                        ),
                        _item(MainTab.tasks, null, null, 'Bugün'),
                        _item(
                          MainTab.discover,
                          Icons.explore_outlined,
                          Icons.explore,
                          'Keşfet',
                        ),
                        _item(
                          MainTab.profile,
                          Icons.person_outline,
                          Icons.person,
                          'Profil',
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  child: Semantics(
                    button: true,
                    label: 'Bugün',
                    excludeSemantics: true,
                    child: Material(
                      elevation: 4,
                      shape: const ArchBorder(),
                      color: Cini.yesil,
                      child: InkWell(
                        customBorder: const ArchBorder(),
                        onTap: () => _select(MainTab.tasks),
                        child: SizedBox(
                          width: 60,
                          height: 64,
                          child: Center(
                            child: Kandil(
                              lit: tab == MainTab.tasks,
                              size: 30,
                              color: Colors.white70,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static const double _barHeight = 66;
  static const double _lift = 24;

  /// Menüdeki bir sekme: simge ve altında yazı, seçiliyse dolu ve renkli.
  /// [icon] `null` ise ortadaki büyük düğmenin yeri; yalnız yazı çizilir.
  Widget _item(MainTab tab, IconData? icon, IconData? active, String label) {
    final theme = Theme.of(context);
    final selected = ref.watch(mainTabProvider) == tab;
    final color = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    return Expanded(
      child: Semantics(
        selected: selected,
        child: Tooltip(
          message: label,
          child: InkWell(
            onTap: () => _select(tab),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (icon != null) Icon(selected ? active : icon, color: color),
                const SizedBox(height: 3),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: color,
                        fontWeight: selected ? FontWeight.w800 : null,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
