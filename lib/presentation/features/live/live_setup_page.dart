import 'dart:math';

import 'package:e_medrese/core/constants/game_quiz.dart';
import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/live_repository.dart';
import 'package:e_medrese/data/repositories/medrese_repository.dart';
import 'package:e_medrese/domain/entities/live_game.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/presentation/features/live/live_consent_page.dart';
import 'package:e_medrese/presentation/features/live/live_game_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Son kandil'in soru sayısı; her konuda en az bu kadar soru vardır.
const _lanternQuestions = 20;

/// Hocanın oyunu kurduğu sayfa.
class LiveSetupPage extends ConsumerStatefulWidget {
  /// [kind] oyununun ayarları.
  const LiveSetupPage({required this.kind, super.key});

  /// Kurulan oyun.
  final LiveKind kind;

  @override
  ConsumerState<LiveSetupPage> createState() => _LiveSetupPageState();
}

class _LiveSetupPageState extends ConsumerState<LiveSetupPage> {
  final Set<QuizTopic> _topics = {...QuizTopic.values};
  int _count = 10;
  int _seconds = 20;
  int _rounds = 3;
  bool _plays = false;
  String? _medreseId;
  bool _loading = false;

  bool get _quiz => widget.kind != LiveKind.casus;

  Future<void> _open(String medreseId) async {
    setState(() => _loading = true);
    final random = Random();
    final content = switch (widget.kind) {
      LiveKind.yarisma => quizContent(_topics, _count, random),
      LiveKind.sonKandil => quizContent(_topics, _lanternQuestions, random),
      LiveKind.casus => spyContent(_rounds, random),
    };
    final result = await withLiveConsent(
      context,
      () => ref
          .read(liveRepositoryProvider)
          .create(
            medreseId: medreseId,
            kind: widget.kind,
            plays: _plays,
            seconds: _quiz ? _seconds : 0,
            content: content,
          ),
    );
    if (!mounted) return;
    setState(() => _loading = false);
    switch (result) {
      case Ok(:final value):
        Navigator.of(context).pushReplacement<void, void>(
          MaterialPageRoute(builder: (_) => LiveGamePage(gameId: value)),
        );
      case Err(:final error):
        context.showMessage(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final medreses = switch (ref.watch(myMedresesProvider).valueOrNull) {
      Ok(:final value) => value.where((m) => m.myRole.isStaff).toList(),
      _ => const <Medrese>[],
    };
    final medreseId = _medreseId ?? medreses.firstOrNull?.id;
    final ready =
        !_loading && medreseId != null && (!_quiz || _topics.isNotEmpty);
    return Scaffold(
      appBar: AppBar(title: Text(widget.kind.label)),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  if (medreses.length > 1)
                    _Choice<String>(
                      title: 'Medrese',
                      options: {for (final m in medreses) m.id: m.name},
                      value: medreseId,
                      onPick: (v) => setState(() => _medreseId = v),
                    ),
                  if (_quiz) ...[
                    const _Title('Konular'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final t in QuizTopic.values)
                          FilterChip(
                            label: Text(t.label),
                            selected: _topics.contains(t),
                            onSelected: (on) => setState(
                              () => on ? _topics.add(t) : _topics.remove(t),
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (widget.kind == LiveKind.yarisma)
                    _Choice<int>(
                      title: 'Soru sayısı',
                      options: const {10: '10', 15: '15', 20: '20'},
                      value: _count,
                      onPick: (v) => setState(() => _count = v),
                    ),
                  if (_quiz)
                    _Choice<int>(
                      title: 'Soru süresi',
                      options: const {10: '10 sn', 20: '20 sn', 30: '30 sn'},
                      value: _seconds,
                      onPick: (v) => setState(() => _seconds = v),
                    )
                  else
                    _Choice<int>(
                      title: 'Tur sayısı',
                      options: const {1: '1', 3: '3', 5: '5'},
                      value: _rounds,
                      onPick: (v) => setState(() => _rounds = v),
                    ),
                  _Choice<bool>(
                    title: 'Sen',
                    options: const {
                      false: 'Yönetiyorum',
                      true: 'Ben de oynuyorum',
                    },
                    value: _plays,
                    onPick: (v) => setState(() => _plays = v),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _plays
                        ? 'Herkes gibi oynarsın; sonuçları tur bitince '
                              'görürsün.'
                        : 'Oynamazsın; kimin ne yaptığını oyun sürerken '
                              'görürsün.',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: FilledButton(
                onPressed: ready ? () => _open(medreseId) : null,
                child: const Text('Oyunu aç'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

/// Bir seçeneği işaretlenen grup.
class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.options,
    required this.value,
    required this.onPick,
  });

  final String title;
  final Map<T, String> options;
  final T? value;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Title(title),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final MapEntry(:key, value: label) in options.entries)
            ChoiceChip(
              label: Text(label),
              selected: key == value,
              onSelected: (_) => onPick(key),
            ),
        ],
      ),
    ],
  );
}
