import 'dart:async';
import 'dart:math' as math;

import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/journey_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/journey.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:e_medrese/presentation/features/tasks/student_tasks_section.dart';
import 'package:e_medrese/presentation/widgets/celebration.dart';
import 'package:e_medrese/presentation/widgets/confirm_dialog.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/presentation/widgets/loading_button.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Öğrencinin bir görevi bu dönemin günlerinde işaretlediği sayfa.
///
/// Öğrenci yalnızca bugünü (gece 04:00'e kadar dünü de) değiştirir; geçen
/// günler salt okunur. Hoca [studentId] ile açınca dönemin bugüne kadarki
/// bütün günlerini düzeltir. İşaretlenmeyen gün puan getirmez.
class TaskPage extends ConsumerStatefulWidget {
  /// [task] sayfası.
  const TaskPage({
    required this.medrese,
    required this.task,
    required this.program,
    this.studentId,
    super.key,
  });

  /// Medrese.
  final Medrese medrese;

  /// Görev.
  final TaskDefinition task;

  /// Medresenin programı.
  final TaskProgram program;

  /// Hoca düzeltirken öğrencinin kimliği; `null` ise giriş yapan öğrenci.
  final String? studentId;

  @override
  ConsumerState<TaskPage> createState() => _TaskPageState();
}

class _TaskPageState extends ConsumerState<TaskPage> {
  /// Son yüklenen girdiler; yenileme hata verirse ekrandakiler silinmesin.
  List<TaskEntry>? _entries;

  bool get _byStudent => widget.studentId == null;

  String get _student =>
      widget.studentId ?? ref.read(sessionProvider).valueOrNull?.user.id ?? '';

  num? _valueOf(DateTime day) => _entries
      ?.where(
        (e) =>
            e.taskId == widget.task.id &&
            e.studentId == _student &&
            e.day == day &&
            e.item == 0,
      )
      .firstOrNull
      ?.value;

  /// Sayfa ya da haftalık sayıyı yazar; yazılamadıysa `false`. Bu kayıtla
  /// haftalık hedefe ilk kez ulaşan öğrenci kutlanır.
  Future<bool> _save(DateTime day, num? value, {bool quiet = false}) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final task = widget.task;
    final key = (
      medreseId: widget.medrese.id,
      periodStart: widget.program.periodStart(ref.read(todayProvider)),
    );
    final before = taskTotal(task, _student, _entries ?? const []);
    final after = before - (_valueOf(day) ?? 0) + (value ?? 0);
    final result = await container
        .read(taskRepositoryProvider)
        .setEntry(
          medreseId: widget.medrese.id,
          studentId: _student,
          taskId: task.id,
          day: day,
          item: 0,
          value: value,
        );
    if (result case Err(:final error)) {
      if (mounted) context.showMessage(error.message);
      return false;
    }
    container
      ..invalidate(periodEntriesProvider(key))
      ..invalidate(myEntriesProvider);
    if (!mounted) return true;
    await container.read(periodEntriesProvider(key).future);
    if (mounted &&
        !quiet &&
        _byStudent &&
        before < task.target &&
        after >= task.target) {
      await celebrate(
        context,
        title: 'Haftalık hedefin tamam',
        message: task.kind == TaskKind.pages
            ? 'Bu hafta ${formatPoints(after)} sayfa okudun. '
                  'Allah ilmini artırsın.'
            : 'Allah kabul etsin.',
      );
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final program = widget.program;
    final today = ref.watch(todayProvider);
    ref.watch(sessionProvider);
    final periodStart = program.periodStart(today);
    final firstWritable = ref.watch(firstWritableDayProvider);
    bool canEdit(DateTime day) =>
        !day.isAfter(today) &&
        (!_byStudent ||
            !day.isBefore(
              firstWritable.isAfter(today) ? today : firstWritable,
            ));
    final value = ref.watch(
      periodEntriesProvider((
        medreseId: widget.medrese.id,
        periodStart: periodStart,
      )),
    );
    if (value case AsyncData(value: Ok(value: final list))) _entries = list;
    final entries = _entries;

    return Scaffold(
      appBar: AppBar(title: Text(task.title)),
      body: !task.selfMarked
          ? const _TeacherMarks()
          : entries == null
          ? Center(
              child: switch (value) {
                AsyncData(value: Err(:final error)) => Text(error.message),
                _ => const CircularProgressIndicator(),
              },
            )
          : switch (task.kind) {
              TaskKind.pages => _PagesBody(
                task: task,
                days: program.periodDays(today).where(task.isOn).toList(),
                today: today,
                canEdit: canEdit,
                valueOf: _valueOf,
                total: taskTotal(task, _student, entries),
                daysLeft: 7 - today.difference(periodStart).inDays,
                byStudent: _byStudent,
                onSave: _save,
              ),
              TaskKind.weekly => _WeeklyBody(
                task: task,
                // Haftalık görev dönemin ilk gününe tek girdi olarak yazılır.
                value: _valueOf(periodStart) ?? 0,
                byStudent: _byStudent,
                onSave: (n) => _save(periodStart, n == 0 ? null : n),
              ),
              _ => _checks(today, periodStart, canEdit, entries),
            },
    );
  }

