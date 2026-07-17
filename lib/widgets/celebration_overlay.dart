import 'dart:math';
import 'package:flutter/material.dart';
import 'brutal_widgets.dart';

class GoalCelebration extends StatefulWidget {
  const GoalCelebration({super.key});
  @override
  State<GoalCelebration> createState() => _GoalCelebrationState();
}

class _GoalCelebrationState extends State<GoalCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;
  late final List<_Particle> particles;

  @override
  void initState() {
    super.initState();
    final random = Random(99);
    particles = List.generate(
      72,
      (_) => _Particle(
        x: random.nextDouble(),
        delay: random.nextDouble() * .35,
        speed: .55 + random.nextDouble() * .75,
        drift: (random.nextDouble() - .5) * .35,
        rotation: random.nextDouble() * pi,
        color: [
          signalYellow,
          signalBlue,
          signalRed,
          Colors.white,
        ][random.nextInt(4)],
      ),
    );
    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: controller,
      builder: (_, _) => CustomPaint(
        painter: _ConfettiPainter(controller.value, particles),
        child: const SizedBox.expand(),
      ),
    ),
  );
}

class _Particle {
  _Particle({
    required this.x,
    required this.delay,
    required this.speed,
    required this.drift,
    required this.rotation,
    required this.color,
  });
  final double x, delay, speed, drift, rotation;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.progress, this.particles);
  final double progress;
  final List<_Particle> particles;
  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final t = ((progress - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final x = p.x * size.width + p.drift * size.width * t;
      final y = -16 + t * size.height * p.speed + 110 * t * t;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.rotation + t * 10);
      canvas.drawRect(
        const Rect.fromLTWH(-4, -7, 8, 14),
        Paint()..color = p.color.withValues(alpha: 1 - t * .35),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
