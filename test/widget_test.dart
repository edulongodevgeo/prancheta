import 'package:flutter_test/flutter_test.dart';
import 'package:prancheta_futebol/game/match_engine.dart';
import 'package:prancheta_futebol/game/simulation_stats.dart';
import 'package:prancheta_futebol/main.dart';
import 'package:prancheta_futebol/models/game_models.dart';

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

  testWidgets('abre a configuração dos dois times', (tester) async {
    await tester.pumpWidget(const PranchetaApp());
    expect(find.text('QUEM É MELHOR?'), findsOneWidget);
    expect(find.text('AMARELOS'), findsOneWidget);
    expect(find.text('AZUIS'), findsOneWidget);
    expect(find.text('IR PARA O JOGO'), findsOneWidget);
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

  testWidgets('pula o restante e calcula o resultado final', (tester) async {
    final engine = MatchEngine(yellow: defaultTeam(), blue: defaultTeam());
    engine.skipToEnd();

    expect(engine.isFinished, isTrue);
    expect(engine.half, 2);
    expect(engine.secondsLeft, 0);
    engine.dispose();
  });
}
