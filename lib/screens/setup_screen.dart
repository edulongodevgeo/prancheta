import 'dart:math';
import 'package:flutter/material.dart';
import '../models/game_models.dart';
import '../widgets/brutal_widgets.dart';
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
  final _formations = [tacticalFormations.first, tacticalFormations.first];
  final List<TacticalFormation> _availableFormations = [...tacticalFormations];
  final _random = Random();
  int _simulationCount = 1;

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

  void _setAll(int value) => setState(() {
    for (final p in _teams[_tabs.index]) {
      p.rating = value;
    }
  });
  void _randomize() => setState(() {
    for (final p in _teams[_tabs.index]) {
      p.rating = 45 + _random.nextInt(51);
    }
  });

  void _changeFormation(int team, TacticalFormation formation) {
    setState(() {
      _formations[team] = formation;
      for (var i = 0; i < 11; i++) {
        _teams[team][i].role = formation.roles[i];
      }
    });
  }

  Future<void> _editFormation(int team) async {
    final edited = await Navigator.of(context).push<TacticalFormation>(
      MaterialPageRoute(
        builder: (_) => FormationEditorScreen(
          formation: _formations[team],
          side: TeamSide.values[team],
        ),
      ),
    );
    if (edited == null || !mounted) return;
    final customName = 'Personalizada ${TeamSide.values[team].name}';
    final custom = TacticalFormation(
      name: customName,
      style: edited.style,
      roles: [...edited.roles],
      positions: [...edited.positions],
    );
    setState(() {
      _availableFormations.removeWhere(
        (formation) => formation.name == customName,
      );
      _availableFormations.add(custom);
    });
    _changeFormation(team, custom);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 9),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const AppBrand(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: signalYellow,
                    border: Border.all(color: ink, width: 3),
                  ),
                  child: const Text(
                    '11 × 11\n30 SEG',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            color: ink,
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '01 / MONTE OS TIMES',
                  style: TextStyle(
                    color: signalYellow,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'QUEM É MELHOR?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
                Text(
                  'As notas mudam velocidade, passes, disputas e chutes.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabs,
              onTap: (_) => setState(() {}),
              indicatorWeight: 5,
              indicatorColor: _tabs.index == 0 ? signalYellow : signalBlue,
              labelColor: ink,
              unselectedLabelColor: Colors.black45,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
              tabs: [
                Tab(child: _teamTab(TeamSide.yellow)),
                Tab(child: _teamTab(TeamSide.blue)),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [_roster(0), _roster(1)],
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              color: paper,
              border: Border(top: BorderSide(color: ink, width: 3)),
            ),
            padding: const EdgeInsets.fromLTRB(13, 10, 13, 13),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Text(
                        'QUANTAS SIMULAÇÕES?',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: _simulationCount > 1
                            ? () => setState(() => _simulationCount--)
                            : null,
                        icon: const Icon(Icons.remove, size: 18),
                        visualDensity: VisualDensity.compact,
                      ),
                      Container(
                        width: 48,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: signalYellow,
                          border: Border.all(color: ink, width: 2),
                        ),
                        child: Text(
                          '$_simulationCount×',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _simulationCount < 100
                            ? () => setState(() => _simulationCount++)
                            : null,
                        icon: const Icon(Icons.add, size: 18),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  SizedBox(
                    height: 27,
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
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Expanded(
                        child: BrutalButton(
                          label: 'SORTEAR',
                          icon: Icons.casino_outlined,
                          color: Colors.white,
                          onPressed: _randomize,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: BrutalButton(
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
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _teamTab(TeamSide side) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Container(
        width: 13,
        height: 13,
        decoration: BoxDecoration(
          color: side.color,
          border: Border.all(color: ink, width: 2),
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: 7),
      Text(side.name),
    ],
  );

  Widget _roster(int team) => Column(
    children: [
      Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: team == 0 ? signalYellow : signalBlue,
                border: Border.all(color: ink, width: 2),
              ),
              child: Icon(
                Icons.grid_view_rounded,
                color: team == 0 ? ink : Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'FORMAÇÃO TÁTICA',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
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
                        fontSize: 17,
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
                        if (formation != null) {
                          _changeFormation(team, formation);
                        }
                      },
                    ),
                  ),
                  Text(
                    _formations[team].style,
                    style: const TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              tooltip: 'Personalizar posições',
              onPressed: () => _editFormation(team),
              icon: const Icon(Icons.open_with, size: 20),
              style: IconButton.styleFrom(
                backgroundColor: signalYellow,
                side: const BorderSide(color: ink, width: 2),
                shape: const RoundedRectangleBorder(),
              ),
            ),
          ],
        ),
      ),
      Container(
        color: team == 0 ? const Color(0xFFFFF8B5) : const Color(0xFFCBD5FF),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        child: Row(
          children: [
            const Text(
              'ATALHOS:',
              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900),
            ),
            const SizedBox(width: 8),
            for (final value in [50, 70, 85])
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ActionChip(
                  label: Text('$value'),
                  visualDensity: VisualDensity.compact,
                  side: const BorderSide(color: ink, width: 2),
                  shape: const RoundedRectangleBorder(),
                  backgroundColor: Colors.white,
                  onPressed: () => _setAll(value),
                ),
              ),
            const Spacer(),
            Text(
              'MÉDIA ${(_teams[team].fold<int>(0, (s, p) => s + p.rating) / 11).round()}',
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
      Expanded(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(12, 9, 12, 16),
          itemCount: 11,
          separatorBuilder: (_, _) => const SizedBox(height: 7),
          itemBuilder: (context, i) {
            final p = _teams[team][i];
            final side = TeamSide.values[team];
            return Container(
              padding: const EdgeInsets.fromLTRB(8, 7, 8, 7),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: ink, width: 2),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: side.color,
                      border: Border.all(color: ink, width: 2),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '${p.number}',
                        style: TextStyle(
                          color: side.foreground,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 31,
                    child: Text(
                      p.role,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      value: p.rating.toDouble(),
                      min: 0,
                      max: 100,
                      divisions: 100,
                      activeColor: side.color,
                      inactiveColor: Colors.black12,
                      onChanged: (v) => setState(() => p.rating = v.round()),
                    ),
                  ),
                  Container(
                    width: 43,
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    decoration: BoxDecoration(
                      color: p.rating >= 80 ? signalYellow : Colors.white,
                      border: Border.all(color: ink, width: 2),
                    ),
                    child: Text(
                      '${p.rating}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ],
  );
}
