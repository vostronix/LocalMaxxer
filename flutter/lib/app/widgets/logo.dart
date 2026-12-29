import 'package:local_maxxer/barrel.dart';

/// The LocalMaxxer mark, drawn like `app/ui/logo.svg`.
class Logo extends StatelessWidget {
  const Logo({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _LogoPainter(
      background: context.colors.logo,
      letters: context.colors.logoText,
    ),
  );
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter({required this.background, required this.letters});

  static const _side = 64.0;

  static const _l = [
    Offset(12.5, 17),
    Offset(18.5, 17),
    Offset(18.5, 41),
    Offset(27.5, 41),
    Offset(27.5, 47),
    Offset(12.5, 47),
  ];

  static const _m = [
    Offset(30.5, 47),
    Offset(30.5, 17),
    Offset(36.5, 17),
    Offset(41, 29),
    Offset(45.5, 17),
    Offset(51.5, 17),
    Offset(51.5, 47),
    Offset(46, 47),
    Offset(46, 29.5),
    Offset(43, 38),
    Offset(39, 38),
    Offset(36, 29.5),
    Offset(36, 47),
  ];

  final Color background;
  final Color letters;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / _side)
      ..drawRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & const Size.square(_side)).deflate(2),
          const Radius.circular(14),
        ),
        Paint()..color = background,
      )
      ..drawPath(
        Path()
          ..addPolygon(_l, true)
          ..addPolygon(_m, true),
        Paint()..color = letters,
      );
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.background != background || old.letters != letters;
}
