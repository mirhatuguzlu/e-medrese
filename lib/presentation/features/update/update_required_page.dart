import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:e_medrese/presentation/widgets/kandil.dart';
import 'package:e_medrese/services/update_service.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Yeni sürüm çıkınca uygulamanın yerine gösterilen sayfa; güncellenene
/// kadar uygulama kullanılamaz.
class UpdateRequiredPage extends StatelessWidget {
  /// Güncelleme sayfası.
  const UpdateRequiredPage({super.key});

  Future<void> _download(BuildContext context) async {
    final opened = await launchUrl(
      Uri.parse(latestApkUrl),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      context.showMessage('İndirme sayfası açılamadı.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Düz beyaz ekran "uygulama bozuldu" gibi görünüyordu; simgenin yeşili
    // bunun bilinçli bir güncelleme ekranı olduğunu belli eder.
    return Scaffold(
      backgroundColor: Cini.yesil,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: Kandil(lit: true, size: 104)),
                  const SizedBox(height: 32),
                  Text(
                    'Yeni sürüm hazır',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'e-Medrese güncellendi. Kullanmaya devam etmek için yeni '
                    'sürümü indirip kur. Verilerin kaybolmaz.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 32),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Cini.alev,
                      foregroundColor: Cini.yesil,
                    ),
                    icon: const Icon(Icons.download_rounded),
                    label: const Text('Uygulamayı güncelle'),
                    onPressed: () => _download(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
