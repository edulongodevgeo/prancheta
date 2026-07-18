import 'dart:math';
import 'package:flutter/material.dart';
import '../models/game_models.dart';
import 'brutal_widgets.dart';

class SquadSetupPitch extends StatelessWidget {
  const SquadSetupPitch({
    super.key,
    required this.players,
    required this.formation,
    required this.side,
    required this.identity,
    required this.onPlayerTap,
    required this.onPlayerMoved,
  });

  final List<PlayerRating> players;
  final TacticalFormation formation;
  final TeamSide side;
  final TeamIdentity identity;
  final ValueChanged<int> onPlayerTap;
  final void Function(int index, Offset position) onPlayerMoved;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: .64,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: const _SetupPitchPainter()),
            ),
            for (var index = 0; index < players.length; index++)
              _player(index, size),
          ],
        );
      },
    ),
  );

  Widget _player(int index, Size size) {
    final player = players[index];
    final tacticalPosition = formation.positions[index];
    final position = Offset(tacticalPosition.dy, 1 - tacticalPosition.dx);
    final circleSize = (size.width * .09).clamp(18.0, 36.0);
    final width = circleSize + 8;
    final height = circleSize + 20;
    final left = (position.dx * size.width - width / 2)
        .clamp(2.0, max(2.0, size.width - width - 2))
        .toDouble();
    final top = (position.dy * size.height - height / 2)
        .clamp(2.0, max(2.0, size.height - height - 2))
        .toDouble();
    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            button: true,
            label: 'Editar ${player.nickname}, camisa ${player.number}',
            child: GestureDetector(
              key: ValueKey('setup-player-${side.index}-$index'),
              behavior: HitTestBehavior.opaque,
              onTap: () => onPlayerTap(index),
              onPanUpdate: (details) {
                var next =
                    tacticalPosition +
                    Offset(
                      -details.delta.dy / size.height,
                      details.delta.dx / size.width,
                    );
                next = player.isGoalkeeper
                    ? Offset(next.dx.clamp(.03, .13), next.dy.clamp(.35, .65))
                    : Offset(
                        next.dx.clamp(.08, .92),
                        next.dy.clamp(.055, .945),
                      );
                onPlayerMoved(index, next);
              },
              child: Container(
                width: circleSize,
                height: circleSize,
                decoration: BoxDecoration(
                  color: identity.color,
                  shape: BoxShape.circle,
                  border: Border.all(color: ink, width: 2.5),
                  boxShadow: const [
                    BoxShadow(color: ink, offset: Offset(2, 2), blurRadius: 0),
                  ],
                ),
                child: Center(
                  child: Text(
                    '${player.number}',
                    style: TextStyle(
                      color: identity.foreground,
                      fontSize: (circleSize * .31).clamp(7.0, 11.0),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          IgnorePointer(
            child: SizedBox(
              width: width,
              height: circleSize < 24 ? 11 : 14,
              child: OverflowBox(
                maxWidth: 82,
                maxHeight: circleSize < 24 ? 11 : 14,
                child: Container(
                  width: 82,
                  height: circleSize < 24 ? 11 : 14,
                  color: ink,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 3,
                    vertical: 1,
                  ),
                  child: Text(
                    '${player.nickname.toUpperCase()} · ${player.role}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: circleSize < 24 ? 5.5 : 7,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SetupPitchPainter extends CustomPainter {
  const _SetupPitchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF287540),
    );
    final stripe = Paint()..color = const Color(0x1022FF66);
    for (var index = 0; index < 6; index += 2) {
      canvas.drawRect(
        Rect.fromLTWH(0, size.height * index / 6, size.width, size.height / 6),
        stripe,
      );
    }
    final grid = Paint()
      ..color = const Color(0x32FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var column = 1; column < 5; column++) {
      final x = size.width * column / 5;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var row = 1; row < 6; row++) {
      final y = size.height * row / 6;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final line = Paint()
      ..color = const Color(0xFFF3EFDC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final field = Rect.fromLTWH(5, 5, size.width - 10, size.height - 10);
    canvas.drawRect(field, line);
    canvas.drawLine(
      Offset(5, size.height / 2),
      Offset(size.width - 5, size.height / 2),
      line,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      min(size.width, size.height) * .13,
      line,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      2.5,
      Paint()..color = const Color(0xFFF3EFDC),
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width * .24, 5, size.width * .52, size.height * .16),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * .24,
        size.height * .84 - 5,
        size.width * .52,
        size.height * .16,
      ),
      line,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
