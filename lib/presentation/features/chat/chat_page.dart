import 'package:e_medrese/domain/entities/medrese.dart';
import 'package:flutter/material.dart';

/// Bir hoca ile bir öğrencinin sohbeti.
class ChatPage extends StatelessWidget {
  /// Sayfa.
  const ChatPage({
    required this.medrese,
    required this.otherId,
    required this.otherName,
    this.draft = '',
    super.key,
  });

  /// Medrese.
  final Medrese medrese;

  /// Karşı taraf.
  final String otherId;

  /// Karşı tarafın adı.
  final String otherName;

  /// Yazı alanında hazır gelen metin.
  final String draft;

  @override
  Widget build(BuildContext context) => const Scaffold();
}
