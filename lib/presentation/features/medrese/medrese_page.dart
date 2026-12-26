import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/chat_repository.dart';
import 'package:e_medrese/data/repositories/homework_repository.dart';
import 'package:e_medrese/domain/entities/homework.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/presentation/features/announcements/announcements_page.dart';
import 'package:e_medrese/presentation/features/chat/chats_page.dart';
import 'package:e_medrese/presentation/features/courses/medrese_courses_page.dart';
import 'package:e_medrese/presentation/features/hatim/hatim_page.dart';
import 'package:e_medrese/presentation/features/homework/homeworks_page.dart';
import 'package:e_medrese/presentation/features/medrese/invite_code_page.dart';
import 'package:e_medrese/presentation/features/members/members_page.dart';
import 'package:e_medrese/presentation/features/posts/posts_page.dart';
import 'package:e_medrese/presentation/features/rewards/reward_requests_page.dart';
import 'package:e_medrese/presentation/features/rewards/rewards_page.dart';
import 'package:e_medrese/presentation/features/tasks/ranking_page.dart';
import 'package:e_medrese/presentation/features/tasks/score_history_page.dart';
import 'package:e_medrese/presentation/features/tasks/task_tracking_page.dart';
import 'package:e_medrese/presentation/features/teacher/students_page.dart';
import 'package:e_medrese/presentation/features/teacher/teacher_rank_page.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Medresenin kapısı: işler amacına göre kümelenir, her biri kendi sayfasında
/// açılır. Hocada önce talebeler, öğrencide önce haberler gelir.
class MedresePage extends ConsumerWidget {
  /// [medrese] sayfası.
  const MedresePage({required this.medrese, this.actions, super.key});

  /// Açılan medrese.
  final Medrese medrese;

  /// Üst çubuk düğmeleri (Medreselerim sekmesinde koda katıl, medrese kur).
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final staff = medrese.myRole.isStaff;
    final me = ref.watch(sessionProvider).valueOrNull?.user.id ?? '';
    final unread = switch (ref.watch(chatsProvider(medrese.id))) {
      AsyncData(value: Ok(:final value)) => value.fold(
        0,
        (sum, c) => sum + c.unread,
      ),
      _ => 0,
    };
    // Öğrencide yapılacak, hocada bakılacak ödevler.
    final homework = switch (ref.watch(homeworksProvider(medrese.id))) {
      AsyncData(value: Ok(:final value)) =>
        staff
            ? value
                  .expand((h) => h.submissions)
                  .where((s) => s.state == HomeworkState.submitted)
                  .length
            : value.where((h) => h.stateOf(me) == HomeworkState.waiting).length,
      _ => 0,
    };

