import 'package:emberaide/barrel.dart';

/// The Emberaide mark, a small ember with a face. Drawn like
/// `linux/flatpak/icon.svg`.
class Logo extends StatelessWidget {
  const Logo({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _LogoPainter(
      tile: context.colors.logo,
      top: context.colors.logoTop,
      bottom: context.colors.logoBottom,
    ),
  );
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter({
    required this.tile,
    required this.top,
    required this.bottom,
  });

  static const _side = 64.0;
  static const _eyes = [
    Rect.fromLTWH(23.5, 36, 5, 9),
    Rect.fromLTWH(35.5, 36, 5, 9),
  ];

  final Color tile;
  final Color top;
  final Color bottom;

  static Path get _flame => Path()
    ..moveTo(34, 8)
    ..cubicTo(35.5, 18, 50, 23, 50, 38)
    ..cubicTo(50, 48, 42, 55, 32, 55)
    ..cubicTo(22, 55, 14, 48, 14, 38)
    ..cubicTo(14, 31, 18, 27, 21, 22)
    ..cubicTo(22.5, 26, 24.5, 28.5, 27.5, 29.5)
    ..cubicTo(26.5, 21, 28.5, 13.5, 34, 8)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final flame = _flame;
    final dark = Paint()..color = tile;
    canvas
      ..scale(size.width / _side)
      ..drawRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & const Size.square(_side)).deflate(2),
          const Radius.circular(14),
        ),
        dark,
      )
      ..drawPath(
        flame,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [top, bottom],
          ).createShader(flame.getBounds()),
      );
    for (final eye in _eyes) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(eye, const Radius.circular(2.5)),
        dark,
      );
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.tile != tile || old.top != top || old.bottom != bottom;
}
