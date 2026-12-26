import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/domain/entities/course.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/presentation/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Kursu bitirenin belgesi: kim, hangi kursu, ne zaman bitirdi. [icazet]
/// verilirse hocanın onayladığı icazettir; yoksa tamamlama belgesidir.
class CertificatePage extends ConsumerWidget {
  /// Bitmiş [progress] kursunun belgesi.
  const CertificatePage({
    required this.progress,
    this.icazet,
    this.medreseName = '',
    super.key,
  });

  /// Kurs ve ilerlemesi (bitmiş olmalı).
  final CourseProgress progress;

  /// Hocanın onayladığı icazet; yoksa tamamlama belgesi.
  final IcazetRequest? icazet;

  /// İcazetin verildiği medrese.
  final String medreseName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final course = progress.course;
    final name = currentUserName(ref);
    final icazet = this.icazet;
    final date = icazet?.decidedAt ?? progress.lastCompleted;
    final title = icazet == null ? 'Tamamlama belgesi' : 'İcazet';
    final duration = course.durationSeconds;
    return Scaffold(
      appBar: AppBar(title: Text(icazet == null ? 'Belgen' : 'İcazetin')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          CustomPaint(
            painter: _FramePainter(scheme.surfaceContainerLow),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 40, 28, 36),
              child: Column(
                children: [
                  // Kemerin tepesinden sarkan kandil.
                  const Kandil(lit: true, size: 56),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: scheme.tertiary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    displayName(name),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  Text("Online Medrese'deki", style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 4),
                  Text(
                    course.title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    icazet == null
                        ? 'kursunun bütün derslerini tamamladı.'
                        : 'kursunu tamamladı; hocası icazetini onayladı.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 24),
                  const Divider(color: Cini.altin),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 24,
                    runSpacing: 12,
                    children: [
                      _Info(label: 'Ders', value: '${course.lessons.length}'),
                      if (duration > 0)
                        _Info(label: 'Süre', value: formatLength(duration)),
                      if (date != null)
                        _Info(
                          label: 'Tarih',
                          value: DateFormat('dd.MM.yyyy').format(date),
                        ),
                      if (course.teacher.isNotEmpty)
                        _Info(label: 'Dersi veren', value: course.teacher),
                      if (icazet != null && icazet.decidedByName.isNotEmpty)
                        _Info(
                          label: 'İcazet veren',
                          value: displayName(icazet.decidedByName),
                        ),
                      if (medreseName.isNotEmpty)
                        _Info(label: 'Medrese', value: medreseName),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            [
              if (icazet != null)
                'Belge no: ${icazet.id.substring(0, 8).toUpperCase()}',
              _disclaimer,
            ].join('\n'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Belgenin çerçevesi: tepesi sivri kemer, içinde ikinci ince altın çizgi.
class _FramePainter extends CustomPainter {
  _FramePainter(this.fill);

  final Color fill;

  Path _arch(Rect r) {
    // Kemer genişliğe göre; belge uzadıkça tepe sivrilmesin.
    final spring = r.top + r.width * 0.3;
    final half = r.width / 2;
    return Path()
      ..moveTo(r.center.dx, r.top)
      ..cubicTo(
        r.center.dx + half * 0.4,
        r.top + r.width * 0.09,
        r.right,
        r.top + r.width * 0.1,
        r.right,
        spring,
      )
      ..lineTo(r.right, r.bottom)
      ..lineTo(r.left, r.bottom)
      ..lineTo(r.left, spring)
      ..cubicTo(
        r.left,
        r.top + r.width * 0.1,
        r.center.dx - half * 0.4,
        r.top + r.width * 0.09,
        r.center.dx,
        r.top,
      )
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final outer = (Offset.zero & size).deflate(1.5);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..color = Cini.altin;
    canvas
      ..drawPath(_arch(outer), Paint()..color = fill)
      ..drawPath(_arch(outer), line..strokeWidth = 3)
      ..drawPath(_arch(outer.deflate(9)), line..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.fill != fill;
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(label, style: theme.textTheme.bodyMedium),
        Text(
          value,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium,
        ),
      ],
    );
  }
}

const _disclaimer =
    'Bu belge uygulama içinde kursu bitirdiğini gösterir; resmî bir diploma '
    'ya da sertifika değildir.';
