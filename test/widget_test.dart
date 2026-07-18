import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prancheta_futebol/game/match_engine.dart';
import 'package:prancheta_futebol/game/simulation_stats.dart';
import 'package:prancheta_futebol/main.dart';
import 'package:prancheta_futebol/models/game_models.dart';
import 'package:prancheta_futebol/models/saved_match.dart';

void main() {
  test('todas as formações possuem onze jogadores e goleiro', () {
    expect(tacticalFormations.length, 21);
    expect(
      tacticalFormations.map((formation) => formation.name).toSet().length,
      tacticalFormations.length,
    );
    for (final formation in tacticalFormations) {
      expect(formation.roles.length, 11, reason: formation.name);
      expect(formation.positions.length, 11, reason: formation.name);
      expect(formation.roles.first, 'GOL', reason: formation.name);
    }
  });

  test('calcula vitórias, média, mediana e moda dos placares', () {
    final stats = SimulationStats(const [
      SimulationScore(2, 1),
      SimulationScore(2, 1),
      SimulationScore(3, 0),
      SimulationScore(0, 1),
      SimulationScore(1, 1),
    ]);

    expect(stats.yellowWins, 3);
    expect(stats.blueWins, 1);
    expect(stats.draws, 1);
    expect(stats.leader, TeamSide.yellow);
    expect(stats.averageFor, 1.6);
    expect(stats.averageAgainst, .8);
    expect(stats.medianFor, 2);
    expect(stats.medianAgainst, 1);
    expect(stats.modeScore, '2 × 1  (2×)');
  });

  test('separa atributos de linha e técnica de goleiro', () {
    final team = defaultTeam();
    expect(team.first.attributes.goalkeeping, 70);
    expect(team[1].attributes.goalkeeping, 0);

    team[9].attributes.finishing = 96;
    team[9].attributes.passing = 81;
    team[9].attributes.dribbling = 90;
    expect(team[9].attributes.finishing, 96);
    expect(team[9].attributes.passing, 81);
    expect(team[9].attributes.dribbling, 90);
    expect(team[9].rating, 81);
  });

  testWidgets('abre a configuração dos dois times', (tester) async {
    await tester.pumpWidget(const PranchetaApp());
    expect(find.text('ESTRATÉGIA\nEM MOVIMENTO.'), findsOneWidget);
    await tester.tap(find.text('NOVA SIMULAÇÃO'));
    await tester.pumpAndSettle();
    expect(find.text('MONTE SUA PRANCHETA'), findsOneWidget);
    expect(find.text('AMARELOS'), findsOneWidget);
    expect(find.text('AZUIS'), findsOneWidget);
    expect(find.text('TOQUE PARA EDITAR • ARRASTE PARA MOVER'), findsOneWidget);
    expect(find.text('IR PARA O JOGO'), findsOneWidget);
  });

  testWidgets('seleciona a partida cadenciada de um minuto', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const PranchetaApp());
    await tester.tap(find.text('NOVA SIMULAÇÃO'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('match-length-cadenced60')));
    await tester.pump();

    expect(find.text('11 × 11\n1 MIN'), findsOneWidget);
  });

  testWidgets('abre radar do goleiro a partir do campo', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const PranchetaApp());
    await tester.tap(find.text('NOVA SIMULAÇÃO'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('setup-player-0-0')));
    await tester.pumpAndSettle();

    expect(find.text('EDITAR GOL'), findsOneWidget);
    expect(find.text('TÉCNICA DE GOLEIRO'), findsOneWidget);
    expect(find.text('FINALIZAÇÃO'), findsOneWidget);
    expect(find.text('NOME / APELIDO'), findsOneWidget);
    expect(find.text('CAMISA'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Muralha');
    await tester.enterText(find.byType(TextFormField).at(1), '30');
    await tester.tap(find.text('SALVAR'));
    await tester.pumpAndSettle();

    expect(find.text('MURALHA · GOL'), findsOneWidget);
  });

  testWidgets('edita identidade e move jogador direto no campo', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const PranchetaApp());
    await tester.tap(find.text('NOVA SIMULAÇÃO'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('edit-team-0')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Canarinhos');
    await tester.tap(find.byKey(const ValueKey('team-color-4287446015')));
    await tester.tap(find.text('SALVAR'));
    await tester.pumpAndSettle();
    expect(find.text('Canarinhos'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('setup-player-0-9')),
      const Offset(0, -50),
    );
    await tester.pumpAndSettle();
    expect(find.text('Personalizada 1'), findsOneWidget);
  });

  testWidgets('abre o campo ampliado para editar o posicionamento', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const PranchetaApp());
    await tester.tap(find.text('NOVA SIMULAÇÃO'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('open-formation-editor-0')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('formation-editor-screen')),
      findsOneWidget,
    );
    expect(find.text('ARRASTE OS 11 JOGADORES PELO GRID'), findsOneWidget);
  });

  testWidgets('marca pergunta antes de retornar à home', (tester) async {
    await tester.pumpWidget(const PranchetaApp());
    await tester.tap(find.text('NOVA SIMULAÇÃO'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PRANCHETA'));
    await tester.pumpAndSettle();

    expect(find.text('VOLTAR À TELA INICIAL?'), findsOneWidget);
    await tester.tap(find.text('PERMANECER'));
    await tester.pumpAndSettle();
    expect(find.text('MONTE SUA PRANCHETA'), findsOneWidget);
  });

  testWidgets('simula uma partida completa e mantém goleiros no território', (
    tester,
  ) async {
    final engine = MatchEngine(
      yellow: defaultTeam(),
      blue: defaultTeam(),
      yellowFormation: tacticalFormations[2],
      blueFormation: tacticalFormations[3],
    );
    expect(engine.players[4].data.role, 'ALA');
    expect(engine.players[18].data.role, 'MEI');
    engine.toggle();
    await tester.pump(const Duration(seconds: 34));

    expect(engine.isFinished, isTrue);
    expect(engine.secondsLeft, 0);
    expect(engine.shots[0] + engine.shots[1], greaterThan(0));
    expect(engine.half, 2);
    expect(engine.players[0].position.dx, inInclusiveRange(.87, .975));
    expect(engine.players[0].position.dy, inInclusiveRange(.34, .66));
    expect(engine.players[11].position.dx, inInclusiveRange(.025, .13));
    expect(engine.players[11].position.dy, inInclusiveRange(.34, .66));
    engine.dispose();
  });

  test('saída de bola mantém cada equipe em sua metade', () {
    final engine = MatchEngine(yellow: defaultTeam(), blue: defaultTeam());
    final starterId = engine.ball.ownerId;

    for (final player in engine.players) {
      if (player.id == starterId) {
        expect(player.position, const Offset(.5, .5));
      } else if (player.side == TeamSide.yellow) {
        expect(player.position.dx, lessThan(.5));
      } else {
        expect(player.position.dx, greaterThan(.5));
      }
    }
    engine.dispose();
  });

  testWidgets('jogador recompõe em direção à posição da formação', (
    tester,
  ) async {
    final customPositions = [...tacticalFormations.first.positions];
    customPositions[2] = const Offset(.24, .18);
    final formation = TacticalFormation(
      name: 'Teste tático',
      style: 'Base personalizada',
      roles: [...tacticalFormations.first.roles],
      positions: customPositions,
    );
    final engine = MatchEngine(
      yellow: defaultTeam(),
      blue: defaultTeam(),
      yellowFormation: formation,
    );
    final player = engine.players[2];
    expect(player.home, const Offset(.24, .18));
    player.position = const Offset(.90, .90);
    final distanceBefore = (player.position - player.home).distance;

    engine.toggle();
    await tester.pump(const Duration(seconds: 2));

    expect((player.position - player.home).distance, lessThan(distanceBefore));
    engine.dispose();
  });

  testWidgets('pula o restante e calcula o resultado final', (tester) async {
    final engine = MatchEngine(yellow: defaultTeam(), blue: defaultTeam());
    engine.skipToEnd();

    expect(engine.isFinished, isTrue);
    expect(engine.half, 2);
    expect(engine.secondsLeft, 0);
    engine.dispose();
  });

  test('configura dois tempos de trinta segundos no modo cadenciado', () {
    final engine = MatchEngine(
      yellow: defaultTeam(),
      blue: defaultTeam(),
      matchLength: MatchLength.cadenced60,
    );

    expect(engine.secondsLeft, 30);
    expect(engine.matchLength.paceMultiplier, .92);
    engine.skipToEnd();
    expect(engine.isFinished, isTrue);
    expect(engine.half, 2);
    engine.dispose();
  });

  test('preserva um histórico completo ao serializar localmente', () {
    final match = SavedMatch(
      id: 'teste-1',
      title: 'Cenário equilibrado',
      notes: 'Teste de formação',
      createdAt: DateTime.utc(2026, 7, 17),
      yellowFormation: '4-3-3',
      blueFormation: '4-4-2',
      scores: const [SimulationScore(2, 1), SimulationScore(1, 1)],
      metrics: const MatchMetrics(
        yellowPossession: 54,
        shots: [8, 6],
        corners: [3, 2],
        fouls: [2, 3],
        throwIns: [4, 5],
        yellowCards: [0, 1],
        redCards: [0, 0],
      ),
      yellowPlayers: const [],
      bluePlayers: const [],
      yellowTeamName: 'Canarinhos',
      blueTeamName: 'Celestes',
      yellowTeamColor: 0xFF16A05D,
      blueTeamColor: 0xFF8D3BFF,
    );

    final restored = SavedMatch.fromJson(match.toJson());
    expect(restored.title, match.title);
    expect(restored.scores.length, 2);
    expect(restored.stats.yellowWins, 1);
    expect(restored.yellowWinRate, 50);
    expect(restored.metrics.shots, [8, 6]);
    expect(restored.yellowTeamName, 'Canarinhos');
    expect(restored.blueTeamColor, 0xFF8D3BFF);
  });
}
