import 'dart:ui';

enum TeamSide { yellow, blue }

enum MatchLength {
  quick30(
    label: '30 SEG',
    description: 'Rápida e intensa',
    halfSeconds: 15,
    paceMultiplier: 1.30,
  ),
  cadenced60(
    label: '1 MIN',
    description: 'Mais lenta e cadenciada',
    halfSeconds: 30,
    paceMultiplier: .92,
  );

  const MatchLength({
    required this.label,
    required this.description,
    required this.halfSeconds,
    required this.paceMultiplier,
  });

  final String label;
  final String description;
  final int halfSeconds;
  final double paceMultiplier;
}

class TeamIdentity {
  TeamIdentity({required this.name, required this.color});

  String name;
  Color color;

  Color get foreground => color.computeLuminance() > .48
      ? const Color(0xFF111111)
      : const Color(0xFFFFFFFF);

  TeamIdentity copy() => TeamIdentity(name: name, color: color);
}

List<TeamIdentity> defaultTeamIdentities() => [
  TeamIdentity(name: 'AMARELOS', color: const Color(0xFFFFE600)),
  TeamIdentity(name: 'AZUIS', color: const Color(0xFF2055FF)),
];

extension TeamSideX on TeamSide {
  String get name => this == TeamSide.yellow ? 'AMARELOS' : 'AZUIS';
  Color get color => this == TeamSide.yellow
      ? const Color(0xFFFFE600)
      : const Color(0xFF2055FF);
  Color get foreground => this == TeamSide.yellow
      ? const Color(0xFF111111)
      : const Color(0xFFFFFFFF);
  int get direction => this == TeamSide.yellow ? 1 : -1;
}

class PlayerAttributes {
  PlayerAttributes({
    this.finishing = 70,
    this.passing = 70,
    this.defense = 70,
    this.speed = 70,
    this.dribbling = 70,
    this.goalkeeping = 0,
  });

  int finishing;
  int passing;
  int defense;
  int speed;
  int dribbling;
  int goalkeeping;

  PlayerAttributes copy() => PlayerAttributes(
    finishing: finishing,
    passing: passing,
    defense: defense,
    speed: speed,
    dribbling: dribbling,
    goalkeeping: goalkeeping,
  );

  void setAll(int value, {required bool isGoalkeeper}) {
    finishing = value;
    passing = value;
    defense = value;
    speed = value;
    dribbling = isGoalkeeper ? 0 : value;
    goalkeeping = isGoalkeeper ? value : 0;
  }

  int overall({required bool isGoalkeeper}) {
    final values = [finishing, passing, defense, speed];
    if (!isGoalkeeper) values.add(dribbling);
    if (isGoalkeeper) values.add(goalkeeping);
    return (values.reduce((a, b) => a + b) / values.length).round();
  }
}

class PlayerRating {
  PlayerRating({
    required this.number,
    required this.role,
    String? nickname,
    PlayerAttributes? attributes,
    int rating = 70,
  }) : nickname = nickname ?? 'Jogador $number',
       attributes =
           attributes ??
           PlayerAttributes(
             dribbling: role == 'GOL' ? 0 : rating,
             goalkeeping: role == 'GOL' ? rating : 0,
           ) {
    if (attributes == null && rating != 70) {
      this.attributes.setAll(rating, isGoalkeeper: role == 'GOL');
    }
  }

  int number;
  String nickname;
  String role;
  final PlayerAttributes attributes;

  bool get isGoalkeeper => role == 'GOL';
  int get rating => attributes.overall(isGoalkeeper: isGoalkeeper);
  set rating(int value) => attributes.setAll(value, isGoalkeeper: isGoalkeeper);

  PlayerRating copy() => PlayerRating(
    number: number,
    nickname: nickname,
    role: role,
    attributes: attributes.copy(),
  );
}

class MatchPlayer {
  MatchPlayer({
    required this.id,
    required this.side,
    required this.data,
    required this.position,
    required this.home,
  });
  final int id;
  final TeamSide side;
  final PlayerRating data;
  Offset position;
  Offset home;
  Offset movementVelocity = Offset.zero;
  int foulsCommitted = 0;
  int yellowCards = 0;
  bool sentOff = false;
}

class MatchBall {
  MatchBall({
    this.position = const Offset(.5, .5),
    this.ownerId,
    this.velocity = Offset.zero,
    this.targetId,
  });
  Offset position;
  int? ownerId;
  Offset velocity;
  int? targetId;
}

