import 'dart:async';

import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/live_repository.dart';
import 'package:e_medrese/presentation/features/live/live_consent_page.dart';
import 'package:e_medrese/presentation/features/live/live_game_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _codeLength = 5;

/// Hocanın söylediği kodla oyuna girme. Kod tamamlanınca kendiliğinden girer.
class LiveJoinPage extends ConsumerStatefulWidget {
  /// Sayfa.
  const LiveJoinPage({super.key});

  @override
  ConsumerState<LiveJoinPage> createState() => _LiveJoinPageState();
}

class _LiveJoinPageState extends ConsumerState<LiveJoinPage> {
  String _code = '';
  String? _error;
  bool _loading = false;

  void _changed(String text) {
    setState(() {
      _code = text.toUpperCase();
      _error = null;
    });
    if (_code.length == _codeLength) unawaited(_join());
  }

  Future<void> _join() async {
    if (_loading) return;
    setState(() => _loading = true);
    final code = _code;
    final result = await withLiveConsent(
      context,
      () => ref.read(liveRepositoryProvider).join(code),
    );
    if (!mounted) return;
    setState(() => _loading = false);
    switch (result) {
      case Ok(:final value):
        Navigator.of(context).pushReplacement<void, void>(
          MaterialPageRoute(builder: (_) => LiveGamePage(gameId: value)),
        );
      case Err(:final error):
        setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Kodla katıl')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Hocanın ekranındaki 5 karakterlik kodu yaz.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            TextField(
              autofocus: true,
              autocorrect: false,
              enableSuggestions: false,
              readOnly: _loading,
              textAlign: TextAlign.center,
              textCapitalization: TextCapitalization.characters,
              style: theme.textTheme.displaySmall?.copyWith(letterSpacing: 8),
              inputFormatters: [
                FilteringTextInputFormatter.deny(RegExp(r'\s')),
                LengthLimitingTextInputFormatter(_codeLength),
              ],
              decoration: InputDecoration(
                labelText: 'Oyun kodu',
                errorText: _error,
                errorMaxLines: 3,
              ),
              onChanged: _changed,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _code.length == _codeLength && !_loading
                  ? _join
                  : null,
              child: const Text('Katıl'),
            ),
          ],
        ),
      ),
    );
  }
}
