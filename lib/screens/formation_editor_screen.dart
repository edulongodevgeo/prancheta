import 'dart:math';
import 'package:flutter/material.dart';
import '../models/game_models.dart';
import '../widgets/brutal_widgets.dart';

class FormationEditorScreen extends StatefulWidget {
  const FormationEditorScreen({
    super.key,
    required this.formation,
    required this.side,
    required this.identity,
    required this.players,
  });
  final TacticalFormation formation;
  final TeamSide side;
  final TeamIdentity identity;
  final List<PlayerRating> players;

  @override
  State<FormationEditorScreen> createState() => _FormationEditorScreenState();
}

class _FormationEditorScreenState extends State<FormationEditorScreen> {
  late List<Offset> positions;

  @override
  void initState() {
    super.initState();
    positions = [...widget.formation.positions];
  }

  void _move(int index, DragUpdateDetails details, Size size) {
    final current = positions[index];
    var next =
        current +
        Offset(-details.delta.dy / size.height, details.delta.dx / size.width);
    if (index == 0) {
      next = Offset(next.dx.clamp(.03, .13), next.dy.clamp(.35, .65));
    } else {
      next = Offset(next.dx.clamp(.08, .92), next.dy.clamp(.055, .945));
    }
    setState(() => positions[index] = next);
  }

  void _save() {
    Navigator.pop(
      context,
      TacticalFormation(
        name: 'Personalizada',
        style: 'Posicionamento manual sobre os grids',
        roles: [...widget.formation.roles],
        positions: [...positions],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    key: const ValueKey('formation-editor-screen'),
    backgroundColor: paper,
    appBar: AppBar(
      backgroundColor: paper,
      foregroundColor: ink,
      elevation: 0,
      title: const Text(
        'EDITOR TÁTICO',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
      ),
    ),
    body: SafeArea(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: ink,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${widget.identity.name.toUpperCase()} / BASE ${widget.formation.name}',
                  style: TextStyle(
                    color: widget.identity.color,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'ARRASTE OS 11 JOGADORES PELO GRID',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Text(
                  'O goleiro pode mover-se apenas dentro do próprio território.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Center(
                child: AspectRatio(
                  aspectRatio: .64,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = Size(
                        constraints.maxWidth,
                        constraints.maxHeight,
                      );
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: const _EditorPitchPainter(),
                            ),
                          ),
                          for (var i = 0; i < positions.length; i++)
                            Positioned(
                              left: positions[i].dy * size.width - 19,
                              top: (1 - positions[i].dx) * size.height - 19,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onPanUpdate: (details) =>
                                    _move(i, details, size),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: widget.identity.color,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: ink,
                                          width: 3,
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: ink,
                                            offset: Offset(2, 2),
                                            blurRadius: 0,
                                          ),
                                        ],
                                      ),
                                      child: Center(
                                        child: Text(
                                          '${widget.players[i].number}',
                                          style: TextStyle(
                                            color: widget.identity.foreground,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      color: ink,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                        vertical: 1,
                                      ),
                                      child: Text(
                                        '${widget.players[i].nickname.toUpperCase()} · ${widget.formation.roles[i]}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 7,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: BrutalButton(
                    label: 'REDEFINIR',
                    icon: Icons.restart_alt,
                    color: Colors.white,
                    onPressed: () => setState(
                      () => positions = [...widget.formation.positions],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: BrutalButton(
                    label: 'SALVAR TÁTICA',
                    icon: Icons.check,
                    onPressed: _save,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _EditorPitchPainter extends CustomPainter {
  const _EditorPitchPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF2E7D43),
    );
    final grid = Paint()
      ..color = const Color(0x66FFFFFF)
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
      ..color = const Color(0xFFF5F0D8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(
      Rect.fromLTWH(5, 5, size.width - 10, size.height - 10),
      line,
    );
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
    canvas.drawRect(
      Rect.fromLTWH(size.width * .22, 5, size.width * .56, size.height * .14),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * .22,
        size.height * .86 - 5,
        size.width * .56,
        size.height * .14,
      ),
      line,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
