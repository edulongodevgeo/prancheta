import 'package:flutter/material.dart';
import '../models/game_models.dart';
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
        Rect.fromLTWH(size.width * i / 8, 0, size.width / 8, size.height),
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
      Offset(size.width / 2, 10),
      Offset(size.width / 2, size.height - 10),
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
      final center = Offset(
        p.position.dx * size.width,
        p.position.dy * size.height,
      );
      canvas.drawCircle(center, radius, Paint()..color = p.side.color);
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
            color: p.side.foreground,
            fontWeight: FontWeight.w900,
            fontSize: radius * .85,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
    }
    final ball = Offset(
      engine.ball.position.dx * size.width,
      engine.ball.position.dy * size.height,
    );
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

  void _box(Canvas canvas, Size size, bool left, Paint line) {
    final x = left ? 10.0 : size.width - 10.0;
    canvas.drawRect(
      Rect.fromLTWH(
        left ? x : x - size.width * .15,
        size.height * .29,
        size.width * .15,
        size.height * .42,
      ),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        left ? x : x - size.width * .055,
        size.height * .40,
        size.width * .055,
        size.height * .20,
      ),
      line,
    );
  }

  void _goal(Canvas canvas, Size size, bool left) {
    final rect = Rect.fromLTWH(
      left ? 0 : size.width - 13,
      size.height * .39,
      13,
      size.height * .22,
    );
    canvas.drawRect(rect, Paint()..color = const Color(0x88FFFFFF));
    final net = Paint()
      ..color = const Color(0xFF111111)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawRect(rect, net);
    for (var i = 1; i < 4; i++) {
      final y = rect.top + rect.height * i / 4;
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), net);
    }
    for (var i = 1; i < 3; i++) {
      final x = rect.left + rect.width * i / 3;
      canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), net);
    }
  }

  @override
  bool shouldRepaint(covariant PitchPainter oldDelegate) => false;
}