  Widget _checks(
    DateTime today,
    DateTime periodStart,
    bool Function(DateTime) canEdit,
    List<TaskEntry> entries,
  ) {
    final theme = Theme.of(context);
    final days = widget.program
        .periodDays(today)
        .where(widget.task.isOn)
        .toList();
    // Bugün en üstte; geçen günler yeniden eskiye.
    final open = days.where((d) => !d.isAfter(today)).toList().reversed;
    final coming = days.where((d) => d.isAfter(today));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        for (final day in open)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
              child: Column(
                children: [
                  Row(
                    children: [
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          _dayLabel(day, today),
                          style: day == today
                              ? theme.textTheme.titleLarge
                              : theme.textTheme.titleMedium,
                        ),
                      ),
                      if (!canEdit(day)) const _Lock(),
                    ],
                  ),
                  const SizedBox(height: 6),
                  KandilRow(
                    medrese: widget.medrese,
                    task: widget.task,
                    day: day,
                    periodStart: periodStart,
                    studentId: _student,
                    entries: entries,
                    enabled: canEdit(day),
                    celebrates: _byStudent,
                  ),
                ],
              ),
            ),
          ),
        // Namazda her gün aynı; yalnız belli günlerin görevinde yazılır.
        if (widget.task.weekdays != null)
          for (final day in coming)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                title: Text(formatDay(day)),
                subtitle: const Text('Bu gün henüz gelmedi.'),
              ),
            ),
        if (_byStudent) const _Footnote(),
      ],
    );
  }
}

String _dayLabel(DateTime day, DateTime today) =>
    day == today ? '${formatDay(day)} (bugün)' : formatDay(day);

