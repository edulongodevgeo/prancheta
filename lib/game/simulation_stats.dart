import '../models/game_models.dart';

class SimulationScore {
  const SimulationScore(this.yellowGoals, this.blueGoals);
  final int yellowGoals;
  final int blueGoals;
}

class SimulationStats {
  SimulationStats(this.scores) : assert(scores.isNotEmpty);
  final List<SimulationScore> scores;

  int get yellowWins => scores.where((s) => s.yellowGoals > s.blueGoals).length;
  int get blueWins => scores.where((s) => s.blueGoals > s.yellowGoals).length;
  int get draws => scores.length - yellowWins - blueWins;

  TeamSide? get leader {
    if (yellowWins == blueWins) return null;
    return yellowWins > blueWins ? TeamSide.yellow : TeamSide.blue;
  }

  String get leaderLabel => leader?.name ?? 'SÉRIE EQUILIBRADA';

  List<(int, int)> get _orientedScores => scores.map((score) {
    if (leader == TeamSide.blue) return (score.blueGoals, score.yellowGoals);
    return (score.yellowGoals, score.blueGoals);
  }).toList();

  double get averageFor =>
      _orientedScores.fold<int>(0, (sum, s) => sum + s.$1) / scores.length;
  double get averageAgainst =>
      _orientedScores.fold<int>(0, (sum, s) => sum + s.$2) / scores.length;
  double get medianFor => _median(_orientedScores.map((s) => s.$1).toList());
  double get medianAgainst =>
      _median(_orientedScores.map((s) => s.$2).toList());

  String get modeScore {
    final counts = <String, int>{};
    for (final score in _orientedScores) {
      final key = '${score.$1} × ${score.$2}';
      counts[key] = (counts[key] ?? 0) + 1;
    }
    final highest = counts.values.reduce((a, b) => a > b ? a : b);
    if (highest == 1) return 'SEM MODA';
    final modes =
        counts.entries
            .where((e) => e.value == highest)
            .map((e) => e.key)
            .toList()
          ..sort();
    final label = modes.length <= 2
        ? modes.join(' / ')
        : '${modes.first} +${modes.length - 1}';
    return '$label  ($highest×)';
  }

  double _median(List<int> values) {
    values.sort();
    final middle = values.length ~/ 2;
    if (values.length.isOdd) return values[middle].toDouble();
    return (values[middle - 1] + values[middle]) / 2;
  }
}
