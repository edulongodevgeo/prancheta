import 'dart:math';
import 'package:flutter/material.dart';
import '../models/game_models.dart';
import 'brutal_widgets.dart';

Future<PlayerRating?> showPlayerEditorDialog({
  required BuildContext context,
  required PlayerRating player,
  required Color teamColor,
  required Set<int> usedNumbers,
}) => showDialog<PlayerRating>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _PlayerEditorDialog(
    player: player,
    teamColor: teamColor,
    usedNumbers: usedNumbers,
  ),
);

class _PlayerEditorDialog extends StatefulWidget {
  const _PlayerEditorDialog({
    required this.player,
    required this.teamColor,
    required this.usedNumbers,
  });

  final PlayerRating player;
  final Color teamColor;
  final Set<int> usedNumbers;

  @override
  State<_PlayerEditorDialog> createState() => _PlayerEditorDialogState();
}

class _PlayerEditorDialogState extends State<_PlayerEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final PlayerRating draft;
  late final TextEditingController nameController;
  late final TextEditingController numberController;

  @override
  void initState() {
    super.initState();
    draft = widget.player.copy();
    nameController = TextEditingController(text: draft.nickname);
    numberController = TextEditingController(text: '${draft.number}');
  }

  @override
  void dispose() {
    nameController.dispose();
    numberController.dispose();
    super.dispose();
  }

  List<_AttributeControl> get controls => [
    _AttributeControl(
      label: 'FINALIZAÇÃO',
      shortLabel: 'FIN',
      value: draft.attributes.finishing,
      onChanged: (value) => draft.attributes.finishing = value,
    ),
    _AttributeControl(
      label: 'PASSE',
      shortLabel: 'PAS',
      value: draft.attributes.passing,
      onChanged: (value) => draft.attributes.passing = value,
    ),
    _AttributeControl(
      label: 'DEFESA',
      shortLabel: 'DEF',
      value: draft.attributes.defense,
      onChanged: (value) => draft.attributes.defense = value,
    ),
    _AttributeControl(
      label: 'VELOCIDADE',
      shortLabel: 'VEL',
      value: draft.attributes.speed,
      onChanged: (value) => draft.attributes.speed = value,
    ),
    if (!draft.isGoalkeeper)
      _AttributeControl(
        label: 'DRIBLE',
        shortLabel: 'DRI',
        value: draft.attributes.dribbling,
        onChanged: (value) => draft.attributes.dribbling = value,
      ),
    if (draft.isGoalkeeper)
      _AttributeControl(
        label: 'TÉCNICA DE GOLEIRO',
        shortLabel: 'GOL',
        value: draft.attributes.goalkeeping,
        onChanged: (value) => draft.attributes.goalkeeping = value,
      ),
  ];

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    draft.nickname = nameController.text.trim();
    draft.number = int.parse(numberController.text);
    Navigator.pop(context, draft);
  }

  @override
  Widget build(BuildContext context) {
    final attributes = controls;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      shape: const RoundedRectangleBorder(
        side: BorderSide(color: ink, width: 3),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540, maxHeight: 760),
        child: Column(
          children: [
            Container(
              color: ink,
              padding: const EdgeInsets.fromLTRB(14, 11, 8, 11),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: widget.teamColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Center(
                      child: Text(
                        '${draft.number}',
                        style: TextStyle(
                          color: widget.teamColor.computeLuminance() > .48
                              ? ink
                              : Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EDITAR ${draft.role}',
                          style: TextStyle(
                            color: widget.teamColor,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Text(
                          'ATRIBUTOS DO JOGADOR',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              controller: nameController,
                              maxLength: 18,
                              decoration: _inputDecoration('NOME / APELIDO'),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? 'Informe um nome'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: numberController,
                              keyboardType: TextInputType.number,
                              maxLength: 2,
                              decoration: _inputDecoration('CAMISA'),
                              validator: (value) {
                                final number = int.tryParse(value ?? '');
                                if (number == null ||
                                    number < 1 ||
                                    number > 99) {
                                  return '1 a 99';
                                }
                                if (widget.usedNumbers.contains(number)) {
                                  return 'Em uso';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      SizedBox(
                        height: 245,
                        child: CustomPaint(
                          painter: AttributeRadarPainter(
                            labels: attributes
                                .map((item) => item.shortLabel)
                                .toList(),
                            values: attributes
                                .map((item) => item.value)
                                .toList(),
                            color: widget.teamColor,
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                      const SizedBox(height: 4),
                      for (final attribute in attributes)
                        _attributeSlider(attribute),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: paper,
                border: Border(top: BorderSide(color: ink, width: 3)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: BrutalButton(
                      label: 'CANCELAR',
                      color: Colors.white,
                      fontSize: 12,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BrutalButton(
                      label: 'SALVAR',
                      icon: Icons.check,
                      fontSize: 12,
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

  InputDecoration _inputDecoration(String label) => InputDecoration(
    labelText: label,
    counterText: '',
    labelStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900),
    enabledBorder: const OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: ink, width: 2),
    ),
    focusedBorder: const OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: signalBlue, width: 3),
    ),
    errorBorder: const OutlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: signalRed, width: 2),
    ),
  );

  Widget _attributeSlider(_AttributeControl attribute) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        SizedBox(
          width: 112,
          child: Text(
            attribute.label,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900),
          ),
        ),
        Expanded(
          child: Slider(
            value: attribute.value.toDouble(),
            min: 0,
            max: 100,
            divisions: 100,
            activeColor: widget.teamColor,
            onChanged: (value) =>
                setState(() => attribute.onChanged(value.round())),
          ),
        ),
        Container(
          width: 42,
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: attribute.value >= 80 ? signalYellow : Colors.white,
            border: Border.all(color: ink, width: 2),
          ),
          child: Text(
            '${attribute.value}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
      ],
    ),
  );
}

class _AttributeControl {
  const _AttributeControl({
    required this.label,
    required this.shortLabel,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String shortLabel;
  final int value;
  final ValueChanged<int> onChanged;
}

class AttributeRadarPainter extends CustomPainter {
  const AttributeRadarPainter({
    required this.labels,
    required this.values,
    required this.color,
  });

  final List<String> labels;
  final List<int> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 4);
    final radius = min(size.width, size.height) * .34;
    final count = values.length;
    final grid = Paint()
      ..color = const Color(0x44111111)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    List<Offset> polygon(double scale) => List.generate(count, (index) {
      final angle = -pi / 2 + index * 2 * pi / count;
      return center + Offset(cos(angle), sin(angle)) * radius * scale;
    });

    Path pathFor(List<Offset> points) => Path()
      ..moveTo(points.first.dx, points.first.dy)
      ..addPolygon(points, true);

    for (final level in [.25, .50, .75, 1.0]) {
      canvas.drawPath(pathFor(polygon(level)), grid);
    }
    for (final point in polygon(1)) {
      canvas.drawLine(center, point, grid);
    }

    final valuePoints = List.generate(count, (index) {
      final angle = -pi / 2 + index * 2 * pi / count;
      return center +
          Offset(cos(angle), sin(angle)) * radius * (values[index] / 100);
    });
    canvas.drawPath(
      pathFor(valuePoints),
      Paint()..color = color.withValues(alpha: .34),
    );
    canvas.drawPath(
      pathFor(valuePoints),
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    final labelPoints = polygon(1.18);
    for (var index = 0; index < count; index++) {
      final painter = TextPainter(
        text: TextSpan(
          text: '${labels[index]} ${values[index]}',
          style: const TextStyle(
            color: ink,
            fontSize: 9,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        labelPoints[index] - Offset(painter.width / 2, painter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant AttributeRadarPainter oldDelegate) =>
      oldDelegate.values.toString() != values.toString() ||
      oldDelegate.labels.length != labels.length ||
      oldDelegate.color != color;
}
