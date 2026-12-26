import 'dart:async';

import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/chat_repository.dart';
import 'package:e_medrese/data/repositories/notification_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/chat.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/domain/entities/task.dart';
import 'package:e_medrese/presentation/features/report/report_page.dart';
import 'package:e_medrese/presentation/widgets/confirm_dialog.dart';
import 'package:e_medrese/presentation/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Bir hoca ile bir öğrencinin sohbeti.
class ChatPage extends ConsumerStatefulWidget {
  /// Sayfa.
  const ChatPage({
    required this.medrese,
    required this.otherId,
    required this.otherName,
    this.draft = '',
    super.key,
  });

  /// Medrese.
  final Medrese medrese;

  /// Karşı taraf.
  final String otherId;

  /// Karşı tarafın adı.
  final String otherName;

  /// Yazı alanında hazır gelen metin.
  final String draft;

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  late final _text = TextEditingController(text: widget.draft);
  late final AppLifecycleListener _lifecycle;

  /// Sohbet açılana kadar `null`.
  String? _chatId;
  String? _openError;
  String? _sendError;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    // Arka plandayken gelenler, geri dönünce okunmuş sayılır.
    _lifecycle = AppLifecycleListener(onResume: _markRead);
    unawaited(_open());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final result = await ref
        .read(chatRepositoryProvider)
        .open(medreseId: widget.medrese.id, otherId: widget.otherId);
    if (!mounted) return;
    setState(() {
      _chatId = result.valueOrNull;
      _openError = result.errorOrNull?.message;
    });
  }

  Future<void> _markRead() async {
    final id = _chatId;
    if (id == null || !mounted) return;
    // Sayfadan hemen çıkılsa da rozetler tazelensin.
    final container = ProviderScope.containerOf(context, listen: false);
    await ref.read(chatRepositoryProvider).markRead(id);
    container
      ..invalidate(chatsProvider(widget.medrese.id))
      ..invalidate(unreadCountProvider);
  }

  /// Sohbet açılınca ve ekran görünürken yeni mesaj gelince okundu sayar.
  void _onMessages(
    AsyncValue<List<ChatMessage>>? before,
    AsyncValue<List<ChatMessage>> now,
  ) {
    final newest = now.valueOrNull?.firstOrNull;
    if (newest == null) return;
    final old = before?.valueOrNull;
    if (old != null &&
        (newest.senderId != widget.otherId ||
            newest.id == old.firstOrNull?.id)) {
      return;
    }
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == null || state == AppLifecycleState.resumed) {
      unawaited(_markRead());
    }
  }

  Future<void> _send() async {
    final id = _chatId;
    final sent = _text.text;
    if (id == null || sent.trim().isEmpty) return;
    setState(() {
      _sending = true;
      _sendError = null;
    });
    final result = await ref.read(chatRepositoryProvider).send(id, sent);
    if (!mounted) return;
    setState(() => _sending = false);
    switch (result) {
      case Ok():
        // Gönderilirken yazılmaya devam edilen kısım kalsın.
        final rest = _text.text.startsWith(sent)
            ? _text.text.substring(sent.length)
            : _text.text;
        _text.value = TextEditingValue(
          text: rest,
          selection: TextSelection.collapsed(offset: rest.length),
        );
        ref.invalidate(chatsProvider(widget.medrese.id));
      case Err(:final error):
        // Alttan çıkan bildirim Gönder düğmesini kapatırdı.
        setState(() => _sendError = error.message);
    }
  }

  Future<void> _delete(ChatMessage m) async {
    if (!await confirm(
      context,
      title: 'Mesajı sil',
      message: 'Mesaj ikinizden de silinsin mi?',
      action: 'Sil',
    )) {
      return;
    }
    final result = await ref.read(chatRepositoryProvider).deleteMessage(m.id);
    if (!mounted) return;
    switch (result) {
      case Ok():
        ref
          // Süzülmüş canlı akış silinen satırı bildirmez.
          ..invalidate(messagesProvider(_chatId!))
          ..invalidate(chatsProvider(widget.medrese.id));
      case Err(:final error):
        context.showMessage(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = _chatId;
    final error = _openError;
    if (id != null) ref.listen(messagesProvider(id), _onMessages);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            MemberPhoto(
              medreseId: widget.medrese.id,
              userId: widget.otherId,
              name: widget.otherName,
              radius: 18,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                displayName(widget.otherName),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: id != null
                ? _messages(id)
                : error == null
                ? const Center(child: CircularProgressIndicator())
                : _Retry(
                    message: error,
                    onRetry: () {
                      setState(() => _openError = null);
                      unawaited(_open());
                    },
                  ),
          ),
          _input(),
        ],
      ),
    );
  }

  Widget _messages(String id) {
    final value = ref.watch(messagesProvider(id));
    final messages = value.valueOrNull;
    final retry = _Retry(
      message: 'Mesajlar güncellenemiyor.',
      onRetry: () => ref.invalidate(messagesProvider(id)),
    );
    if (messages == null) {
      return value.hasError
          ? retry
          : const Center(child: CircularProgressIndicator());
    }
    final today = dateOnly(ref.watch(todayProvider));
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            reverse: true,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
            itemCount: messages.length + 1,
            itemBuilder: (context, i) {
              if (i == messages.length) return const _PrivacyLine();
              final m = messages[i];
              final day = dateOnly(m.createdAt);
              // Liste yeniden eskiye: gün, bir sonraki (eski) mesajla değişir.
              final firstOfDay =
                  i == messages.length - 1 ||
                  dateOnly(messages[i + 1].createdAt) != day;
              return Column(
                key: ValueKey(m.id),
                children: [
                  if (firstOfDay) _DayLine(day: day, today: today),
                  _Bubble(
                    message: m,
                    mine: m.senderId != widget.otherId,
                    onAction: m.senderId != widget.otherId
                        ? () => _delete(m)
                        : () => context.push(ReportPage(messageId: m.id)),
                  ),
                ],
              );
            },
          ),
        ),
        // Eski mesajlar ve yazılan metin yerinde kalır.
        if (value.hasError) retry,
      ],
    );
  }

  Widget _input() => Material(
    color: Theme.of(context).colorScheme.surfaceContainer,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _text,
                decoration: InputDecoration(
                  hintText: 'Mesaj yaz',
                  errorText: _sendError,
                  errorMaxLines: 3,
                ),
                textCapitalization: TextCapitalization.sentences,
                keyboardType: TextInputType.multiline,
                inputFormatters: [LengthLimitingTextInputFormatter(5000)],
                minLines: 1,
                maxLines: 5,
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Gönder',
              style: IconButton.styleFrom(minimumSize: const Size(50, 50)),
              icon: const Icon(Icons.send),
              onPressed: _sending || _chatId == null ? null : _send,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Tek mesaj; kendi mesajına dokununca silinir, karşınınki şikayet edilir.
class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.message,
    required this.mine,
    required this.onAction,
  });

  final ChatMessage message;
  final bool mine;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    const r = Radius.circular(18);
    const small = Radius.circular(4);
    final color = mine ? c.onPrimary : c.onSurface;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          if (mine) const SizedBox(width: 48),
          Flexible(
            child: Semantics(
              onTapHint: mine ? 'mesajı sil' : null,
              onLongPressHint: mine ? 'mesajı sil' : 'mesajı şikayet et',
              child: Material(
                color: mine ? c.primary : c.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.only(
                    topLeft: r,
                    topRight: r,
                    bottomLeft: mine ? r : small,
                    bottomRight: mine ? small : r,
                  ),
                  side: mine
                      ? BorderSide.none
                      : BorderSide(color: c.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: mine ? onAction : null,
                  onLongPress: onAction,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 9, 14, 7),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          message.body,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: color,
                          ),
                        ),
                        Text(
                          DateFormat('HH:mm').format(message.createdAt),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: color.withValues(alpha: 0.75),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (!mine)
            IconButton(
              tooltip: 'Şikayet et',
              iconSize: 18,
              color: c.onSurfaceVariant,
              icon: const Icon(Icons.flag_outlined),
              onPressed: onAction,
            ),
        ],
      ),
    );
  }
}

class _DayLine extends StatelessWidget {
  const _DayLine({required this.day, required this.today});

  final DateTime day;
  final DateTime today;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(
      switch (today.difference(day).inDays) {
        0 => 'Bugün',
        1 => 'Dün',
        _ => formatDay(day),
      },
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// Sohbetin başında, en eski mesajın üstünde durur.
class _PrivacyLine extends StatelessWidget {
  const _PrivacyLine();

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      child: Column(
        children: [
          Icon(Icons.lock_outline, size: 20, color: c.onSurfaceVariant),
          const SizedBox(height: 6),
          Text(
            'Bu mesajları yalnız ikiniz görürsünüz. Şikayet edilen mesaj '
            'incelenir.',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Row(
      children: [
        Expanded(child: Text(message)),
        TextButton(onPressed: onRetry, child: const Text('Tekrar dene')),
      ],
    ),
  );
}
