import 'package:e_medrese/core/core.dart';
import 'package:e_medrese/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Başlığı ve satırları olan bölüm. Birbirine yakın işler aynı panelde durur.
class Panel extends StatelessWidget {
  /// Bölüm.
  const Panel({required this.children, this.title, super.key});

  /// Panelin üstündeki başlık.
  final String? title;

  /// Satırlar (genelde [NavRow]); aralarına çizgi çekilir.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
              child: Text(title!, style: theme.textTheme.titleLarge),
            ),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (i, c) in children.indexed) ...[
                  if (i > 0) const Divider(height: 1, indent: 72),
                  c,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Simgesi renkli kemer içinde duran, sayfa açan satır.
class NavRow extends StatelessWidget {
  /// [page]'i açan satır.
  const NavRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.page,
    this.subtitle,
    this.badge = 0,
    super.key,
  });

  /// Simge.
  final IconData icon;

  /// Bölümün rengi ([Cini]).
  final Color color;

  /// Başlık.
  final String title;

  /// Kısa açıklama ya da canlı durum.
  final String? subtitle;

  /// Bekleyen iş sayısı; 0 ise gösterilmez.
  final int badge;

  /// Açılan sayfa.
  final Widget page;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: ArchIcon(icon: icon, color: color),
      title: Text(title),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badge > 0) Badge(label: Text('$badge')),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right),
        ],
      ),
      onTap: () => context.push(page),
    );
  }
}

/// Mihrap kemeri biçiminde renkli zeminde simge.
class ArchIcon extends StatelessWidget {
  /// Kemerli simge.
  const ArchIcon({
    required this.icon,
    required this.color,
    this.size = 44,
    super.key,
  });

  /// Simge.
  final IconData icon;

  /// Zemin rengi.
  final Color color;

  /// Genişlik.
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size * 1.1,
    child: DecoratedBox(
      decoration: ShapeDecoration(color: color, shape: const ArchBorder()),
      child: Padding(
        padding: EdgeInsets.only(top: size * 0.14),
        child: Icon(icon, size: size * 0.52, color: Colors.white),
      ),
    ),
  );
}

/// Sivri kemer (mihrap) biçimi; uygulama simgesindeki kemerle aynı aileden.
class ArchBorder extends ShapeBorder {
  /// Kemer.
  const ArchBorder();

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect r, {TextDirection? textDirection}) {
    final spring = r.top + r.height * 0.42;
    final corner = r.width * 0.16;
    return Path()
      ..moveTo(r.center.dx, r.top)
      ..cubicTo(
        r.center.dx + r.width * 0.22,
        r.top + r.height * 0.13,
        r.right,
        r.top + r.height * 0.14,
        r.right,
        spring,
      )
      ..lineTo(r.right, r.bottom - corner)
      ..quadraticBezierTo(r.right, r.bottom, r.right - corner, r.bottom)
      ..lineTo(r.left + corner, r.bottom)
      ..quadraticBezierTo(r.left, r.bottom, r.left, r.bottom - corner)
      ..lineTo(r.left, spring)
      ..cubicTo(
        r.left,
        r.top + r.height * 0.14,
        r.center.dx - r.width * 0.22,
        r.top + r.height * 0.13,
        r.center.dx,
        r.top,
      )
      ..close();
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}