class _Lock extends StatelessWidget {
  const _Lock();

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Bu gün geçti; değiştirilemez.',
    child: Icon(
      Icons.lock_outline,
      size: 18,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}

class _Footnote extends StatelessWidget {
  const _Footnote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
      child: Text(
        'Geçen günler kilitlidir; bir yanlışlık varsa hocana söyle. '
        'Puanın dönem bitince haftalık yıldızında açıklanır.',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Öğrencinin işaretlemediği görev (uyum).
class _TeacherMarks extends StatelessWidget {
  const _TeacherMarks();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ArchIcon(icon: Icons.handshake, color: Cini.zeytin, size: 88),
          const SizedBox(height: 24),
          Text(
            'Bu puanı hocan verir; sen işaretlemezsin. Puanın ve hocanın '
            'notu dönem bitince haftalık yıldızında açıklanır.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    ),
  );
}

/// Bir günün kutuları kandil olarak; dokununca hemen yanar, kaydedilemezse
/// geri söner.
class KandilRow extends ConsumerStatefulWidget {
  /// [task]'in [day] günündeki kandilleri.
  const KandilRow({
    required this.medrese,
    required this.task,
    required this.day,
    required this.periodStart,
    required this.studentId,
    required this.entries,
    this.enabled = true,
    this.celebrates = true,
    this.sentence,
    super.key,
  });

  /// Medrese.
  final Medrese medrese;

  /// Kutulu görev.
  final TaskDefinition task;

  /// Gün.
  final DateTime day;

  /// Günün döneminin ilk günü.
  final DateTime periodStart;

  /// Öğrenci.
  final String studentId;

  /// Dönemin girdileri.
  final List<TaskEntry> entries;

  /// Değiştirilebilir mi.
  final bool enabled;

  /// Son kandil yanınca kutlansın mı (hocada hayır).
  final bool celebrates;

  /// Yanan kandil sayısına göre altta yazan cümle.
  final String Function(int lit)? sentence;

  @override
  ConsumerState<KandilRow> createState() => _KandilRowState();
}

class _KandilRowState extends ConsumerState<KandilRow> {
  /// Sunucudan dönmesi beklenen dokunuşlar.
  final _pending = <int, bool>{};

  /// Yazılar sırayla gider; aç-kapa ters sırada ulaşmasın.
  Future<void> _queue = Future.value();
  int _writes = 0;

  @override
  void didUpdateWidget(KandilRow old) {
    super.didUpdateWidget(old);
    if (old.day != widget.day) _pending.clear();
  }

  bool _lit(int item) =>
      _pending[item] ??
      widget.entries.any(
        (e) =>
            e.taskId == widget.task.id &&
            e.studentId == widget.studentId &&
            e.day == widget.day &&
            e.item == item,
      );

  int get _count => [
    for (var i = 0; i < widget.task.items.length; i++)
      if (_lit(i)) i,
  ].length;

  Future<void> _toggle(int item) async {
    final on = !_lit(item);
    final w = widget;
    final container = ProviderScope.containerOf(context, listen: false);
    unawaited(
      on ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick(),
    );
    setState(() => _pending[item] = on);
    _writes++;
    final write = _queue.then(
      (_) => container
          .read(taskRepositoryProvider)
          .setEntry(
            medreseId: w.medrese.id,
            studentId: w.studentId,
            taskId: w.task.id,
            day: w.day,
            item: item,
            value: on ? 1 : null,
          ),
    );
    _queue = write;
    final result = await write;
    _writes--;
    if (result case Err(:final error) when mounted) {
      if (_pending[item] == on) setState(() => _pending.remove(item));
      context.showMessage(error.message);
    }
    if (_writes > 0) return;

    final key = (medreseId: w.medrese.id, periodStart: w.periodStart);
    container
      ..invalidate(periodEntriesProvider(key))
      ..invalidate(myEntriesProvider);
    if (!mounted) return;
    final items = w.task.items.length;
    if (result is Ok && on && w.celebrates && items > 1 && _count == items) {
      unawaited(
        celebrate(
          context,
          title: 'Bütün kandillerin yandı',
          message: w.task.id == 'namaz'
              ? 'Beş vakit tamam. Allah kabul etsin.'
              : 'Allah kabul etsin.',
        ),
      );
    }
    final fresh = await container.read(periodEntriesProvider(key).future);
    // Yenilenmediyse ya da bu arada yeniden dokunulduysa ekrandaki kalır.
    if (mounted && _writes == 0 && fresh is Ok) setState(_pending.clear);
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.task.items;
    final sentence = widget.sentence;
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: _Lamp(
                  label: items[i],
                  lit: _lit(i),
                  onTap: widget.enabled ? () => _toggle(i) : null,
                ),
              ),
          ],
        ),
        if (sentence != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
            child: Text(
              sentence(_count),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
      ],
    );
  }
}

/// Dokunulan kandil ve altında adı.
class _Lamp extends StatelessWidget {
  const _Lamp({required this.label, required this.lit, required this.onTap});

  final String label;
  final bool lit;

