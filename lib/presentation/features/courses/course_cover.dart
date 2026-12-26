import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// 16:9 kurs ya da ders kapağı; görsel yoksa ya da yüklenemezse renkli
/// zemin ve simge.
class CourseCover extends StatelessWidget {
  /// [url] kapağı.
  const CourseCover({required this.url, this.radius = 12, super.key});

  /// Görsel adresi (boş olabilir).
  final String url;

  /// Köşe yuvarlaklığı.
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: scheme.primaryContainer,
      child: Center(
        child: Icon(
          Icons.menu_book_rounded,
          size: 40,
          color: scheme.onPrimaryContainer,
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: url.isEmpty
            ? placeholder
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                placeholder: (_, _) =>
                    ColoredBox(color: scheme.surfaceContainer),
                errorWidget: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}
