import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/chat_repository.dart';
import 'package:e_medrese/data/repositories/course_repository.dart';
import 'package:e_medrese/data/repositories/feed_repository.dart';
import 'package:e_medrese/domain/entities/feed.dart';
import 'package:e_medrese/presentation/widgets/loading_button.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bir paylaşımı, yorumu, ders tartışmasındaki yazıyı, kurs değerlendirmesini
/// ya da mesajı şikayet etme sayfası (5651, 5846).
class ReportPage extends ConsumerStatefulWidget {
  /// [postId], [commentId], [lessonCommentId], [reviewId] ya da
  /// [messageId]'den tam biri verilir.
  const ReportPage({
    this.postId,
    this.commentId,
    this.lessonCommentId,
    this.reviewId,
    this.messageId,
    super.key,
  }) : assert(
         (postId != null ? 1 : 0) +
                 (commentId != null ? 1 : 0) +
                 (lessonCommentId != null ? 1 : 0) +
                 (reviewId != null ? 1 : 0) +
                 (messageId != null ? 1 : 0) ==
             1,
         'tam biri verilmeli',
       );

  /// Şikayet edilen paylaşım.
  final String? postId;

  /// Şikayet edilen yorum.
  final String? commentId;

  /// Şikayet edilen ders tartışması yazısı.
  final String? lessonCommentId;

  /// Şikayet edilen kurs değerlendirmesi.
  final String? reviewId;

  /// Şikayet edilen mesaj.
  final String? messageId;

  @override
  ConsumerState<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends ConsumerState<ReportPage> {
  final _note = TextEditingController();
  ReportReason? _reason;
  bool _loading = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final reason = _reason;
    if (reason == null) {
      context.showMessage('Bir neden seç.');
      return;
    }
    setState(() => _loading = true);
    final messageId = widget.messageId;
    final result = messageId != null
        ? await ref
              .read(chatRepositoryProvider)
              .report(messageId: messageId, reason: reason, note: _note.text)
        : widget.postId != null || widget.commentId != null
        ? await ref
              .read(feedRepositoryProvider)
              .report(
                postId: widget.postId,
                commentId: widget.commentId,
                reason: reason,
                note: _note.text,
              )
        : await ref
              .read(courseRepositoryProvider)
              .report(
                lessonCommentId: widget.lessonCommentId,
                reviewId: widget.reviewId,
                reason: reason,
                note: _note.text,
              );
    if (!mounted) return;
    setState(() => _loading = false);
    switch (result) {
      case Ok():
        Navigator.of(context).pop();
        context.showMessage('Şikayetin alındı, incelenecek.');
      case Err(:final error):
        context.showMessage(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Şikayet et')),
      body: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bu içerikte sorun ne?',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text('Şikayetini inceleyip gereğini yaparız.'),
              ],
            ),
          ),
          RadioGroup<ReportReason>(
            groupValue: _reason,
            onChanged: (v) => setState(() => _reason = v),
            child: Panel(
              children: [
                for (final r in ReportReason.values)
                  RadioListTile<ReportReason>(value: r, title: Text(r.label)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _note,
              decoration: const InputDecoration(
                labelText: 'Açıklama (isteğe bağlı)',
              ),
              maxLength: 2000,
              minLines: 2,
              maxLines: 5,
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LoadingButton(
              label: 'Gönder',
              loading: _loading,
              onPressed: _send,
            ),
          ),
        ],
      ),
    );
  }
}