  /// `null` ise kilitli.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      toggled: lit,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.field),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
          child: Column(
            children: [
              Kandil(
                lit: lit,
                size: 40,
                color: onTap == null ? colors.outlineVariant : null,
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: lit ? colors.onSurface : colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Haftalık görev: kaç kez bitirildiyse o kadar kandil yanar.
class _WeeklyBody extends StatefulWidget {
  const _WeeklyBody({
    required this.task,
    required this.value,
    required this.byStudent,
    required this.onSave,
  });

  final TaskDefinition task;
  final num value;
  final bool byStudent;
  final Future<bool> Function(int n) onSave;

  @override
  State<_WeeklyBody> createState() => _WeeklyBodyState();
}

class _WeeklyBodyState extends State<_WeeklyBody> {
  int? _pending;

  Future<void> _set(int n) async {
    // Önceki seçim yazılırken gelen dokunuş sırayı bozmasın.
    if (_pending != null) return;
    unawaited(HapticFeedback.mediumImpact());
    setState(() => _pending = n);
    await widget.onSave(n);
    if (mounted) setState(() => _pending = null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = _pending ?? widget.value;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 20, 12, 20),
            child: Column(
              children: [
                Text(
                  widget.byStudent
                      ? 'Bu hafta kaç kez bitirdin?'
                      : 'Bu hafta kaç kez bitirdi?',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    for (var n = 1; n <= widget.task.cap; n++)
                      Expanded(
                        child: _Lamp(
                          label: '$n kez',
                          lit: count >= n,
                          // Seçili sayıya yeniden dokunmak işareti kaldırır.
                          onTap: () => _set(count == n ? 0 : n),
                        ),
                      ),
                  ],
                ),
                if (widget.byStudent) ...[
                  const SizedBox(height: 12),
                  Text(
                    switch (count) {
                      0 => 'Bitirdiğinde sayısına dokun, kandili yansın.',
                      _ => 'Bu hafta $count kez bitirdin. Allah kabul etsin.',
                    },
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                ],
              ],
            ),
          ),
        ),
        if (widget.byStudent)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 0),
            child: Text(
              'Hafta bitene kadar değiştirebilirsin. Puanın dönem bitince '
              'haftalık yıldızında açıklanır.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

/// Sayfa görevi: haftalık hedefe doğru dolan kitap ve seçili günün sayfası.
///
/// Kaydet'e basılmasa da yazılan kaybolmaz: başka güne geçerken, sayfadan
/// çıkarken ve uygulama arka plana giderken kaydedilir.
class _PagesBody extends StatefulWidget {
  const _PagesBody({
    required this.task,
    required this.days,
    required this.today,
    required this.canEdit,
    required this.valueOf,
    required this.total,
    required this.daysLeft,
    required this.byStudent,
    required this.onSave,
  });

  final TaskDefinition task;
  final List<DateTime> days;
  final DateTime today;
  final bool Function(DateTime day) canEdit;
  final num? Function(DateTime day) valueOf;

  /// Kaydedilmiş dönem toplamı.
  final num total;

  /// Bugün dahil dönemin kalan günü.
  final int daysLeft;
  final bool byStudent;
  final Future<bool> Function(DateTime day, num? value, {bool quiet}) onSave;

  @override
  State<_PagesBody> createState() => _PagesBodyState();
}

class _PagesBodyState extends State<_PagesBody> {
  /// Veritabanının kabul ettiği en yüksek günlük sayfa.
  static const _max = 1000;

  /// Düzenlenen gün; hiçbir gün açık değilse `null`.
  late DateTime? _day = widget.days.where(widget.canEdit).lastOrNull;

  /// Kaydedilmemiş sayı; dokunulmadıysa `null`.
  num? _draft;
  Future<bool>? _running;
  late final _text = TextEditingController(text: formatPoints(_saved));
  late final AppLifecycleListener _lifecycle;

  num get _saved => switch (_day) {
    final day? => widget.valueOf(day) ?? 0,
    null => 0,
  };
  num get _shown => _draft ?? _saved;
  bool get _dirty => _shown != _saved;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onPause: () => unawaited(_save(quiet: true)),
    );
  }

  @override
  void didUpdateWidget(_PagesBody old) {
    super.didUpdateWidget(old);
    final saved = formatPoints(_saved);
    if (_draft == null && _text.text != saved) _text.text = saved;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _text.dispose();
    super.dispose();
  }

  void _set(num value) {
    final v = value.clamp(0, _max);
    unawaited(HapticFeedback.selectionClick());
    setState(() => _draft = v);
    _text.text = formatPoints(v);
  }

  void _typed(String text) {
    final v = int.tryParse(text) ?? 0;
    if (v > _max) return _set(v);
    setState(() => _draft = v);
  }

  Future<bool> _save({bool quiet = false}) async {
    await _running;
    final day = _day;
    if (!mounted || day == null || !_dirty) return true;
    final value = _shown;
    final run = widget.onSave(day, value == 0 ? null : value, quiet: quiet);
    setState(() {
      _running = run;
    });
    final ok = await run;
    if (mounted) {
      setState(() {
        _running = null;
        if (!_dirty) _draft = null;
      });
    }
    return ok;
  }

  Future<void> _select(DateTime day) async {
    if (!await _save() || !mounted) return;
    setState(() {
      _day = day;
      _draft = null;
    });
    _text.text = formatPoints(_saved);
  }

  Future<void> _leave() async {
    final navigator = Navigator.of(context);
    if (await _save() ||
        (mounted &&
            await confirm(
              context,
              title: 'Kaydedilemedi',
              message: 'Yazdığın sayfa kaydedilemedi. Yine de çıkılsın mı?',
              action: 'Çık',
            ))) {
      if (mounted) navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final task = widget.task;
    final total = widget.total - _saved + _shown;
    final day = _day;
    return PopScope(
      canPop: !_dirty && _running == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: ListView(
        padding: const EdgeInsets.only(top: 4, bottom: 32),
        children: [
          Center(
            child: _Book(
              progress: (total / task.target).clamp(0, 1).toDouble(),
              color: taskColor(task.id),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
            child: Text(
              widget.byStudent
                  ? readingSentence(
                      total: total,
                      target: task.target,
                      daysLeft: widget.daysLeft,
                    )
                  : 'Bu hafta ${formatPoints(total)} sayfa işaretli. '
                        'Haftalık hedef ${formatPoints(task.target)} sayfa.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
          ),
          if (day != null)
            Panel(
              title: day == widget.today
                  ? 'Bugün kaç sayfa?'
                  : '${formatDay(day)}, kaç sayfa?',
              children: [_editor(theme)],
            ),
          Panel(
            title: 'Gün gün',
            children: [
              for (final d in widget.days)
                if (!d.isAfter(widget.today))
                  ListTile(
                    title: Text(_dayLabel(d, widget.today)),
                    selected: d == day,
                    onTap: widget.canEdit(d) && d != day
                        ? () => _select(d)
                        : null,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _pages(d == day ? _shown : widget.valueOf(d) ?? 0),
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 18,
                          child: !widget.canEdit(d)
                              ? const _Lock()
                              : d == day
                              ? null
                              : Icon(Icons.edit, size: 18, color: muted),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
          if (widget.byStudent)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: _Footnote(),
            ),
        ],
      ),
    );
  }

  static String _pages(num n) => '${formatPoints(n)} sayfa';

  Widget _editor(ThemeData theme) {
    final value = _shown;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        children: [
          Row(
            children: [
              IconButton.filledTonal(
                tooltip: 'Bir sayfa azalt',
                iconSize: 28,
                constraints: const BoxConstraints.tightFor(
                  width: 56,
                  height: 56,
                ),
                onPressed: value > 0 ? () => _set(_shown - 1) : null,
                icon: const Icon(Icons.remove),
              ),
              Expanded(
                child: Column(
                  children: [
                    Semantics(
                      label: 'Okunan sayfa',
                      child: TextField(
                        controller: _text,
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(4),
                        ],
                        style: theme.textTheme.displayMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                        ),
                        decoration: const InputDecoration(
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                        // Yazınca eskisinin yerine geçsin.
                        onTap: () => _text.selection = TextSelection(
                          baseOffset: 0,
                          extentOffset: _text.text.length,
                        ),
                        onChanged: _typed,
                        onSubmitted: (_) => unawaited(_save()),
                        onTapOutside: (_) => FocusScope.of(context).unfocus(),
                      ),
                    ),
                    Text('sayfa', style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
              IconButton.filled(
                tooltip: 'Bir sayfa ekle',
                iconSize: 28,
                constraints: const BoxConstraints.tightFor(
                  width: 56,
                  height: 56,
                ),
                onPressed: () => _set(_shown + 1),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final n in const [5, 10])
                ActionChip(
                  label: Text('+$n'),
                  tooltip: '$n sayfa ekle',
                  onPressed: () => _set(_shown + n),
                ),
              for (final p in widget.task.presets)
                ChoiceChip(
                  label: Text(p.label),
                  selected: value == p.pages,
                  onSelected: (on) => _set(on ? p.pages : 0),
                ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: _dirty || _running != null
                ? LoadingButton(
                    label: 'Kaydet',
                    loading: _running != null,
                    onPressed: () => unawaited(_save()),
                  )
                : FilledButton(
                    onPressed: null,
                    child: Text(value > 0 ? 'Kaydedildi' : 'Kaydet'),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Hedefe yaklaştıkça satırları dolan, ayracı uzayan açık kitap.
class _Book extends StatelessWidget {
  const _Book({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: progress),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 500),
    curve: Curves.easeOutCubic,
    builder: (context, v, _) => CustomPaint(
      size: const Size(230, 158),
      painter: _BookPainter(v, color),
    ),
  );
}

class _BookPainter extends CustomPainter {
  _BookPainter(this.v, this.color);

  final double v;
  final Color color;

  static const _lines = 7;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    // Alttaki pay ayracın uzayacağı yer.
    final h = s.height - 26;
    final mid = w / 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, h * 0.12, w, h * 0.88),
        const Radius.circular(12),
      ),
      Paint()..color = color,
    );

    // Ayraç sayfaların altından çıkar.
    final ribbon = h - 4 + 26 * v;
    canvas.drawPath(
      Path()
        ..moveTo(mid - 7, h * 0.5)
        ..lineTo(mid + 7, h * 0.5)
        ..lineTo(mid + 7, ribbon)
        ..lineTo(mid, ribbon - 7)
        ..lineTo(mid - 7, ribbon)
        ..close(),
      Paint()..color = Cini.altin,
    );

    for (final side in [-1.0, 1.0]) {
      double x(double t) => mid + side * t * (mid - 9);
      final page = Path()
        ..moveTo(mid, h * 0.14)
        ..cubicTo(x(0.3), 0, x(0.7), h * 0.02, x(1), h * 0.1)
        ..lineTo(x(1), h * 0.9)
        ..cubicTo(x(0.7), h * 0.82, x(0.3), h * 0.8, mid, h * 0.94)
        ..close();
      canvas
        ..drawPath(page, Paint()..color = const Color(0xFFFFFBF0))
        ..drawPath(
          page,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = const Color(0xFFDCD3BC),
        );
      for (var i = 0; i < _lines; i++) {
        final y = h * (0.19 + i * 0.085);
        // Sol sayfa önce, satırlar yukarıdan aşağı dolar.
        final index = (side < 0 ? 0 : _lines) + i;
        final fill = (v * _lines * 2 - index).clamp(0.0, 1.0);
        final from = Offset(side < 0 ? x(0.86) : x(0.16), y);
        final to = Offset(side < 0 ? x(0.16) : x(0.86), y);
        final line = Paint()
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(from, to, line..color = const Color(0xFFEAE3D0));
        if (fill > 0) {
          canvas.drawLine(
            from,
            Offset(from.dx + (to.dx - from.dx) * math.max(fill, 0.02), y),
            line..color = color,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_BookPainter old) => old.v != v || old.color != color;
}
