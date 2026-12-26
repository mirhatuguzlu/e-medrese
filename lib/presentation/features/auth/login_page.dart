import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/domain/entities/prayer.dart';
import 'package:e_medrese/presentation/features/legal/legal_text_page.dart';
import 'package:e_medrese/presentation/widgets/sky_scene.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Giriş ekranı; giriş ve kayıt yalnızca Google hesabıyla yapılır.
/// Aydınlatma metni okunduğu onaylanmadan giriş yapılamaz (KVKK m.10).
class LoginPage extends ConsumerStatefulWidget {
  /// Giriş ekranı.
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  bool _loading = false;
  bool _noticeRead = false;

  Future<void> _google() async {
    setState(() => _loading = true);
    final result = await ref.read(authRepositoryProvider).signInWithGoogle();

    // Başarılı girişte oturum akışı bu sayfayı ağaçtan kaldırır.
    if (!mounted) return;
    setState(() => _loading = false);
    final message = result.errorOrNull?.message;
    if (message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        // Saat ve pil simgeleri göğün üstünde okunsun.
        value: SystemUiOverlayStyle.light,
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SkyScene(
                    vakit: roughVakit(DateTime.now()),
                    lights: List.filled(7, true),
                    sceneHeight: box.maxHeight * 0.24,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: box.maxHeight * 0.3,
                      ),
                      child: const SafeArea(bottom: false, child: _Welcome()),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Hesabına giriş yap',
                                style: theme.textTheme.titleLarge,
                              ),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                  ),
                                  icon: const Icon(Icons.privacy_tip_outlined),
                                  label: const Text('Aydınlatma metnini oku'),
                                  onPressed: () => context.push(
                                    const LegalTextPage(
                                      title: 'Aydınlatma metni',
                                      asset: privacyNoticeAsset,
                                    ),
                                  ),
                                ),
                              ),
                              CheckboxListTile(
                                value: _noticeRead,
                                onChanged: (v) =>
                                    setState(() => _noticeRead = v ?? false),
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  'Kişisel verilerimin işlenmesine ilişkin '
                                  'aydınlatma metnini okudum.',
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                              const SizedBox(height: 8),
                              FilledButton(
                                onPressed: _loading || !_noticeRead
                                    ? null
                                    : _google,
                                child: _loading
                                    ? const SizedBox.square(
                                        dimension: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('Google ile devam et'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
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

/// Göğün üstündeki ad ve uygulamanın ne işe yaradığı.
class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    // SkyScene'in içindeki tema: yazılar göğün üstünde beyaz.
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 36, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('e-Medrese', style: text.displaySmall),
          const SizedBox(height: 10),
          Text(
            'Namazını, okumanı ve dersini hocanla birlikte takip et; '
            'yaptığın her iş bir ışık yaksın.',
            style: text.bodyLarge?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
