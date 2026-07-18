import 'dart:math';
import 'package:flutter/material.dart';
import '../models/game_models.dart';
import '../widgets/brutal_widgets.dart';
import '../widgets/player_editor_dialog.dart';
import '../widgets/squad_setup_pitch.dart';
import 'formation_editor_screen.dart';
import 'match_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _teams = [defaultTeam(), defaultTeam()];
  final _identities = defaultTeamIdentities();
  final _formations = [tacticalFormations.first, tacticalFormations.first];
  final List<TacticalFormation> _availableFormations = [...tacticalFormations];
  final _random = Random();
  int _simulationCount = 1;
  MatchLength _matchLength = MatchLength.quick30;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _setAll(int team, int value) => setState(() {
    for (final player in _teams[team]) {
      player.rating = value;
    }
  });

  void _randomize(int team) => setState(() {
    for (final player in _teams[team]) {
      player.attributes.finishing = 45 + _random.nextInt(51);
      player.attributes.passing = 45 + _random.nextInt(51);
      player.attributes.defense = 45 + _random.nextInt(51);
      player.attributes.speed = 45 + _random.nextInt(51);
      player.attributes.dribbling = player.isGoalkeeper
          ? 0
          : 45 + _random.nextInt(51);
      player.attributes.goalkeeping = player.isGoalkeeper
          ? 45 + _random.nextInt(51)
          : 0;
    }
  });

  int _teamOverall(int team) =>
      (_teams[team].fold<int>(0, (sum, player) => sum + player.rating) / 11)
          .round();

  void _changeFormation(int team, TacticalFormation formation) {
    setState(() {
      _formations[team] = formation;
      for (var index = 0; index < 11; index++) {
        final player = _teams[team][index];
        final wasGoalkeeper = player.isGoalkeeper;
        player.role = formation.roles[index];
        if (!wasGoalkeeper && player.isGoalkeeper) {
          player.attributes.goalkeeping = 70;
          player.attributes.dribbling = 0;
        } else if (wasGoalkeeper && !player.isGoalkeeper) {
          player.attributes.goalkeeping = 0;
          player.attributes.dribbling = 70;
        }
      }
    });
  }

  Future<void> _editPlayer(int team, int index) async {
    final numbers = _teams[team]
        .where((player) => player != _teams[team][index])
        .map((player) => player.number)
        .toSet();
    final updated = await showPlayerEditorDialog(
      context: context,
      player: _teams[team][index],
      teamColor: _identities[team].color,
      usedNumbers: numbers,
    );
    if (updated == null || !mounted) return;
    setState(() => _teams[team][index] = updated);
  }

  void _movePlayer(int team, int index, Offset position) {
    final customName = 'Personalizada ${team + 1}';
    final custom = TacticalFormation(
      name: customName,
      style: 'Posicionamento manual direto no campo',
      roles: [..._formations[team].roles],
      positions: [..._formations[team].positions]..[index] = position,
    );
    setState(() {
      _availableFormations.removeWhere(
        (formation) => formation.name == customName,
      );
      _availableFormations.add(custom);
      _formations[team] = custom;
    });
  }

  Future<void> _openFormationEditor(int team) async {
    final edited = await showDialog<TacticalFormation>(
      context: context,
      useSafeArea: false,
      builder: (_) => Dialog.fullscreen(
        child: FormationEditorScreen(
          formation: _formations[team],
          side: TeamSide.values[team],
          identity: _identities[team],
          players: _teams[team],
        ),
      ),
    );
    if (edited == null || !mounted) return;

    final customName = 'Personalizada ${team + 1}';
    final custom = TacticalFormation(
      name: customName,
      style: 'Posicionamento manual no campo ampliado',
      roles: [...edited.roles],
      positions: [...edited.positions],
    );
    setState(() {
      _availableFormations.removeWhere(
        (formation) => formation.name == customName,
      );
      _availableFormations.add(custom);
      _formations[team] = custom;
    });
  }

  Future<void> _editTeam(int team) async {
    final controller = TextEditingController(text: _identities[team].name);
    var selectedColor = _identities[team].color;
    const colors = [
      Color(0xFFFFE600),
      Color(0xFF2055FF),
      Color(0xFFFF3B18),
      Color(0xFF16A05D),
      Color(0xFF8D3BFF),
      Color(0xFFFF7A00),
      Color(0xFF00B8C8),
      Color(0xFFFF4FA3),
      Color(0xFF111111),
      Color(0xFFF7F7F7),
    ];
    final updated = await showDialog<TeamIdentity>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: const RoundedRectangleBorder(
            side: BorderSide(color: ink, width: 3),
          ),
          title: const Text('EDITAR TIME'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  maxLength: 22,
                  decoration: const InputDecoration(
                    labelText: 'Nome do time',
                    border: OutlineInputBorder(),
                  ),
                ),
                const Text(
                  'COR DO UNIFORME',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    for (final color in colors)
                      GestureDetector(
                        key: ValueKey('team-color-${color.toARGB32()}'),
                        onTap: () =>
                            setDialogState(() => selectedColor = color),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: ink,
                              width: selectedColor == color ? 5 : 2,
                            ),
                          ),
                          child: selectedColor == color
                              ? Icon(
                                  Icons.check,
                                  size: 18,
                                  color: color.computeLuminance() > .48
                                      ? ink
                                      : Colors.white,
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('CANCELAR'),
            ),
            FilledButton(
              onPressed: () {
                final name = controller.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(
                  dialogContext,
                  TeamIdentity(name: name, color: selectedColor),
                );
              },
              child: const Text('SALVAR'),
            ),
          ],
        ),
      ),
    );
    // Aguarda a animação de fechamento deixar de usar o campo de texto.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    controller.dispose();
    if (updated == null || !mounted) return;
    setState(() => _identities[team] = updated);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          _header(),
          _teamTabs(),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              physics: const NeverScrollableScrollPhysics(),
              children: [_teamBoard(0), _teamBoard(1)],
            ),
          ),
          _simulationFooter(),
        ],
      ),
    ),
  );

  Widget _header() => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            AppBrand(compact: true, onTap: () => confirmReturnHome(context)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: signalYellow,
                border: Border.all(color: ink, width: 3),
              ),
              child: Text(
                '11 × 11\n${_matchLength.label}',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      ),
      Container(
        width: double.infinity,
        color: ink,
        padding: const EdgeInsets.fromLTRB(15, 9, 15, 10),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '01 / FORMAÇÃO E ELENCO',
              style: TextStyle(
                color: signalYellow,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.3,
              ),
            ),
            Text(
              'MONTE SUA PRANCHETA',
              style: TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.w900,
                letterSpacing: -.7,
              ),
            ),
            Text(
              'Escolha a tática e toque nos jogadores para editar atributos.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _teamTabs() => Container(
    color: Colors.white,
    child: TabBar(
      controller: _tabs,
      onTap: (_) => setState(() {}),
      indicatorWeight: 5,
      indicatorColor: _identities[_tabs.index].color,
      labelColor: ink,
      unselectedLabelColor: Colors.black45,
      labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
      tabs: [
        Tab(child: _teamTab(0)),
        Tab(child: _teamTab(1)),
      ],
    ),
  );

  Widget _teamTab(int team) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Container(
        width: 13,
        height: 13,
        decoration: BoxDecoration(
          color: _identities[team].color,
          border: Border.all(color: ink, width: 2),
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: 7),
      Flexible(
        child: Text(_identities[team].name, overflow: TextOverflow.ellipsis),
      ),
    ],
  );

  Widget _teamBoard(int team) {
    final side = TeamSide.values[team];
    final identity = _identities[team];
    return Column(
      children: [
        _formationSelector(team),
        Container(
          color: identity.color.withAlpha(52),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              const Icon(Icons.touch_app, size: 16),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'TOQUE PARA EDITAR • ARRASTE PARA MOVER',
                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900),
                ),
              ),
              IconButton(
                key: ValueKey('edit-team-$team'),
                tooltip: 'Editar nome e cor do time',
                visualDensity: VisualDensity.compact,
                onPressed: () => _editTeam(team),
                icon: const Icon(Icons.edit_outlined, size: 17),
              ),
              Text(
                'GERAL ${_teamOverall(team)}',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        Material(
          color: Colors.white,
          child: InkWell(
            key: ValueKey('open-formation-editor-$team'),
            onTap: () => _openFormationEditor(team),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: ink, width: 2),
                  bottom: BorderSide(color: ink, width: 2),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.open_in_full, size: 17, color: identity.color),
                  const SizedBox(width: 8),
                  const Flexible(
                    child: Text(
                      'AMPLIAR VISÃO E EDITAR POSICIONAMENTO',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, size: 18),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: Container(
            color: const Color(0xFFE9E4CF),
            padding: const EdgeInsets.all(10),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: SquadSetupPitch(
                  players: _teams[team],
                  formation: _formations[team],
                  side: side,
                  identity: identity,
                  onPlayerTap: (index) => _editPlayer(team, index),
                  onPlayerMoved: (index, position) =>
                      _movePlayer(team, index, position),
                ),
              ),
            ),
          ),
        ),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
          child: Row(
            children: [
              const Text(
                'TODOS:',
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900),
              ),
              const SizedBox(width: 6),
              for (final value in [50, 70, 85])
                Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: ActionChip(
                    label: Text('$value'),
                    visualDensity: VisualDensity.compact,
                    side: const BorderSide(color: ink, width: 2),
                    shape: const RoundedRectangleBorder(),
                    backgroundColor: Colors.white,
                    onPressed: () => _setAll(team, value),
                  ),
                ),
              const Spacer(),
              IconButton(
                tooltip: 'Sortear atributos',
                visualDensity: VisualDensity.compact,
                style: IconButton.styleFrom(
                  backgroundColor: identity.color,
                  foregroundColor: identity.foreground,
                  side: const BorderSide(color: ink, width: 2),
                  shape: const RoundedRectangleBorder(),
                ),
                onPressed: () => _randomize(team),
                icon: const Icon(Icons.casino_outlined, size: 18),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _formationSelector(int team) => Container(
    color: Colors.white,
    padding: const EdgeInsets.fromLTRB(11, 7, 9, 7),
    child: Row(
      children: [
        Container(
          width: 37,
          height: 37,
          decoration: BoxDecoration(
            color: _identities[team].color,
            border: Border.all(color: ink, width: 2),
          ),
          child: Icon(
            Icons.grid_view_rounded,
            color: _identities[team].foreground,
            size: 19,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '1º ESCOLHA A FORMAÇÃO',
                style: TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              DropdownButtonHideUnderline(
                child: DropdownButton<TacticalFormation>(
                  value: _formations[team],
                  isDense: true,
                  isExpanded: true,
                  icon: const Icon(Icons.expand_more, color: ink),
                  style: const TextStyle(
                    color: ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'monospace',
                  ),
                  items: _availableFormations
                      .map(
                        (formation) => DropdownMenuItem(
                          value: formation,
                          child: Text(formation.name),
                        ),
                      )
                      .toList(),
                  onChanged: (formation) {
                    if (formation != null) _changeFormation(team, formation);
                  },
                ),
              ),
              Text(
                _formations[team].style,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _simulationFooter() => Container(
    decoration: const BoxDecoration(
      color: paper,
      border: Border(top: BorderSide(color: ink, width: 3)),
    ),
    padding: const EdgeInsets.fromLTRB(11, 7, 11, 10),
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Text(
                'DURAÇÃO',
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900),
              ),
              const SizedBox(width: 9),
              for (final length in MatchLength.values)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      key: ValueKey('match-length-${length.name}'),
                      selected: _matchLength == length,
                      showCheckmark: false,
                      label: SizedBox(
                        width: double.infinity,
                        child: Text(
                          '${length.label} · ${length.description}',
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      labelStyle: const TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                      ),
                      selectedColor: signalYellow,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: ink, width: 2),
                      shape: const RoundedRectangleBorder(),
                      onSelected: (_) => setState(() => _matchLength = length),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              const Text(
                'SIMULAÇÕES',
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900),
              ),
              Expanded(
                child: Slider(
                  value: _simulationCount.toDouble(),
                  min: 1,
                  max: 100,
                  divisions: 99,
                  activeColor: signalRed,
                  onChanged: (value) =>
                      setState(() => _simulationCount = value.round()),
                ),
              ),
              Container(
                width: 45,
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: signalYellow,
                  border: Border.all(color: ink, width: 2),
                ),
                child: Text(
                  '$_simulationCount×',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          BrutalButton(
            label: 'IR PARA O JOGO',
            icon: Icons.arrow_forward,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => MatchScreen(
                  yellow: _teams[0],
                  blue: _teams[1],
                  yellowFormation: _formations[0],
                  blueFormation: _formations[1],
                  simulationCount: _simulationCount,
                  yellowIdentity: _identities[0].copy(),
                  blueIdentity: _identities[1].copy(),
                  matchLength: _matchLength,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
