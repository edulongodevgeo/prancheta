import 'dart:async';
import 'package:flutter/material.dart';
import '../data/match_history_repository.dart';
import '../game/match_engine.dart';
import '../game/pitch_painter.dart';
import '../game/simulation_stats.dart';
import '../models/game_models.dart';
import '../models/saved_match.dart';
import '../widgets/brutal_widgets.dart';
import '../widgets/celebration_overlay.dart';
import '../widgets/match_share_card.dart';

class MatchScreen extends StatefulWidget {
  const MatchScreen({
    super.key,
    required this.yellow,
    required this.blue,
    required this.yellowFormation,
    required this.blueFormation,
    required this.simulationCount,
    required this.yellowIdentity,
    required this.blueIdentity,
    required this.matchLength,
  });
  final List<PlayerRating> yellow;
  final List<PlayerRating> blue;
  final TacticalFormation yellowFormation;
  final TacticalFormation blueFormation;
  final int simulationCount;
  final TeamIdentity yellowIdentity;
  final TeamIdentity blueIdentity;
  final MatchLength matchLength;
  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  final _historyRepository = MatchHistoryRepository();
  late final MatchEngine engine;
  int _lastEventSerial = -1;
  int _goalFxSerial = 0;
  bool _showGoalFx = false;
  bool _finalModalShown = false;
  bool _calculatingBatch = false;
  int _calculatedSimulations = 0;
  final List<SimulationScore> _batchScores = [];
  @override
  void initState() {
    super.initState();
    engine = MatchEngine(
      yellow: widget.yellow,
      blue: widget.blue,
      yellowFormation: widget.yellowFormation,
      blueFormation: widget.blueFormation,
      yellowIdentity: widget.yellowIdentity,
      blueIdentity: widget.blueIdentity,
      matchLength: widget.matchLength,
    );
    engine.addListener(_handleEngineEvent);
  }

  @override
  void dispose() {
    engine.removeListener(_handleEngineEvent);
    engine.dispose();
    super.dispose();
  }

