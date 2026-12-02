import 'package:material_ui/material_ui.dart';

/// Логотип KiwiText: птица-фрукт сидит на букве T.
class KiwiLogo extends StatelessWidget {
  const KiwiLogo({super.key, this.height = 42});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: height,
      height: height,
      child: Image.asset(
        'assets/images/kiwi_mark_badge.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        semanticLabel: 'KiwiText',
      ),
    );
  }
}

class KiwiWordmark extends StatelessWidget {
  const KiwiWordmark({super.key, this.height = 42, this.ink});

  final double height;
  final Color? ink;

  @override
  Widget build(BuildContext context) {
    final color = ink ?? Theme.of(context).colorScheme.onSurface;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        KiwiLogo(height: height),
        const SizedBox(width: 9),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Kiwi',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontWeight: FontWeight.w900,
                  fontSize: height * 0.46,
                  letterSpacing: -0.8,
                  color: color,
                ),
              ),
              TextSpan(
                text: 'Text',
                style: TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w800,
                  fontSize: height * 0.52,
                  letterSpacing: -0.6,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Птица-фрукт на кремовом медальоне — для пустых состояний.
class KiwiBirdIcon extends StatelessWidget {
  const KiwiBirdIcon({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/images/kiwi_badge.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      ),
    );
  }
}

/// Лаконичная линейная птица для меню вкладок — в стиле остальных иконок.
class KiwiTabBirdIcon extends StatelessWidget {
  const KiwiTabBirdIcon({super.key, this.size = 24, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _KiwiTabBirdPainter(color)),
    );
  }
}

class _KiwiTabBirdPainter extends CustomPainter {
  _KiwiTabBirdPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;

    // Внешний контур тела и головы.
    final body = Path()
      ..moveTo(6.5, 9.3)
      ..cubicTo(5.5, 11.9, 6.4, 15.3, 8.8, 17.1)
      ..cubicTo(11.3, 18.9, 14.9, 18.3, 16.4, 15.7)
      ..cubicTo(17.4, 14.0, 17.1, 11.9, 15.7, 10.5)
      ..cubicTo(14.9, 9.7, 14.3, 8.7, 14.3, 7.7)
      ..cubicTo(14.3, 6.3, 15.2, 5.2, 16.4, 5.2)
      ..cubicTo(17.7, 5.2, 18.6, 6.2, 18.5, 7.4)
      ..cubicTo(18.4, 8.5, 17.6, 9.3, 16.5, 9.5);
    canvas.drawPath(body, stroke);

    // Длинный клюв.
    final beak = Path()
      ..moveTo(18.0, 7.0)
      ..lineTo(23.1, 8.15)
      ..lineTo(18.1, 8.95)
      ..close();
    canvas.drawPath(beak, stroke);

    // Глаз.
    canvas.drawCircle(const Offset(17.0, 6.3), 0.72, fill);

    // Крыло.
    final wing = Path()
      ..moveTo(9.3, 11.9)
      ..cubicTo(11.6, 12.3, 12.5, 14.1, 10.7, 15.9);
    canvas.drawPath(wing, stroke);

    // Лапы.
    void leg(double x, double y, double dx, double dy) {
      final p = Path()
        ..moveTo(x, y)
        ..lineTo(x + dx, y + dy);
      canvas.drawPath(p, stroke);
      final tx = x + dx;
      final ty = y + dy;
      for (final d in [
        const Offset(-1.1, 0.9),
        const Offset(0.0, 1.25),
        const Offset(1.05, 0.8),
      ]) {
        canvas.drawLine(Offset(tx, ty), Offset(tx + d.dx, ty + d.dy), stroke);
      }
    }

    leg(9.8, 17.7, -0.7, 3.0);
    leg(13.5, 17.5, 0.7, 3.1);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _KiwiTabBirdPainter old) => old.color != color;
}
