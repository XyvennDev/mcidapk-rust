import 'package:material_ui/material_ui.dart';

enum ModernIconName {
  home,
  explore,
  chat,
  profile,
  settings,
  send,
  reply,
  copy,
  studio,
  bookmark,
  update,
  share,
  web,
  search,
  download,
  star,
}

/// Custom rounded-stroke vector icons inspired by modern duotone icon sets.
class ModernIcon extends StatelessWidget {
  const ModernIcon(
    this.name, {
    super.key,
    this.size = 22,
    this.color,
    this.active = false,
  });

  final ModernIconName name;
  final double size;
  final Color? color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _ModernIconPainter(name, c, active)),
    );
  }
}

class _ModernIconPainter extends CustomPainter {
  _ModernIconPainter(this.name, this.color, this.active);

  final ModernIconName name;
  final Color color;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * (active ? 0.095 : 0.08)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color.withValues(alpha: active ? 0.22 : 0.0)
      ..style = PaintingStyle.fill;

    switch (name) {
      case ModernIconName.home:
        final p = Path()
          ..moveTo(s * 0.14, s * 0.44)
          ..lineTo(s * 0.50, s * 0.14)
          ..lineTo(s * 0.86, s * 0.44)
          ..lineTo(s * 0.86, s * 0.82)
          ..quadraticBezierTo(s * 0.86, s * 0.88, s * 0.78, s * 0.88)
          ..lineTo(s * 0.22, s * 0.88)
          ..quadraticBezierTo(s * 0.14, s * 0.88, s * 0.14, s * 0.82)
          ..close();
        if (active) canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        canvas.drawLine(Offset(s * 0.42, s * 0.88), Offset(s * 0.42, s * 0.62), stroke);
        canvas.drawLine(Offset(s * 0.58, s * 0.88), Offset(s * 0.58, s * 0.62), stroke);
        canvas.drawLine(Offset(s * 0.42, s * 0.62), Offset(s * 0.58, s * 0.62), stroke);
      case ModernIconName.explore:
        final center = Offset(s * 0.5, s * 0.5);
        if (active) canvas.drawCircle(center, s * 0.37, fill);
        canvas.drawCircle(center, s * 0.37, stroke);
        final diamond = Path()
          ..moveTo(s * 0.66, s * 0.34)
          ..lineTo(s * 0.56, s * 0.56)
          ..lineTo(s * 0.34, s * 0.66)
          ..lineTo(s * 0.44, s * 0.44)
          ..close();
        canvas.drawPath(diamond, stroke);
      case ModernIconName.chat:
        final r = RRect.fromRectAndCorners(
          Rect.fromLTWH(s * 0.13, s * 0.16, s * 0.74, s * 0.56),
          topLeft: Radius.circular(s * 0.22),
          topRight: Radius.circular(s * 0.22),
          bottomRight: Radius.circular(s * 0.22),
          bottomLeft: Radius.circular(s * 0.06),
        );
        if (active) canvas.drawRRect(r, fill);
        canvas.drawRRect(r, stroke);
        final tail = Path()
          ..moveTo(s * 0.13, s * 0.66)
          ..lineTo(s * 0.13, s * 0.86)
          ..lineTo(s * 0.34, s * 0.72);
        canvas.drawPath(tail, stroke);
        canvas.drawLine(Offset(s * 0.32, s * 0.38), Offset(s * 0.68, s * 0.38), stroke);
        canvas.drawLine(Offset(s * 0.32, s * 0.53), Offset(s * 0.56, s * 0.53), stroke);
      case ModernIconName.profile:
        if (active) canvas.drawCircle(Offset(s * 0.5, s * 0.32), s * 0.18, fill);
        canvas.drawCircle(Offset(s * 0.5, s * 0.32), s * 0.18, stroke);
        final body = Path()
          ..moveTo(s * 0.18, s * 0.86)
          ..quadraticBezierTo(s * 0.20, s * 0.58, s * 0.50, s * 0.58)
          ..quadraticBezierTo(s * 0.80, s * 0.58, s * 0.82, s * 0.86);
        if (active) canvas.drawPath(body, fill);
        canvas.drawPath(body, stroke);
      case ModernIconName.settings:
        canvas.drawCircle(Offset(s * 0.5, s * 0.5), s * 0.14, stroke);
        canvas.drawCircle(Offset(s * 0.5, s * 0.5), s * 0.30, stroke);
        for (var i = 0; i < 4; i++) {
          final isVert = i.isEven;
          final sign = i < 2 ? -1.0 : 1.0;
          if (isVert) {
            canvas.drawLine(
              Offset(s * 0.5, s * (0.5 + sign * 0.30)),
              Offset(s * 0.5, s * (0.5 + sign * 0.40)),
              stroke,
            );
          } else {
            canvas.drawLine(
              Offset(s * (0.5 + sign * 0.30), s * 0.5),
              Offset(s * (0.5 + sign * 0.40), s * 0.5),
              stroke,
            );
          }
        }
      case ModernIconName.send:
        final p = Path()
          ..moveTo(s * 0.16, s * 0.20)
          ..lineTo(s * 0.88, s * 0.50)
          ..lineTo(s * 0.16, s * 0.80)
          ..lineTo(s * 0.28, s * 0.50)
          ..close();
        if (active) canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
        canvas.drawLine(Offset(s * 0.28, s * 0.50), Offset(s * 0.62, s * 0.50), stroke);
      case ModernIconName.reply:
        final p = Path()
          ..moveTo(s * 0.40, s * 0.24)
          ..lineTo(s * 0.16, s * 0.48)
          ..lineTo(s * 0.40, s * 0.72);
        canvas.drawPath(p, stroke);
        final arc = Path()
          ..moveTo(s * 0.18, s * 0.48)
          ..lineTo(s * 0.62, s * 0.48)
          ..quadraticBezierTo(s * 0.84, s * 0.48, s * 0.84, s * 0.78);
        canvas.drawPath(arc, stroke);
      case ModernIconName.copy:
        final r1 = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.34, s * 0.34, s * 0.50, s * 0.52),
          Radius.circular(s * 0.10),
        );
        canvas.drawRRect(r1, stroke);
        final back = Path()
          ..moveTo(s * 0.30, s * 0.66)
          ..lineTo(s * 0.20, s * 0.66)
          ..quadraticBezierTo(s * 0.16, s * 0.66, s * 0.16, s * 0.60)
          ..lineTo(s * 0.16, s * 0.22)
          ..quadraticBezierTo(s * 0.16, s * 0.16, s * 0.22, s * 0.16)
          ..lineTo(s * 0.60, s * 0.16)
          ..quadraticBezierTo(s * 0.66, s * 0.16, s * 0.66, s * 0.22)
          ..lineTo(s * 0.66, s * 0.30);
        canvas.drawPath(back, stroke);
      case ModernIconName.studio:
        final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.14, s * 0.18, s * 0.72, s * 0.64),
          Radius.circular(s * 0.14),
        );
        if (active) canvas.drawRRect(r, fill);
        canvas.drawRRect(r, stroke);
        canvas.drawLine(Offset(s * 0.14, s * 0.38), Offset(s * 0.86, s * 0.38), stroke);
        canvas.drawLine(Offset(s * 0.34, s * 0.56), Offset(s * 0.66, s * 0.56), stroke);
        canvas.drawLine(Offset(s * 0.50, s * 0.48), Offset(s * 0.50, s * 0.68), stroke);
      case ModernIconName.bookmark:
        final p = Path()
          ..moveTo(s * 0.24, s * 0.14)
          ..lineTo(s * 0.76, s * 0.14)
          ..lineTo(s * 0.76, s * 0.86)
          ..lineTo(s * 0.50, s * 0.66)
          ..lineTo(s * 0.24, s * 0.86)
          ..close();
        if (active) canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
      case ModernIconName.update:
        final arrow = Path()
          ..moveTo(s * 0.50, s * 0.18)
          ..lineTo(s * 0.50, s * 0.62)
          ..moveTo(s * 0.32, s * 0.46)
          ..lineTo(s * 0.50, s * 0.64)
          ..lineTo(s * 0.68, s * 0.46);
        canvas.drawPath(arrow, stroke);
        final tray = Path()
          ..moveTo(s * 0.18, s * 0.70)
          ..lineTo(s * 0.18, s * 0.82)
          ..lineTo(s * 0.82, s * 0.82)
          ..lineTo(s * 0.82, s * 0.70);
        canvas.drawPath(tray, stroke);
      case ModernIconName.share:
        canvas.drawCircle(Offset(s * 0.74, s * 0.24), s * 0.10, stroke);
        canvas.drawCircle(Offset(s * 0.26, s * 0.50), s * 0.10, stroke);
        canvas.drawCircle(Offset(s * 0.74, s * 0.76), s * 0.10, stroke);
        canvas.drawLine(Offset(s * 0.35, s * 0.45), Offset(s * 0.65, s * 0.29), stroke);
        canvas.drawLine(Offset(s * 0.35, s * 0.55), Offset(s * 0.65, s * 0.71), stroke);
      case ModernIconName.web:
        canvas.drawCircle(Offset(s * 0.5, s * 0.5), s * 0.36, stroke);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(s * 0.5, s * 0.5), width: s * 0.34, height: s * 0.72),
          stroke,
        );
        canvas.drawLine(Offset(s * 0.14, s * 0.5), Offset(s * 0.86, s * 0.5), stroke);
      case ModernIconName.search:
        canvas.drawCircle(Offset(s * 0.44, s * 0.44), s * 0.28, stroke);
        canvas.drawLine(Offset(s * 0.66, s * 0.66), Offset(s * 0.86, s * 0.86), stroke);
      case ModernIconName.download:
        canvas.drawLine(Offset(s * 0.50, s * 0.16), Offset(s * 0.50, s * 0.64), stroke);
        final head = Path()
          ..moveTo(s * 0.30, s * 0.46)
          ..lineTo(s * 0.50, s * 0.66)
          ..lineTo(s * 0.70, s * 0.46);
        canvas.drawPath(head, stroke);
        canvas.drawLine(Offset(s * 0.20, s * 0.82), Offset(s * 0.80, s * 0.82), stroke);
      case ModernIconName.star:
        final p = Path()
          ..moveTo(s * 0.50, s * 0.14)
          ..lineTo(s * 0.61, s * 0.38)
          ..lineTo(s * 0.87, s * 0.42)
          ..lineTo(s * 0.68, s * 0.60)
          ..lineTo(s * 0.73, s * 0.86)
          ..lineTo(s * 0.50, s * 0.73)
          ..lineTo(s * 0.27, s * 0.86)
          ..lineTo(s * 0.32, s * 0.60)
          ..lineTo(s * 0.13, s * 0.42)
          ..lineTo(s * 0.39, s * 0.38)
          ..close();
        if (active) canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _ModernIconPainter oldDelegate) =>
      oldDelegate.name != name || oldDelegate.color != color || oldDelegate.active != active;
}