  void _handleEngineEvent() {
    if (_lastEventSerial == engine.eventSerial) return;
    _lastEventSerial = engine.eventSerial;
    final message = engine.event;

    if (message.contains('GOOOOOOL')) {
      _goalFxSerial++;
      _showGoalFx = true;
      Timer(const Duration(milliseconds: 2200), () {
        if (mounted) setState(() => _showGoalFx = false);
      });
    }

    if (engine.isFinished && !_finalModalShown) {
      _finalModalShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _completeSimulationBatch();
      });
    }
    if (mounted) setState(() {});
  }

  void _togglePlay() => engine.toggle();

  void _restartMatch() {
    _finalModalShown = false;
    _calculatingBatch = false;
    _calculatedSimulations = 0;
    _batchScores.clear();
    engine.restart();
  }

  Future<void> _completeSimulationBatch() async {
    _batchScores
      ..clear()
      ..add(SimulationScore(engine.score[0], engine.score[1]));
    _calculatedSimulations = 1;

    if (widget.simulationCount > 1) {
      setState(() => _calculatingBatch = true);
      for (var index = 1; index < widget.simulationCount; index++) {
        final simulation = MatchEngine(
          yellow: widget.yellow,
          blue: widget.blue,
          yellowFormation: widget.yellowFormation,
          blueFormation: widget.blueFormation,
          yellowIdentity: widget.yellowIdentity,
          blueIdentity: widget.blueIdentity,
          matchLength: widget.matchLength,
        );
        simulation.skipToEnd();
        _batchScores.add(
          SimulationScore(simulation.score[0], simulation.score[1]),
        );
        simulation.dispose();
        _calculatedSimulations = index + 1;
        if (index % 5 == 0 || index == widget.simulationCount - 1) {
          if (mounted) setState(() {});
          await Future<void>.delayed(Duration.zero);
        }
      }
    }

    if (!mounted) return;
    setState(() => _calculatingBatch = false);
    await _showFinalStats(SimulationStats(List.unmodifiable(_batchScores)));
  }

  void _skipSimulation() {
    engine.skipToEnd();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: ink,
    body: SafeArea(
      child: AnimatedBuilder(
        animation: engine,
        builder: (context, _) {
          final seconds = engine.secondsLeft.ceil();
          return Stack(
            children: [
              Column(
                children: [
                  Container(
                    color: paper,
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back),
                          style: IconButton.styleFrom(
                            side: const BorderSide(color: ink, width: 2),
                            shape: const RoundedRectangleBorder(),
                            backgroundColor: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 9),
                        AppBrand(
                          compact: true,
                          onTap: () => confirmReturnHome(context),
                        ),
                        const Spacer(),
                        Text(
                          '${engine.half}ºT',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: signalRed,
                            border: Border.all(color: ink, width: 3),
                          ),
                          child: Text(
                            '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _scoreboard(),
                  Container(
                    width: double.infinity,
                    color: signalYellow,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Text(
                      engine.event,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) => Center(
                        child: AspectRatio(
                          aspectRatio: .64,
                          child: CustomPaint(painter: PitchPainter(engine)),
                        ),
                      ),
                    ),
                  ),
                  _possession(),
                  Container(
                    color: paper,
                    padding: const EdgeInsets.fromLTRB(11, 9, 11, 12),
                    child: SafeArea(
                      top: false,
                      child: Row(
                        children: [
                          Expanded(
                            child: BrutalButton(
                              label: engine.isFinished
                                  ? 'NOVA PARTIDA'
                                  : engine.isRunning
                                  ? 'PAUSAR'
                                  : 'JOGAR',
                              icon: engine.isFinished
                                  ? Icons.replay
                                  : engine.isRunning
                                  ? Icons.pause
                                  : Icons.play_arrow,
                              onPressed: engine.isFinished
                                  ? _restartMatch
                                  : _togglePlay,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: BrutalButton(
                              label: 'PULAR SIMULAÇÃO',
                              color: Colors.white,
                              fontSize: 9,
                              onPressed: engine.isFinished
                                  ? null
                                  : _skipSimulation,
                            ),
                          ),
                          const SizedBox(width: 10),
                          BrutalButton(
                            label: '',
                            icon: Icons.restart_alt,
                            color: Colors.white,
                            expanded: false,
                            onPressed: _restartMatch,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (_showGoalFx)
                Positioned.fill(
                  child: GoalCelebration(key: ValueKey(_goalFxSerial)),
                ),
              if (_calculatingBatch)
                Positioned.fill(
                  child: Container(
                    color: const Color(0xDD111111),
                    alignment: Alignment.center,
                    child: BrutalBox(
                      color: signalYellow,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.query_stats, size: 34),
                          const SizedBox(height: 8),
                          const Text(
                            'SIMULANDO A SÉRIE...',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '$_calculatedSimulations / ${widget.simulationCount}',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );

  Future<void> _showFinalStats(SimulationStats series) async {
    if (series.scores.length > 1) {
      await _showSeriesStats(series);
      return;
    }
    final yellowWon = engine.score[0] > engine.score[1];
    final blueWon = engine.score[1] > engine.score[0];
    final title = yellowWon
        ? '${widget.yellowIdentity.name} VENCE!'
        : blueWon
        ? '${widget.blueIdentity.name} VENCE!'
        : 'DEU EMPATE!';
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(18),
        shape: const RoundedRectangleBorder(),
        backgroundColor: Colors.transparent,
        child: BrutalBox(
          padding: EdgeInsets.zero,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    color: signalYellow,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        const Text(
                          'APITO FINAL',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    color: ink,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    child: Text(
                      '${engine.score[0]}  :  ${engine.score[1]}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        _finalStat(
                          'POSSE DE BOLA',
                          engine.yellowPossession,
                          100 - engine.yellowPossession,
                          suffix: '%',
                        ),
                        _finalStat('CHUTES', engine.shots[0], engine.shots[1]),
                        _finalStat(
                          'ESCANTEIOS',
                          engine.corners[0],
                          engine.corners[1],
                        ),
                        _finalStat('FALTAS', engine.fouls[0], engine.fouls[1]),
                        _finalStat(
                          'CARTÕES AMARELOS',
                          engine.yellowCards[0],
                          engine.yellowCards[1],
                        ),
                        _finalStat(
                          'CARTÕES VERMELHOS',
                          engine.redCards[0],
                          engine.redCards[1],
                        ),
                        _finalStat(
                          'LATERAIS',
                          engine.throwIns[0],
                          engine.throwIns[1],
                        ),
                        const SizedBox(height: 12),
                        BrutalButton(
                          label: 'SALVAR NO HISTÓRICO',
                          icon: Icons.bookmark_add_outlined,
                          onPressed: () => _saveResult(series),
                        ),
                        const SizedBox(height: 10),
                        BrutalButton(
                          label: 'CRIAR CARD / WHATSAPP',
                          icon: Icons.ios_share,
                          color: Colors.white,
                          onPressed: () => _shareResult(series),
                        ),
                        const SizedBox(height: 10),
                        BrutalButton(
                          label: 'JOGAR REVANCHE',
                          icon: Icons.replay,
                          onPressed: () {
                            Navigator.pop(dialogContext);
                            _restartMatch();
                          },
                        ),
                        const SizedBox(height: 10),
                        BrutalButton(
                          label: 'ALTERAR OS TIMES',
                          icon: Icons.tune,
                          color: Colors.white,
                          onPressed: () {
                            Navigator.pop(dialogContext);
                            Navigator.pop(context);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showSeriesStats(SimulationStats stats) async {
    final leader = stats.leader;
    final title = leader == null
        ? 'SÉRIE EQUILIBRADA!'
        : '${engine.teamName(leader)} VENCEU MAIS!';
    final perspective = leader == null
        ? 'ORDEM: ${widget.yellowIdentity.name} × ${widget.blueIdentity.name}'
        : 'ORDEM: ${engine.teamName(leader)} × ADVERSÁRIO';

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        shape: const RoundedRectangleBorder(),
        backgroundColor: Colors.transparent,
        child: BrutalBox(
          padding: EdgeInsets.zero,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    color: signalYellow,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Text(
                          '${stats.scores.length} SIMULAÇÕES',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.8,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    color: ink,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 13,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _outcomeBox(
                            widget.yellowIdentity.name,
                            stats.yellowWins,
                            signalYellow,
                            ink,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _outcomeBox(
                            'EMPATES',
                            stats.draws,
                            Colors.white,
                            ink,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _outcomeBox(
                            widget.blueIdentity.name,
                            stats.blueWins,
                            signalBlue,
                            Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Text(
                          perspective,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: .8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _seriesMetric(
                          'MÉDIA DOS PLACARES',
                          '${_formatNumber(stats.averageFor)} × ${_formatNumber(stats.averageAgainst)}',
                        ),
                        _seriesMetric(
                          'MEDIANA DOS PLACARES',
                          '${_formatNumber(stats.medianFor)} × ${_formatNumber(stats.medianAgainst)}',
                        ),
                        _seriesMetric('MODA DOS PLACARES', stats.modeScore),
                        const SizedBox(height: 7),
                        const Text(
                          'Média e mediana usam todos os jogos, na perspectiva indicada acima. A moda é o placar exato mais frequente.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 8,
                            height: 1.35,
                            color: Colors.black54,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        BrutalButton(
                          label: 'SALVAR NO HISTÓRICO',
                          icon: Icons.bookmark_add_outlined,
                          onPressed: () => _saveResult(stats),
                        ),
                        const SizedBox(height: 10),
                        BrutalButton(
                          label: 'CRIAR CARD / WHATSAPP',
                          icon: Icons.ios_share,
                          color: Colors.white,
                          onPressed: () => _shareResult(stats),
                        ),
                        const SizedBox(height: 10),
                        BrutalButton(
                          label: 'SIMULAR NOVAMENTE',
                          icon: Icons.replay,
                          onPressed: () {
                            Navigator.pop(dialogContext);
                            _restartMatch();
                          },
                        ),
                        const SizedBox(height: 10),
                        BrutalButton(
                          label: 'ALTERAR CONFIGURAÇÕES',
                          icon: Icons.tune,
                          color: Colors.white,
                          onPressed: () {
                            Navigator.pop(dialogContext);
                            Navigator.pop(context);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _outcomeBox(String label, int value, Color color, Color foreground) =>
      Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: TextStyle(
                color: foreground,
                fontSize: 25,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: foreground,
                fontSize: 8,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      );

  Widget _seriesMetric(String label, String value) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 9),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: ink, width: 2)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900),
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
        ),
      ],
    ),
  );

  String _formatNumber(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(1).replaceFirst('.', ',');

  SavedMatch _snapshot(
    SimulationStats stats, {
    required String title,
    String notes = '',
  }) => SavedMatch(
    id: DateTime.now().microsecondsSinceEpoch.toString(),
    title: title,
    notes: notes,
    createdAt: DateTime.now(),
    yellowFormation: widget.yellowFormation.name,
    blueFormation: widget.blueFormation.name,
    yellowTeamName: widget.yellowIdentity.name,
    blueTeamName: widget.blueIdentity.name,
    yellowTeamColor: widget.yellowIdentity.color.toARGB32(),
    blueTeamColor: widget.blueIdentity.color.toARGB32(),
    scores: List.unmodifiable(stats.scores),
    metrics: MatchMetrics(
      yellowPossession: engine.yellowPossession,
      shots: List.unmodifiable(engine.shots),
      corners: List.unmodifiable(engine.corners),
      fouls: List.unmodifiable(engine.fouls),
      throwIns: List.unmodifiable(engine.throwIns),
      yellowCards: List.unmodifiable(engine.yellowCards),
      redCards: List.unmodifiable(engine.redCards),
    ),
    yellowPlayers: widget.yellow.map(SavedPlayer.fromPlayer).toList(),
    bluePlayers: widget.blue.map(SavedPlayer.fromPlayer).toList(),
  );

  String _defaultSnapshotTitle(SimulationStats stats) =>
      stats.scores.length == 1
      ? '${widget.yellowIdentity.name} ${stats.scores.first.yellowGoals} × ${stats.scores.first.blueGoals} ${widget.blueIdentity.name}'
      : '${stats.scores.length} simulações — ${stats.leader == null ? 'Série equilibrada' : engine.teamName(stats.leader!)}';

  Future<void> _saveResult(SimulationStats stats) async {
    final titleController = TextEditingController(
      text: _defaultSnapshotTitle(stats),
    );
    final notesController = TextEditingController();
    final values = await showDialog<(String, String)>(
      context: context,
      builder: (saveContext) => AlertDialog(
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: ink, width: 3),
        ),
        title: const Text('SALVAR PARTIDA'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                maxLength: 50,
                decoration: const InputDecoration(
                  labelText: 'Nome do cenário',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: notesController,
                maxLength: 180,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Anotações (opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(saveContext),
            child: const Text('CANCELAR'),
          ),
          FilledButton(
            onPressed: () {
              final title = titleController.text.trim();
              if (title.isEmpty) return;
              Navigator.pop(saveContext, (title, notesController.text.trim()));
            },
            child: const Text('SALVAR'),
          ),
        ],
      ),
    );
    titleController.dispose();
    notesController.dispose();
    if (values == null) return;
    await _historyRepository.save(
      _snapshot(stats, title: values.$1, notes: values.$2),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Partida salva neste dispositivo.')),
    );
  }

  Future<void> _shareResult(SimulationStats stats) => showMatchShareDialog(
    context,
    _snapshot(stats, title: _defaultSnapshotTitle(stats)),
  );

  Widget _finalStat(
    String label,
    int yellow,
    int blue, {
    String suffix = '',
  }) => Container(
    padding: const EdgeInsets.symmetric(vertical: 9),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: ink, width: 2)),
    ),
    child: Row(
      children: [
        SizedBox(
          width: 54,
          child: Text(
            '$yellow$suffix',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
        ),
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900),
          ),
        ),
        SizedBox(
          width: 54,
          child: Text(
            '$blue$suffix',
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    ),
  );

  Widget _scoreboard() => Container(
    color: ink,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    child: Row(
      children: [
        Expanded(child: _team(TeamSide.yellow, false)),
        Text(
          '${engine.score[0]} : ${engine.score[1]}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 31,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
        Expanded(child: _team(TeamSide.blue, true)),
      ],
    ),
  );

  Widget _team(TeamSide side, bool right) => Row(
    mainAxisAlignment: right ? MainAxisAlignment.end : MainAxisAlignment.start,
    children: right
        ? [
            Flexible(
              child: Text(
                engine.teamName(side),
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 7),
            _dot(side),
          ]
        : [
            _dot(side),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                engine.teamName(side),
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
  );
  Widget _dot(TeamSide side) => Container(
    width: 15,
    height: 15,
    decoration: BoxDecoration(
      color: engine.teamColor(side),
      border: Border.all(color: Colors.white, width: 2),
      shape: BoxShape.circle,
    ),
  );

  Widget _possession() {
    final y = engine.yellowPossession;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 9),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'POSSE  $y%',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                '${100 - y}%  POSSE',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRect(
            child: Row(
              children: [
                Expanded(
                  flex: y == 0 ? 1 : y,
                  child: Container(height: 9, color: signalYellow),
                ),
                Expanded(
                  flex: y == 100 ? 1 : 100 - y,
                  child: Container(height: 9, color: signalBlue),
                ),
              ],
            ),
          ),
          const SizedBox(height: 7),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _stat('CHUTES', engine.shots),
              _stat('ESC', engine.corners),
              _stat('FALTAS', engine.fouls),
              _stat('LATERAIS', engine.throwIns),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, List<int> values) => Text(
    '$label ${values[0]}—${values[1]}',
    style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w900),
  );
}
