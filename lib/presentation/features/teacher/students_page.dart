import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:flutter/material.dart';

/// Talebelerim: her talebe için kısa bir cümle.
class StudentsPage extends StatelessWidget {
  /// Sayfa.
  const StudentsPage({required this.medrese, super.key});

  /// Medrese.
  final Medrese medrese;

  @override
  Widget build(BuildContext context) => const Scaffold();
}
