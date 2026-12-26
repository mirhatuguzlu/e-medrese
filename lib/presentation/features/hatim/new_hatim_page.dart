import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/data/repositories/hatim_repository.dart';
import 'package:e_medrese/data/repositories/task_repository.dart';
import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:e_medrese/presentation/widgets/loading_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _months = [
  'Ocak',
  'Şubat',
  'Mart',
  'Nisan',
  'Mayıs',
  'Haziran',
  'Temmuz',
  'Ağustos',
  'Eylül',
  'Ekim',
  'Kasım',
  'Aralık',
];

/// Hocanın hatim başlattığı sayfa.
class NewHatimPage extends ConsumerStatefulWidget {
  /// [medrese]'de hatim başlat.
  const NewHatimPage({required this.medrese, super.key});

  /// Medrese.
  final Medrese medrese;

  @override
  ConsumerState<NewHatimPage> createState() => _NewHatimPageState();
}

class _NewHatimPageState extends ConsumerState<NewHatimPage> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(
    text: '${_months[ref.read(todayProvider).month - 1]} hatmi',
  );
  bool _loading = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final result = await ref
        .read(hatimRepositoryProvider)
        .open(medreseId: widget.medrese.id, title: _title.text);
    if (!mounted) return;
    setState(() => _loading = false);
    switch (result) {
      case Ok():
        ref.invalidate(hatimsProvider(widget.medrese.id));
        context.showMessage('Hatim başladı, medreseye haber gitti.');
        Navigator.of(context).pop();
      case Err(:final error):
        context.showMessage(error.message);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Hatim başlat')),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'Medresedeki herkes 30 cüzden istediğini seçip okuyabilecek.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _title,
            decoration: const InputDecoration(labelText: 'Hatmin adı'),
            textCapitalization: TextCapitalization.sentences,
            maxLength: 100,
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Hatme bir ad ver.' : null,
          ),
          const SizedBox(height: 16),
          LoadingButton(label: 'Başlat', loading: _loading, onPressed: _submit),
        ],
      ),
    ),
  );
}
