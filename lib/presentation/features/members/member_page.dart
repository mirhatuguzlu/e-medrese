import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/feed_repository.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/data/repositories/teacher_rank_repository.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/member.dart';
import 'package:e_medrese/presentation/features/teacher/student_insight_page.dart';
import 'package:e_medrese/presentation/widgets/confirm_dialog.dart';
import 'package:e_medrese/presentation/widgets/loading_button.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:e_medrese/presentation/widgets/rank_label.dart';
import 'package:e_medrese/presentation/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bir üyenin bilgileri (kurucu ve hocalar görür); kurucu buradan rolünü
/// değiştirir.
class MemberPage extends ConsumerStatefulWidget {
  /// [member] sayfası.
  const MemberPage({required this.medrese, required this.member, super.key});

  /// Medrese.
  final Medrese medrese;

  /// Üye.
  final Member member;

  @override
  ConsumerState<MemberPage> createState() => _MemberPageState();
}

class _MemberPageState extends ConsumerState<MemberPage> {
  bool _loading = false;

  /// Öğrenciyi hoca, hocayı öğrenci yapar (yalnızca kurucu).
  Future<void> _changeRole() async {
    final name = displayName(widget.member.name);
    final promote = widget.member.role == MemberRole.student;
    final confirmed = await confirm(
      context,
      title: promote ? 'Hocalığa yükselt' : 'Öğrenciliğe düşür',
      message: promote
          ? '$name hoca olsun mu? Duyuru yazabilir ve öğrenci ekleyip '
                'çıkarabilir.'
          : '$name öğrenci olsun mu? Duyuru yazamaz, üye ekleyip '
                'çıkaramaz.',
      action: promote ? 'Yükselt' : 'Düşür',
    );
    if (!confirmed || !mounted) return;

    final role = promote ? MemberRole.teacher : MemberRole.student;
    setState(() => _loading = true);
    final result = await ref
        .read(medreseRepositoryProvider)
        .changeRole(
          medreseId: widget.medrese.id,
          userId: widget.member.userId,
          role: role,
        );
    if (!mounted) return;
    setState(() => _loading = false);

    switch (result) {
      case Ok():
        ref
          ..invalidate(membersProvider(widget.medrese.id))
          ..invalidate(teacherRanksProvider(widget.medrese.id));
        Navigator.of(context).pop();
        context.showMessage('$name artık ${role.label.toLowerCase()}.');
      case Err(:final error):
        context.showMessage(error.message);
    }
  }

  /// Üyeyi kurucu yapar; kurucu hoca olur (hesap silmeden önce gerekir).
  Future<void> _makeOwner() async {
    final name = displayName(widget.member.name);
    final confirmed = await confirm(
      context,
      title: 'Kurucu yap',
      message:
          '$name medresenin kurucusu olsun mu? Sen hoca olursun ve bunu '
          'yalnızca yeni kurucu geri alabilir.',
      action: 'Kurucu yap',
    );
    if (!confirmed || !mounted) return;

    setState(() => _loading = true);
    final result = await ref
        .read(medreseRepositoryProvider)
        .transferOwnership(
          medreseId: widget.medrese.id,
          userId: widget.member.userId,
        );
    if (!mounted) return;
    setState(() => _loading = false);

    switch (result) {
      case Ok():
        // Açık sayfalardaki rol bilgisi eskidi; medreseler yeniden yüklenir.
        ref.invalidate(myMedresesProvider);
        Navigator.of(context).popUntil((r) => r.isFirst);
        context.showMessage('$name artık kurucu.');
      case Err(:final error):
        context.showMessage(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final m = widget.member;
    final postCount = ref.watch(
      postCountProvider((medreseId: widget.medrese.id, userId: m.userId)),
    );
    final canChangeRole =
        widget.medrese.myRole == MemberRole.owner && m.role != MemberRole.owner;

    return Scaffold(
      appBar: AppBar(title: const Text('Üye')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 24),
        children: [
          Center(
            child: ProfilePhoto(
              name: m.name,
              photoPath: m.photoPath,
              radius: 48,
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              displayName(m.name),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            children: [
              Text(m.role.label, style: theme.textTheme.bodyLarge),
              if (m.role.isStaff)
                RankLabel(medreseId: widget.medrese.id, userId: m.userId),
            ],
          ),
          const SizedBox(height: 24),
          if (widget.medrese.myRole.isStaff && !m.role.isStaff)
            Panel(
              children: [
                NavRow(
                  icon: Icons.psychology,
                  color: Cini.zumrut,
                  title: 'Onu tanı',
                  subtitle: 'Alışkanlıkları, cümle cümle',
                  page: StudentInsightPage(medrese: widget.medrese, student: m),
                ),
              ],
            ),
          Panel(
            children: [
              ListTile(
                leading: const ArchIcon(icon: Icons.event, color: Cini.firuze),
                title: const Text('Katılma tarihi'),
                subtitle: Text(formatDateTime(m.joinedAt)),
              ),
              ListTile(
                leading: const ArchIcon(icon: Icons.forum, color: Cini.firuze),
                title: const Text('Paylaşım sayısı'),
                subtitle: Text(switch (postCount) {
                  AsyncData(value: Ok(:final value)) => '$value',
                  AsyncData(value: Err()) || AsyncError() => '-',
                  _ => '…',
                }),
              ),
            ],
          ),
          if (canChangeRole)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: LoadingButton(
                label: m.role == MemberRole.student
                    ? 'Hocalığa yükselt'
                    : 'Öğrenciliğe düşür',
                loading: _loading,
                onPressed: _changeRole,
              ),
            ),
          if (canChangeRole)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: OutlinedButton(
                onPressed: _loading ? null : _makeOwner,
                child: const Text('Kurucu yap'),
              ),
            ),
        ],
      ),
    );
  }
}
