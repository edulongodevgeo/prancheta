import '../game/simulation_stats.dart';
import 'game_models.dart';

class SavedPlayer {
  const SavedPlayer({
    required this.name,
    required this.number,
    required this.role,
    required this.finishing,
    required this.passing,
    required this.defense,
    required this.speed,
    required this.dribbling,
    required this.goalkeeping,
  });

  factory SavedPlayer.fromPlayer(PlayerRating player) => SavedPlayer(
    name: player.nickname,
    number: player.number,
    role: player.role,
    finishing: player.attributes.finishing,
    passing: player.attributes.passing,
    defense: player.attributes.defense,
    speed: player.attributes.speed,
    dribbling: player.attributes.dribbling,
    goalkeeping: player.attributes.goalkeeping,
  );

  factory SavedPlayer.fromJson(Map<String, dynamic> json) => SavedPlayer(
    name: json['name'] as String,
    number: json['number'] as int,
    role: json['role'] as String,
    finishing: json['finishing'] as int,
    passing: json['passing'] as int,
    defense: json['defense'] as int,
    speed: json['speed'] as int,
    dribbling: json['dribbling'] as int? ?? 70,
    goalkeeping: json['goalkeeping'] as int? ?? 0,
  );

  final String name;
  final int number;
  final String role;
  final int finishing;
  final int passing;
  final int defense;
  final int speed;
  final int dribbling;
  final int goalkeeping;

  Map<String, dynamic> toJson() => {
    'name': name,
    'number': number,
    'role': role,
    'finishing': finishing,
    'passing': passing,
    'defense': defense,
    'speed': speed,
    'dribbling': dribbling,
    'goalkeeping': goalkeeping,
  };
}

class MatchMetrics {
  const MatchMetrics({
    required this.yellowPossession,
    required this.shots,
    required this.corners,
    required this.fouls,
    required this.throwIns,
    required this.yellowCards,
    required this.redCards,
  });

  factory MatchMetrics.fromJson(Map<String, dynamic> json) => MatchMetrics(
    yellowPossession: json['yellowPossession'] as int,
    shots: _pair(json['shots']),
    corners: _pair(json['corners']),
    fouls: _pair(json['fouls']),
    throwIns: _pair(json['throwIns']),
    yellowCards: _pair(json['yellowCards']),
    redCards: _pair(json['redCards']),
  );

  final int yellowPossession;
  final List<int> shots;
  final List<int> corners;
  final List<int> fouls;
  final List<int> throwIns;
  final List<int> yellowCards;
  final List<int> redCards;

  Map<String, dynamic> toJson() => {
    'yellowPossession': yellowPossession,
    'shots': shots,
    'corners': corners,
    'fouls': fouls,
    'throwIns': throwIns,
    'yellowCards': yellowCards,
    'redCards': redCards,
  };

  static List<int> _pair(dynamic value) =>
      (value as List<dynamic>).map((item) => item as int).toList();
}

class SavedMatch {
  const SavedMatch({
    required this.id,
    required this.title,
    required this.notes,
    required this.createdAt,
    required this.yellowFormation,
    required this.blueFormation,
    required this.scores,
    required this.metrics,
    required this.yellowPlayers,
    required this.bluePlayers,
    this.yellowTeamName = 'AMARELOS',
    this.blueTeamName = 'AZUIS',
    this.yellowTeamColor = 0xFFFFE600,
    this.blueTeamColor = 0xFF2055FF,
  });

  factory SavedMatch.fromJson(Map<String, dynamic> json) => SavedMatch(
    id: json['id'] as String,
    title: json['title'] as String,
    notes: json['notes'] as String? ?? '',
    createdAt: DateTime.parse(json['createdAt'] as String),
    yellowFormation: json['yellowFormation'] as String,
    blueFormation: json['blueFormation'] as String,
    yellowTeamName: json['yellowTeamName'] as String? ?? 'AMARELOS',
    blueTeamName: json['blueTeamName'] as String? ?? 'AZUIS',
    yellowTeamColor: json['yellowTeamColor'] as int? ?? 0xFFFFE600,
    blueTeamColor: json['blueTeamColor'] as int? ?? 0xFF2055FF,
    scores: (json['scores'] as List<dynamic>)
        .map(
          (score) => SimulationScore(
            (score as List<dynamic>)[0] as int,
            score[1] as int,
          ),
        )
        .toList(),
    metrics: MatchMetrics.fromJson(json['metrics'] as Map<String, dynamic>),
    yellowPlayers: (json['yellowPlayers'] as List<dynamic>)
        .map((item) => SavedPlayer.fromJson(item as Map<String, dynamic>))
        .toList(),
    bluePlayers: (json['bluePlayers'] as List<dynamic>)
        .map((item) => SavedPlayer.fromJson(item as Map<String, dynamic>))
        .toList(),
  );

  final String id;
  final String title;
  final String notes;
  final DateTime createdAt;
  final String yellowFormation;
  final String blueFormation;
  final List<SimulationScore> scores;
  final MatchMetrics metrics;
  final List<SavedPlayer> yellowPlayers;
  final List<SavedPlayer> bluePlayers;
  final String yellowTeamName;
  final String blueTeamName;
  final int yellowTeamColor;
  final int blueTeamColor;

  SimulationStats get stats => SimulationStats(scores);
  double get yellowWinRate => stats.yellowWins * 100 / scores.length;
  double get drawRate => stats.draws * 100 / scores.length;
  double get blueWinRate => stats.blueWins * 100 / scores.length;

  SavedMatch copyWith({String? title, String? notes}) => SavedMatch(
    id: id,
    title: title ?? this.title,
    notes: notes ?? this.notes,
    createdAt: createdAt,
    yellowFormation: yellowFormation,
    blueFormation: blueFormation,
    scores: scores,
    metrics: metrics,
    yellowPlayers: yellowPlayers,
    bluePlayers: bluePlayers,
    yellowTeamName: yellowTeamName,
    blueTeamName: blueTeamName,
    yellowTeamColor: yellowTeamColor,
    blueTeamColor: blueTeamColor,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'notes': notes,
    'createdAt': createdAt.toIso8601String(),
    'yellowFormation': yellowFormation,
    'blueFormation': blueFormation,
    'yellowTeamName': yellowTeamName,
    'blueTeamName': blueTeamName,
    'yellowTeamColor': yellowTeamColor,
    'blueTeamColor': blueTeamColor,
    'scores': scores
        .map((score) => [score.yellowGoals, score.blueGoals])
        .toList(),
    'metrics': metrics.toJson(),
    'yellowPlayers': yellowPlayers.map((player) => player.toJson()).toList(),
    'bluePlayers': bluePlayers.map((player) => player.toJson()).toList(),
  };
}
