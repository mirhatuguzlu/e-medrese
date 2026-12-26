import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Medresenin davet kodunu gösterir; öğrenciler bu kodla katılır.
class InviteCodePage extends StatelessWidget {
  /// [medrese]'nin davet kodu sayfası.
  const InviteCodePage({required this.medrese, super.key});

  /// Kodu gösterilen medrese.
  final Medrese medrese;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Davet kodu')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(medrese.name, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            'Öğrencilerin bu kodla medresene katılabilir.',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          Card(
            margin: EdgeInsets.zero,
            color: theme.colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SelectableText(
                  medrese.inviteCode,
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                    letterSpacing: 6,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            icon: const Icon(Icons.copy),
            label: const Text('Kodu kopyala'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: medrese.inviteCode));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(content: Text('Kod kopyalandı.')),
                );
            },
          ),
        ],
      ),
    );
  }
}
