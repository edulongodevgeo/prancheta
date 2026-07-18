import 'package:flutter/material.dart';
import 'match_engine.dart';

class PitchPainter extends CustomPainter {
  PitchPainter(this.engine) : super(repaint: engine);
  final MatchEngine engine;

  @override
  void paint(Canvas canvas, Size size) {
    final pitch = Offset.zero & size;
    canvas.drawRect(pitch, Paint()..color = const Color(0xFF2E7D43));
    final stripe = Paint()..color = const Color(0x1222FF66);
    for (var i = 0; i < 8; i += 2) {
      canvas.drawRect(
        Rect.fromLTWH(0, size.height * i / 8, size.width, size.height / 8),
        stripe,
      );
    }
    _goal(canvas, size, true);
    _goal(canvas, size, false);
    final line = Paint()
      ..color = const Color(0xFFF6F0D7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    final inset = Rect.fromLTWH(10, 10, size.width - 20, size.height - 20);
    canvas.drawRect(inset, line);
    canvas.drawLine(
      Offset(10, size.height / 2),
      Offset(size.width - 10, size.height / 2),
      line,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.shortestSide * .14,
      line,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      3,
      Paint()..color = const Color(0xFFF6F0D7),
    );
    _box(canvas, size, true, line);
    _box(canvas, size, false, line);

    final radius = (size.shortestSide * .027).clamp(10.0, 16.0);
    for (final p in engine.players) {
      if (p.sentOff) continue;
      final center = _screenPoint(p.position, size);
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = engine.teamColor(p.side),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = const Color(0xFF111111)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '${p.data.number}',
          style: TextStyle(
            color: engine.teamForeground(p.side),
            fontWeight: FontWeight.w900,
            fontSize: radius * .85,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
    }
    final ball = _screenPoint(engine.ball.position, size);
    canvas.drawCircle(ball, 6.5, Paint()..color = Colors.white);
    canvas.drawCircle(
      ball,
      6.5,
      Paint()
        ..color = const Color(0xFF111111)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  Offset _screenPoint(Offset tactical, Size size) =>
      Offset(tactical.dy * size.width, (1 - tactical.dx) * size.height);

  void _box(Canvas canvas, Size size, bool top, Paint line) {
    final y = top ? 10.0 : size.height - 10.0;
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * .22,
        top ? y : y - size.height * .15,
        size.width * .56,
        size.height * .15,
      ),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * .38,
        top ? y : y - size.height * .055,
        size.width * .24,
        size.height * .055,
      ),
      line,
    );
  }

  void _goal(Canvas canvas, Size size, bool top) {
    final rect = Rect.fromLTWH(
      size.width * .39,
      top ? 0 : size.height - 13,
      size.width * .22,
      13,
    );
    canvas.drawRect(rect, Paint()..color = const Color(0x88FFFFFF));
    final net = Paint()
      ..color = const Color(0xFF111111)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawRect(rect, net);
    for (var i = 1; i < 4; i++) {
      final x = rect.left + rect.width * i / 4;
      canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), net);
    }
    for (var i = 1; i < 3; i++) {
      final y = rect.top + rect.height * i / 3;
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), net);
    }
  }

  @override
  bool shouldRepaint(covariant PitchPainter oldDelegate) => false;
}
