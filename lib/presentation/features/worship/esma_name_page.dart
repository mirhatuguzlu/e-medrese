import 'package:e_medrese/core/constants/esma.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/presentation/widgets/panel.dart';
import 'package:flutter/material.dart';

/// Tek bir isim: büyük yazılışı, okunuşu ve anlamı.
class EsmaNamePage extends StatelessWidget {
  /// Sayfa.
  const EsmaNamePage({required this.number, required this.name, super.key});

  /// Sırası (1–99).
  final int number;

  /// İsim.
  final Esma name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(name.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        children: [
          Center(
            child: SizedBox(
              width: 260,
              height: 300,
              child: DecoratedBox(
                decoration: const ShapeDecoration(
                  color: Cini.yesil,
                  shape: ArchBorder(),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      name.arabic,
                      locale: const Locale('ar'),
                      textDirection: TextDirection.rtl,
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(
                        fontSize: 64,
                        height: 1.6,
                        color: Cini.alev,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            name.name,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineLarge,
          ),
          const SizedBox(height: 8),
          Text(
            name.meaning,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(fontSize: 19),
          ),
          const SizedBox(height: 16),
          Text(
            '99 ismin $number. sırasında',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