    final talk = Panel(
      title: 'Haberleş',
      children: [
        NavRow(
          icon: Icons.campaign,
          color: Cini.firuze,
          title: 'Duyurular',
          subtitle: 'Hocaların duyuruları',
          page: AnnouncementsPage(medrese: medrese),
        ),
        NavRow(
          icon: Icons.chat_bubble,
          color: Cini.firuze,
          title: 'Mesajlar',
          subtitle: staff ? 'Talebelerinle yazış' : 'Hocana yaz',
          badge: unread,
          page: ChatsPage(medrese: medrese),
        ),
        NavRow(
          icon: Icons.forum,
          color: Cini.firuze,
          title: 'Paylaşımlar',
          subtitle: 'Medresedeki herkesin paylaşımları',
          page: PostsPage(medrese: medrese),
        ),
        NavRow(
          icon: Icons.groups,
          color: Cini.firuze,
          title: 'Üyeler',
          subtitle: 'Hocalar ve öğrenciler',
          page: MembersPage(medrese: medrese),
        ),
      ],
    );
    final work = Panel(
      title: 'Birlikte çalış',
      children: [
        NavRow(
          icon: Icons.assignment,
          color: Cini.lacivert,
          title: 'Ödevler',
          subtitle: staff
              ? 'Ezber, okuma ve yazı ver'
              : 'Hocanın verdiği ezber ve okumalar',
          badge: homework,
          page: HomeworksPage(medrese: medrese),
        ),
        NavRow(
          icon: Icons.auto_stories,
          color: Cini.lacivert,
          title: 'Medrese hatmi',
          subtitle: '30 cüzü birlikte okuyun',
          page: HatimPage(medrese: medrese),
        ),
        NavRow(
          icon: Icons.ondemand_video,
          color: Cini.lacivert,
          title: 'Online kurslar',
          subtitle: staff
              ? 'Kurs ver, öğrenci ilerlemesi'
              : 'Hocalarının verdiği kurslar',
          page: MedreseCoursesPage(medrese: medrese),
        ),
      ],
    );
    final race = Panel(
      title: 'Yarış ve ödül',
      children: [
        NavRow(
          icon: Icons.emoji_events,
          color: Cini.mercan,
          title: 'Haftalık sıralama',
          subtitle: 'Biten dönemlerin görev puanları',
          page: RankingPage(medrese: medrese),
        ),
        NavRow(
          icon: Icons.card_giftcard,
          color: Cini.mercan,
          title: 'Ödüller',
          subtitle: staff ? 'Puan eşikleri ve ödüller' : 'Ödüller ve hedefin',
          page: RewardsPage(medrese: medrese),
        ),
        if (staff)
          NavRow(
            icon: Icons.redeem,
            color: Cini.mercan,
            title: 'Ödül istekleri',
            subtitle: 'Ödülünü isteyenler, teslim',
            page: RewardRequestsPage(medrese: medrese),
          )
        else
          NavRow(
            icon: Icons.history,
            color: Cini.mercan,
            title: 'Puan geçmişim',
            subtitle: 'Haftalık görev puanların',
            page: ScoreHistoryPage(medrese: medrese),
          ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: Text(medrese.name), actions: actions),
      body: RefreshIndicator(
        onRefresh: () async {
          ref
            ..invalidate(chatsProvider(medrese.id))
            ..invalidate(homeworksProvider(medrese.id));
          await ref.read(homeworksProvider(medrese.id).future);
        },
        child: ListView(
          // Alttaki menünün arkasında kalmasın.
          padding: const EdgeInsets.only(bottom: 110),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (medrese.description.isNotEmpty) ...[
                    Text(medrese.description, style: theme.textTheme.bodyLarge),
                    const SizedBox(height: 6),
                  ],
                  Text(
                    'Rolün: ${medrese.myRole.label}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (staff)
              Panel(
                title: 'Talebelerin',
                children: [
                  NavRow(
                    icon: Icons.psychology,
                    color: Cini.zumrut,
                    title: 'Talebelerim',
                    subtitle: 'Kim nasıl gidiyor, cümle cümle',
                    page: StudentsPage(medrese: medrese),
                  ),
                  NavRow(
                    icon: Icons.task_alt,
                    color: Cini.zumrut,
                    title: 'Görev takibi',
                    subtitle: 'Görevleri başlat, öğrenci geçmişleri',
                    page: TaskTrackingPage(medrese: medrese),
                  ),
                  NavRow(
                    icon: Icons.workspace_premium,
                    color: Cini.zumrut,
                    title: 'Rütben',
                    subtitle: 'Talebelerin çalıştıkça yükselir',
                    page: TeacherRankPage(medrese: medrese),
                  ),
                  NavRow(
                    icon: Icons.vpn_key,
                    color: Cini.zumrut,
                    title: 'Davet kodu',
                    subtitle: 'Öğrencilerin katılması için',
                    page: InviteCodePage(medrese: medrese),
                  ),
                ],
              ),
            if (staff) ...[work, talk] else ...[talk, work],
            race,
          ],
        ),
      ),
    );
  }
}
