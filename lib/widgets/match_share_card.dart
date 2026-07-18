import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../models/saved_match.dart';
import 'brutal_widgets.dart';

Future<void> showMatchShareDialog(
  BuildContext context,
  SavedMatch match,
) async {
  final boundaryKey = GlobalKey();
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      insetPadding: const EdgeInsets.all(12),
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430, maxHeight: 720),
        child: BrutalBox(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'CARD DA PARTIDA',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    alignment: Alignment.topCenter,
                    child: RepaintBoundary(
                      key: boundaryKey,
                      child: MatchShareCard(match: match),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              BrutalButton(
                label: 'COMPARTILHAR / WHATSAPP',
                icon: Icons.ios_share,
                onPressed: () async {
                  final bytes = await _captureCard(boundaryKey);
                  if (bytes == null || !dialogContext.mounted) return;
                  final box = dialogContext.findRenderObject() as RenderBox?;
                  final result = await SharePlus.instance.share(
                    ShareParams(
                      text:
                          '${match.title} — ${match.scores.length} simulações no Prancheta Futebol.',
                      files: [
                        XFile.fromData(
                          bytes,
                          mimeType: 'image/png',
                          name: 'prancheta-${match.id}.png',
                        ),
                      ],
                      sharePositionOrigin: box == null
                          ? null
                          : box.localToGlobal(Offset.zero) & box.size,
                    ),
                  );
                  if (!dialogContext.mounted) return;
                  if (result.status == ShareResultStatus.unavailable) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Compartilhamento indisponível neste dispositivo.',
                        ),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: 5),
              const Text(
                'A imagem abre no menu de compartilhamento do aparelho.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<Uint8List?> _captureCard(GlobalKey key) async {
  await WidgetsBinding.instance.endOfFrame;
  final boundary = key.currentContext?.findRenderObject();
  if (boundary is! RenderRepaintBoundary) return null;
  final image = await boundary.toImage(pixelRatio: 3);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data?.buffer.asUint8List();
}

class MatchShareCard extends StatelessWidget {
  const MatchShareCard({super.key, required this.match});
  final SavedMatch match;

  String _percent(double value) => '${value.round()}%';
  String _decimal(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(1).replaceFirst('.', ',');

  @override
  Widget build(BuildContext context) {
    final stats = match.stats;
    final date = match.createdAt.toLocal();
    return Container(
      width: 360,
      color: const Color(0xFFF5F0DD),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            decoration: BoxDecoration(
              color: const Color(0xFF111111),
              border: Border(
                bottom: BorderSide(
                  color: Color(match.yellowTeamColor),
                  width: 7,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PRANCHETA // FUTEBOL',
                  style: TextStyle(
                    color: signalYellow,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  match.title.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    height: .95,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}  •  ${match.scores.length} SIMULAÇÕES',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _team(
                        match.yellowTeamName,
                        match.yellowFormation,
                        stats.yellowWins,
                        Color(match.yellowTeamColor),
                        Color(match.yellowTeamColor).computeLuminance() > .48
                            ? ink
                            : Colors.white,
                      ),
                    ),
                    Container(
                      width: 64,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      color: ink,
                      child: Column(
                        children: [
                          Text(
                            '${stats.draws}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const Text(
                            'EMPATES',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 7,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _team(
                        match.blueTeamName,
                        match.blueFormation,
                        stats.blueWins,
                        Color(match.blueTeamColor),
                        Color(match.blueTeamColor).computeLuminance() > .48
                            ? ink
                            : Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _probability(
                  match.yellowTeamName,
                  match.yellowWinRate,
                  Color(match.yellowTeamColor),
                ),
                _probability('EMPATE', match.drawRate, Colors.black38),
                _probability(
                  match.blueTeamName,
                  match.blueWinRate,
                  Color(match.blueTeamColor),
                ),
                const SizedBox(height: 12),
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      _metric(
                        'MÉDIA',
                        '${_decimal(stats.averageFor)} × ${_decimal(stats.averageAgainst)}',
                      ),
                      _metric(
                        'MEDIANA',
                        '${_decimal(stats.medianFor)} × ${_decimal(stats.medianAgainst)}',
                      ),
                      _metric('MODA', stats.modeScore, last: true),
                    ],
                  ),
                ),
                if (match.notes.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: signalYellow,
                      border: Border.all(color: ink, width: 2),
                    ),
                    child: Text(
                      match.notes,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 13),
                const Text(
                  'ESTRATÉGIA EM MOVIMENTO. RESULTADOS EM DADOS.',
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .7,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _team(
    String name,
    String formation,
    int wins,
    Color color,
    Color foreground,
  ) => Container(
    color: color,
    padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
    child: Column(
      children: [
        Text(
          '$wins',
          style: TextStyle(
            color: foreground,
            fontSize: 25,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          '$name • $formation',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: foreground,
            fontSize: 7,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );

  Widget _probability(String label, double value, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(
      children: [
        SizedBox(
          width: 65,
          child: Text(
            label,
            style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w900),
          ),
        ),
        Expanded(
          child: Container(
            height: 15,
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(border: Border.all(color: ink, width: 2)),
            child: FractionallySizedBox(
              widthFactor: value / 100,
              child: Container(color: color),
            ),
          ),
        ),
        SizedBox(
          width: 43,
          child: Text(
            _percent(value),
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    ),
  );

  Widget _metric(String label, String value, {bool last = false}) => Container(
    padding: const EdgeInsets.symmetric(vertical: 6),
    decoration: BoxDecoration(
      border: last
          ? null
          : const Border(bottom: BorderSide(color: ink, width: 1)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w900),
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900),
        ),
      ],
    ),
  );
}