class TacticalFormation {
  const TacticalFormation({
    required this.name,
    required this.style,
    required this.roles,
    required this.positions,
  });
  final String name;
  final String style;
  final List<String> roles;
  final List<Offset> positions;
}

const tacticalFormations = [
  TacticalFormation(
    name: '4-3-3',
    style: 'Amplitude e pressão pelos lados',
    roles: [
      'GOL',
      'LD',
      'ZAG',
      'ZAG',
      'LE',
      'VOL',
      'MC',
      'MC',
      'PD',
      'CA',
      'PE',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.21, .16),
      Offset(.18, .39),
      Offset(.18, .61),
      Offset(.21, .84),
      Offset(.35, .50),
      Offset(.47, .31),
      Offset(.47, .69),
      Offset(.65, .17),
      Offset(.70, .50),
      Offset(.65, .83),
    ],
  ),
  TacticalFormation(
    name: '4-4-2',
    style: 'Duas linhas compactas e dupla de ataque',
    roles: [
      'GOL',
      'LD',
      'ZAG',
      'ZAG',
      'LE',
      'MD',
      'MC',
      'MC',
      'ME',
      'SA',
      'CA',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.21, .15),
      Offset(.18, .39),
      Offset(.18, .61),
      Offset(.21, .85),
      Offset(.43, .16),
      Offset(.40, .40),
      Offset(.40, .60),
      Offset(.43, .84),
      Offset(.67, .39),
      Offset(.69, .61),
    ],
  ),
  TacticalFormation(
    name: '3-5-2',
    style: 'Superioridade no meio e alas agressivos',
    roles: [
      'GOL',
      'ZAG',
      'ZAG',
      'ZAG',
      'ALA',
      'VOL',
      'MC',
      'MC',
      'ALA',
      'SA',
      'CA',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.19, .27),
      Offset(.17, .50),
      Offset(.19, .73),
      Offset(.40, .12),
      Offset(.34, .50),
      Offset(.46, .33),
      Offset(.46, .67),
      Offset(.40, .88),
      Offset(.67, .40),
      Offset(.69, .60),
    ],
  ),
  TacticalFormation(
    name: '4-2-3-1',
    style: 'Equilíbrio, proteção e meia central criativo',
    roles: [
      'GOL',
      'LD',
      'ZAG',
      'ZAG',
      'LE',
      'VOL',
      'VOL',
      'MEI',
      'PD',
      'PE',
      'CA',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.21, .16),
      Offset(.18, .39),
      Offset(.18, .61),
      Offset(.21, .84),
      Offset(.35, .39),
      Offset(.35, .61),
      Offset(.53, .50),
      Offset(.56, .20),
      Offset(.56, .80),
      Offset(.70, .50),
    ],
  ),
  TacticalFormation(
    name: '4-4-2 Diamante',
    style: 'Losango central e laterais dando amplitude',
    roles: [
      'GOL',
      'LD',
      'ZAG',
      'ZAG',
      'LE',
      'VOL',
      'MC',
      'MC',
      'MEI',
      'SA',
      'CA',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.21, .16),
      Offset(.18, .39),
      Offset(.18, .61),
      Offset(.21, .84),
      Offset(.34, .50),
      Offset(.45, .31),
      Offset(.45, .69),
      Offset(.56, .50),
      Offset(.68, .38),
      Offset(.69, .62),
    ],
  ),
  TacticalFormation(
    name: '4-5-1',
    style: 'Bloco conservador e transição com atacante único',
    roles: [
      'GOL',
      'LD',
      'ZAG',
      'ZAG',
      'LE',
      'MD',
      'VOL',
      'MC',
      'MC',
      'ME',
      'CA',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.21, .16),
      Offset(.18, .39),
      Offset(.18, .61),
      Offset(.21, .84),
      Offset(.43, .13),
      Offset(.36, .37),
      Offset(.40, .50),
      Offset(.36, .63),
      Offset(.43, .87),
      Offset(.69, .50),
    ],
  ),
  TacticalFormation(
    name: '4-3-2-1',
    style: 'Árvore de Natal, estreita e criativa por dentro',
    roles: [
      'GOL',
      'LD',
      'ZAG',
      'ZAG',
      'LE',
      'VOL',
      'MC',
      'MC',
      'MEI',
      'MEI',
      'CA',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.21, .16),
      Offset(.18, .39),
      Offset(.18, .61),
      Offset(.21, .84),
      Offset(.36, .50),
      Offset(.43, .31),
      Offset(.43, .69),
      Offset(.57, .38),
      Offset(.57, .62),
      Offset(.71, .50),
    ],
  ),
  TacticalFormation(
    name: '4-6-0',
    style: 'Sem centroavante fixo e grande mobilidade no meio',
    roles: [
      'GOL',
      'LD',
      'ZAG',
      'ZAG',
      'LE',
      'VOL',
      'VOL',
      'MC',
      'MEI',
      'PD',
      'PE',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.21, .16),
      Offset(.18, .39),
      Offset(.18, .61),
      Offset(.21, .84),
      Offset(.35, .37),
      Offset(.35, .63),
      Offset(.47, .50),
      Offset(.57, .50),
      Offset(.56, .20),
      Offset(.56, .80),
    ],
  ),
  TacticalFormation(
    name: '3-4-3',
    style: 'Três atacantes e alas ocupando toda a largura',
    roles: [
      'GOL',
      'ZAG',
      'ZAG',
      'ZAG',
      'ALA',
      'MC',
      'MC',
      'ALA',
      'PD',
      'CA',
      'PE',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.19, .27),
      Offset(.17, .50),
      Offset(.19, .73),
      Offset(.42, .14),
      Offset(.39, .39),
      Offset(.39, .61),
      Offset(.42, .86),
      Offset(.66, .18),
      Offset(.70, .50),
      Offset(.66, .82),
    ],
  ),
  TacticalFormation(
    name: '5-3-2',
    style: 'Linha de cinco, proteção central e contra-ataque',
    roles: [
      'GOL',
      'ALA',
      'ZAG',
      'ZAG',
      'ZAG',
      'ALA',
      'VOL',
      'MC',
      'MC',
      'SA',
      'CA',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.23, .10),
      Offset(.17, .29),
      Offset(.16, .50),
      Offset(.17, .71),
      Offset(.23, .90),
      Offset(.37, .50),
      Offset(.44, .31),
      Offset(.44, .69),
      Offset(.68, .40),
      Offset(.69, .60),
    ],
  ),
  TacticalFormation(
    name: '5-4-1',
    style: 'Máxima proteção defensiva e saída direta',
    roles: [
      'GOL',
      'ALA',
      'ZAG',
      'ZAG',
      'ZAG',
      'ALA',
      'MD',
      'MC',
      'MC',
      'ME',
      'CA',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.23, .10),
      Offset(.17, .29),
      Offset(.16, .50),
      Offset(.17, .71),
      Offset(.23, .90),
      Offset(.43, .16),
      Offset(.39, .40),
      Offset(.39, .60),
      Offset(.43, .84),
      Offset(.70, .50),
    ],
  ),
  TacticalFormation(
    name: '4-2-1-3',
    style: 'Pivô duplo, armador central e trio ofensivo',
    roles: [
      'GOL',
      'LD',
      'ZAG',
      'ZAG',
      'LE',
      'VOL',
      'VOL',
      'MEI',
      'PD',
      'CA',
      'PE',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.21, .16),
      Offset(.18, .39),
      Offset(.18, .61),
      Offset(.21, .84),
      Offset(.36, .38),
      Offset(.36, .62),
      Offset(.51, .50),
      Offset(.67, .18),
      Offset(.71, .50),
      Offset(.67, .82),
    ],
  ),
  TacticalFormation(
    name: '2-3-5 Pirâmide',
    style: 'Histórica: equilíbrio pioneiro e cinco atacantes',
    roles: [
      'GOL',
      'ZAG',
      'ZAG',
      'MD',
      'MC',
      'ME',
      'PD',
      'ATA',
      'CA',
      'ATA',
      'PE',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.18, .36),
      Offset(.18, .64),
      Offset(.39, .24),
      Offset(.36, .50),
      Offset(.39, .76),
      Offset(.66, .10),
      Offset(.68, .30),
      Offset(.70, .50),
      Offset(.68, .70),
      Offset(.66, .90),
    ],
  ),
  TacticalFormation(
    name: '2-3-2-3 Metodo/WW',
    style: 'Histórica: bloco forte e contra-ataque em W',
    roles: [
      'GOL',
      'ZAG',
      'ZAG',
      'MD',
      'MC',
      'ME',
      'MEI',
      'MEI',
      'PD',
      'CA',
      'PE',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.18, .36),
      Offset(.18, .64),
      Offset(.35, .24),
      Offset(.34, .50),
      Offset(.35, .76),
      Offset(.51, .38),
      Offset(.51, .62),
      Offset(.69, .18),
      Offset(.71, .50),
      Offset(.69, .82),
    ],
  ),
  TacticalFormation(
    name: '3-2-2-3 WM',
    style: 'Histórica: desenho WM e contra-ataque equilibrado',
    roles: [
      'GOL',
      'ZAG',
      'ZAG',
      'ZAG',
      'VOL',
      'VOL',
      'MEI',
      'MEI',
      'PD',
      'CA',
      'PE',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.19, .26),
      Offset(.17, .50),
      Offset(.19, .74),
      Offset(.35, .38),
      Offset(.35, .62),
      Offset(.52, .36),
      Offset(.52, .64),
      Offset(.69, .18),
      Offset(.71, .50),
      Offset(.69, .82),
    ],
  ),
  TacticalFormation(
    name: '3-2-3-2 MM',
    style: 'Histórica: falso nove recuado e dupla avançada',
    roles: [
      'GOL',
      'ZAG',
      'ZAG',
      'ZAG',
      'VOL',
      'VOL',
      'MEI',
      'MEI',
      'MEI',
      'SA',
      'CA',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.19, .26),
      Offset(.17, .50),
      Offset(.19, .74),
      Offset(.34, .39),
      Offset(.34, .61),
      Offset(.51, .23),
      Offset(.49, .50),
      Offset(.51, .77),
      Offset(.69, .39),
      Offset(.69, .61),
    ],
  ),
  TacticalFormation(
    name: '3-3-4',
    style: 'Histórica: quatro atacantes e criação agressiva',
    roles: [
      'GOL',
      'ZAG',
      'ZAG',
      'ZAG',
      'MD',
      'MC',
      'ME',
      'PD',
      'ATA',
      'CA',
      'PE',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.19, .27),
      Offset(.17, .50),
      Offset(.19, .73),
      Offset(.42, .25),
      Offset(.39, .50),
      Offset(.42, .75),
      Offset(.68, .12),
      Offset(.69, .37),
      Offset(.69, .63),
      Offset(.68, .88),
    ],
  ),
  TacticalFormation(
    name: '4-2-4',
    style: 'Histórica brasileira: ataque forte e meio versátil',
    roles: [
      'GOL',
      'LD',
      'ZAG',
      'ZAG',
      'LE',
      'MC',
      'MC',
      'PD',
      'ATA',
      'CA',
      'PE',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.21, .16),
      Offset(.18, .39),
      Offset(.18, .61),
      Offset(.21, .84),
      Offset(.42, .39),
      Offset(.42, .61),
      Offset(.68, .12),
      Offset(.69, .37),
      Offset(.69, .63),
      Offset(.68, .88),
    ],
  ),
  TacticalFormation(
    name: '1-1-8',
    style: 'Ultrahistórica: drible e oito jogadores no ataque',
    roles: [
      'GOL',
      'ZAG',
      'MC',
      'PD',
      'ATA',
      'ATA',
      'ATA',
      'CA',
      'ATA',
      'ATA',
      'PE',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.18, .50),
      Offset(.38, .50),
      Offset(.64, .06),
      Offset(.67, .19),
      Offset(.69, .32),
      Offset(.70, .44),
      Offset(.70, .56),
      Offset(.69, .68),
      Offset(.67, .81),
      Offset(.64, .94),
    ],
  ),
  TacticalFormation(
    name: '1-2-7',
    style: 'Ultrahistórica: um defensor e sete atacantes',
    roles: [
      'GOL',
      'ZAG',
      'MC',
      'MC',
      'PD',
      'ATA',
      'ATA',
      'CA',
      'ATA',
      'ATA',
      'PE',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.18, .50),
      Offset(.37, .38),
      Offset(.37, .62),
      Offset(.65, .07),
      Offset(.68, .22),
      Offset(.69, .36),
      Offset(.70, .50),
      Offset(.69, .64),
      Offset(.68, .78),
      Offset(.65, .93),
    ],
  ),
  TacticalFormation(
    name: '2-2-6',
    style: 'Ultrahistórica: pares de apoio e seis atacantes',
    roles: [
      'GOL',
      'ZAG',
      'ZAG',
      'MC',
      'MC',
      'PD',
      'ATA',
      'ATA',
      'CA',
      'ATA',
      'PE',
    ],
    positions: [
      Offset(.055, .50),
      Offset(.18, .37),
      Offset(.18, .63),
      Offset(.39, .38),
      Offset(.39, .62),
      Offset(.66, .08),
      Offset(.68, .25),
      Offset(.69, .42),
      Offset(.69, .58),
      Offset(.68, .75),
      Offset(.66, .92),
    ],
  ),
];

List<PlayerRating> defaultTeam() => List.generate(
  11,
  (i) => PlayerRating(number: i + 1, role: tacticalFormations.first.roles[i]),
);
