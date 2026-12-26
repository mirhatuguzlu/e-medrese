import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/consent_repository.dart';
import 'package:e_medrese/presentation/features/legal/task_consent_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ödev ve hatim işaretlemek için güncel rıza eksik mi. Yüklenirken ya da
/// okunamayınca `false`: kuralı zaten sunucu uygular, düğme boşuna saklanmaz.
bool needsTaskConsent(WidgetRef ref) =>
    switch (ref.watch(taskConsentProvider)) {
      AsyncData(value: Ok(:final value)) => !value,
      _ => false,
    };

/// Rıza verilmeden yapılamayan işin yerinde duran açıklama ve rıza bağlantısı.
class ConsentNotice extends StatelessWidget {
  /// [text] neden rıza gerektiğini anlatır.
  const ConsentNotice({required this.text, super.key});

  /// Açıklama.
  final String text;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(text, textAlign: TextAlign.center),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () => context.push(const TaskConsentPage()),
        child: const Text('Rıza sayfasını aç'),
      ),
    ],
  );
}
