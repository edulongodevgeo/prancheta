import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import '../models/game_models.dart';

enum _RestartKind { none, throwIn, corner, freeKick, penalty, goalKick }

class MatchEngine extends ChangeNotifier {
  MatchEngine({
    required List<PlayerRating> yellow,
    required List<PlayerRating> blue,
    TacticalFormation? yellowFormation,
    TacticalFormation? blueFormation,
    TeamIdentity? yellowIdentity,
    TeamIdentity? blueIdentity,
    this.matchLength = MatchLength.quick30,
  }) : identities = [
         yellowIdentity?.copy() ?? defaultTeamIdentities()[0],
         blueIdentity?.copy() ?? defaultTeamIdentities()[1],
       ] {
    secondsLeft = matchLength.halfSeconds.toDouble();
    final squads = [yellow, blue];
    final formations = [
      yellowFormation ?? tacticalFormations.first,
      blueFormation ?? tacticalFormations.first,
    ];
    for (var team = 0; team < 2; team++) {
      for (var i = 0; i < 11; i++) {
        final raw = formations[team].positions[i];
        final home = Offset(team == 0 ? raw.dx : 1 - raw.dx, raw.dy);
        final playerData = squads[team][i].copy()
          ..role = formations[team].roles[i];
        players.add(
          MatchPlayer(
            id: team * 11 + i,
            side: TeamSide.values[team],
            data: playerData,
            position: home,
            home: home,
          ),
        );
      }
    }
    _kickoff(TeamSide.yellow);
  }

  final List<MatchPlayer> players = [];
  final List<TeamIdentity> identities;
  final MatchLength matchLength;
  final Random _random = Random();
  MatchBall ball = MatchBall();
  Timer? _timer;

  late double secondsLeft;
  int half = 1;
  bool isHalfTime = false;
  final score = [0, 0];
  final possessionSeconds = [0.0, 0.0];
  final shots = [0, 0];
  final corners = [0, 0];
  final fouls = [0, 0];
  final throwIns = [0, 0];
  final yellowCards = [0, 0];
  final redCards = [0, 0];
  String event = 'TOQUE EM JOGAR PARA COMEÇAR';
  int eventSerial = 0;
  Offset eventPosition = const Offset(.5, .5);
  bool isRunning = false;
  bool isFinished = false;

  double _actionCooldown = 0;
  double _restartDelay = 0;
  _RestartKind _restart = _RestartKind.none;
  TeamSide _restartSide = TeamSide.yellow;
  TeamSide _lastTouchSide = TeamSide.yellow;
  int? _lastShooterId;
  bool _isShot = false;
  bool _suppressNotifications = false;
  double _motionTime = 0;

  String teamName(TeamSide side) => identities[side.index].name;
  Color teamColor(TeamSide side) => identities[side.index].color;
  Color teamForeground(TeamSide side) => identities[side.index].foreground;

  int get yellowPossession {
    final total = possessionSeconds[0] + possessionSeconds[1];
    return total == 0 ? 50 : (possessionSeconds[0] / total * 100).round();
  }

  void toggle() {
    if (isFinished) return;
    isRunning = !isRunning;
    _announce(isRunning ? 'BOLA ROLANDO!' : 'PARTIDA PAUSADA');
    _timer?.cancel();
    if (isRunning) {
      _timer = Timer.periodic(
        const Duration(milliseconds: 50),
        (_) => _tick(.05),
      );
    }
    _notify();
  }

  void restart() {
    _timer?.cancel();
    final needsOriginalSides = half == 2;
    secondsLeft = matchLength.halfSeconds.toDouble();
    half = 1;
    isHalfTime = false;
    score[0] = 0;
    score[1] = 0;
    possessionSeconds[0] = 0;
    possessionSeconds[1] = 0;
    shots[0] = 0;
    shots[1] = 0;
    corners[0] = 0;
    corners[1] = 0;
    fouls[0] = 0;
    fouls[1] = 0;
    throwIns[0] = 0;
    throwIns[1] = 0;
    yellowCards[0] = 0;
    yellowCards[1] = 0;
    redCards[0] = 0;
    redCards[1] = 0;
    for (final player in players) {
      player.foulsCommitted = 0;
      player.yellowCards = 0;
      player.sentOff = false;
    }
    isRunning = false;
    isFinished = false;
    _motionTime = 0;
    // Volta aos lados originais caso a revanche comece após o segundo tempo.
    if (needsOriginalSides) _switchEnds();
    _announce('PRONTO PARA OUTRA PARTIDA');
    _kickoff(TeamSide.yellow);
    _notify();
  }

  void _tick(double dt) {
    if (isHalfTime) {
      _restartDelay -= dt;
      if (_restartDelay <= 0) {
        isHalfTime = false;
        half = 2;
        secondsLeft = matchLength.halfSeconds.toDouble();
        _switchEnds();
        _kickoff(TeamSide.blue);
        _announce('COMEÇA O 2º TEMPO — LADOS INVERTIDOS!');
      }
      _notify();
      return;
    }

    secondsLeft = max(0, secondsLeft - dt);
    if (secondsLeft <= 0) {
      if (half == 1) {
        isHalfTime = true;
        _restartDelay = 2.4;
        ball.ownerId = null;
        ball.velocity = Offset.zero;
        _announce('INTERVALO! TROCA DE LADOS EM INSTANTES');
      } else {
        _timer?.cancel();
        isRunning = false;
        isFinished = true;
        _announce(
          score[0] == score[1]
              ? 'FIM DE JOGO — EMPATE!'
              : 'FIM DE JOGO — ${teamName(score[0] > score[1] ? TeamSide.yellow : TeamSide.blue)} VENCE!',
        );
      }
      _notify();
      return;
    }

    // A opção curta é intensa; a de um minuto respira como um jogo cadenciado.
    final playDt = dt * matchLength.paceMultiplier;
    _motionTime += playDt;
    _actionCooldown -= playDt;
    final owner = ball.ownerId == null ? null : players[ball.ownerId!];
    if (owner != null) possessionSeconds[owner.side.index] += dt;
    _movePlayers(owner, playDt);

    if (_restart != _RestartKind.none) {
      _restartDelay -= playDt;
      if (_restartDelay <= 0) _takeRestart();
    } else if (owner == null) {
      _moveLooseBall(playDt);
    } else {
      _playPossession(owner);
    }
    _notify();
  }

  void skipToEnd() {
    if (isFinished) return;
    _timer?.cancel();
    isRunning = true;
    _suppressNotifications = true;
    var guard = 0;
    while (!isFinished && guard < 2000) {
      _tick(.05);
      guard++;
    }
    _suppressNotifications = false;
    isRunning = false;
    _notify();
  }

  // A posição escolhida na formação é a âncora permanente do atleta.
  // O bloco acompanha a bola sem perder o desenho tático; apenas o portador,
  // o receptor e quem pressiona podem se afastar mais antes de recompor.
  void _movePlayers(MatchPlayer? owner, double dt) {
    final goalkeeperHasBall = owner?.data.role == 'GOL';
    for (final p in players) {
      if (p.sentOff) continue;
      final isGoalkeeper = p.data.role == 'GOL';
      Offset target;

      if (!isGoalkeeper && goalkeeperHasBall && p.side != owner!.side) {
        // Zona de respeito: ninguém pressiona o goleiro com a bola nas mãos.
        // O adversário recompõe para fora do terço defensivo e o jogo respira.
        target = Offset(
          _direction(owner.side) > 0
              ? max(p.home.dx, .32)
              : min(p.home.dx, .68),
          p.home.dy,
        );
      } else if (isGoalkeeper) {
        final ownGoalX = _direction(p.side) > 0 ? .055 : .945;
        final tracksBall = .5 + (ball.position.dy - .5) * .32;
        target = Offset(ownGoalX, _clamp(tracksBall, .37, .63));
        if (ball.ownerId == p.id) {
          target = Offset(ownGoalX + _direction(p.side) * .035, target.dy);
        }
      } else {
        final attacking = owner?.side == p.side;
        final defending = owner != null && !attacking;
        final receiving = ball.targetId == p.id;
        final ballFromHome = ball.position - p.home;
        final roleAdvance = switch (p.data.role) {
          'CA' || 'SA' || 'PD' || 'PE' => .085,
          'MEI' || 'MAT' || 'MD' || 'ME' || 'ALA' => .055,
          'MC' || 'VOL' => .032,
          _ => .014,
        };

        // A equipe se move como um bloco ao redor das coordenadas da formação.
        // Laterais e pontas preservam mais sua faixa para manter a amplitude.
        final isWide = const {
          'LD',
          'LE',
          'PD',
          'PE',
          'MD',
          'ME',
          'ALA',
        }.contains(p.data.role);
        final followX = attacking ? .16 : (defending ? .22 : .10);
        final followY = isWide ? .10 : (defending ? .20 : .15);
        target =
            p.home +
            Offset(
              ballFromHome.dx * followX +
                  (attacking ? _direction(p.side) * roleAdvance : 0),
              ballFromHome.dy * followY,
            );

        // Criadores acima da média flutuam entre linhas em trajetórias curvas.
        // A liberdade nasce do drible, com técnica geral e velocidade como apoio.
        final creativeSkill =
            p.data.attributes.dribbling * .68 +
            p.data.attributes.passing * .17 +
            p.data.attributes.speed * .15;
        final creativeFreedom = _clamp((creativeSkill - 64) / 36, 0, 1);
        final attackingRoleFactor =
            const {'ZAG', 'LD', 'LE', 'VOL'}.contains(p.data.role) ? .38 : 1.0;
        if (attacking && creativeFreedom > 0) {
          final phase =
              _motionTime * (1.05 + p.data.attributes.speed * .006) +
              p.id * 1.73;
          final forwardFloat =
              (sin(phase * .72) + sin(phase * .31 + 1.4) * .45) *
              .036 *
              creativeFreedom *
              attackingRoleFactor;
          final lateralFloat =
              (cos(phase) + sin(phase * .43) * .55) *
              .072 *
              creativeFreedom *
              attackingRoleFactor;
          target += Offset(_direction(p.side) * forwardFloat, lateralFloat);
        }

        if (receiving) target = ball.position;

        if (ball.ownerId == p.id) {
          final dribbleFreedom = _clamp(
            (p.data.attributes.dribbling - 55) / 45,
            0,
            1,
          );
          final carryPhase = _motionTime * (2.1 + dribbleFreedom) + p.id;
          target = Offset(
            _clamp(
              p.position.dx +
                  _direction(p.side) * (.035 + dribbleFreedom * .025),
              .035,
              .965,
            ),
            _clamp(
              p.position.dy + sin(carryPhase) * .045 * dribbleFreedom,
              .055,
              .945,
            ),
          );
        }

        // Jogadores bem avaliados pressionam fora da âncora com mais frequência.
        final pressureSkill =
            p.data.attributes.defense * .72 + p.data.attributes.speed * .28;
        final pressureChance = .08 + pressureSkill * .006;
        var pressing = false;
        if (defending &&
            _random.nextDouble() < pressureChance &&
            (p.position - ball.position).distance < .30) {
          target = ball.position;
          pressing = true;
        }

        // Limite territorial: qualidade e velocidade permitem cobrir o grid
        // vizinho, mas fora do lance o jogador volta ao ponto estratégico.
        final mobility =
            (p.data.attributes.speed * .65 + p.data.rating * .35) / 100;
        final directlyInPlay = ball.ownerId == p.id || receiving || pressing;
        final maxX = directlyInPlay
            ? .28 + mobility * .08
            : .13 + mobility * .06;
        final maxY = directlyInPlay
            ? .32 + mobility * .08
            : .16 + mobility * .07;
        target = Offset(
          _clamp(
            _clamp(target.dx, p.home.dx - maxX, p.home.dx + maxX),
            .035,
            .965,
          ),
          _clamp(
            _clamp(target.dy, p.home.dy - maxY, p.home.dy + maxY),
            .055,
            .945,
          ),
        );

        final distanceFromHome = (p.position - p.home).distance;
        if (!directlyInPlay && distanceFromHome > .24 + mobility * .05) {
          // Recomposição forte depois de uma pressão, corrida ou disputa.
          target = Offset.lerp(target, p.home, .72)!;
        }
      }

      final delta = target - p.position;
      final maxSpeed = .08 + p.data.attributes.speed * .00135;
      if (delta.distance > .001) {
        final desiredVelocity = delta / delta.distance * maxSpeed;
        final responsiveness = 4.0 + p.data.attributes.speed * .018;
        final blend = 1 - exp(-responsiveness * dt);
        p.movementVelocity = Offset.lerp(
          p.movementVelocity,
          desiredVelocity,
          blend,
        )!;
        final step = p.movementVelocity * dt;
        p.position += step.distance > delta.distance ? delta : step;
      } else {
        p.movementVelocity = Offset.lerp(
          p.movementVelocity,
          Offset.zero,
          1 - exp(-6 * dt),
        )!;
      }

      // Regra absoluta: o goleiro nunca sai de seu território.
      if (isGoalkeeper) {
        p.position = Offset(
          _direction(p.side) > 0
              ? _clamp(p.position.dx, .025, .13)
              : _clamp(p.position.dx, .87, .975),
          _clamp(p.position.dy, .34, .66),
        );
        p.movementVelocity = Offset(
          p.movementVelocity.dx,
          p.movementVelocity.dy * .75,
        );
      }
    }
  }

  void _playPossession(MatchPlayer owner) {
    ball.position = owner.position;
    _lastTouchSide = owner.side;
    _isShot = false;

    if (_actionCooldown > 0) return;

    // O goleiro tem posse protegida e procura uma distribuição rápida.
    if (owner.data.role == 'GOL') {
      _pass(owner, long: true);
      return;
    }

    final challengers =
        players
            .where(
              (p) =>
                  !p.sentOff &&
                  p.side != owner.side &&
                  (p.position - owner.position).distance < .043,
            )
            .toList()
          ..sort(
            (a, b) => (a.position - owner.position).distance.compareTo(
              (b.position - owner.position).distance,
            ),
          );

    if (challengers.isNotEmpty) {
      final tackler = challengers.first;
      final tacklerSkill = tackler.data.attributes.defense;
      final ownerSkill = _ballSkill(owner);

      // O drible confronta controle e velocidade com defesa e velocidade.
      // Ao vencer, o portador rompe a marcação e ganha espaço antes da próxima ação.
      final dribblePower =
          owner.data.attributes.dribbling * .76 +
          owner.data.attributes.speed * .24 +
          _random.nextDouble() * 24;
      final challengePower =
          tackler.data.attributes.defense * .82 +
          tackler.data.attributes.speed * .18 +
          _random.nextDouble() * 24;
      if (dribblePower > challengePower + 3) {
        owner.position = Offset(
          _clamp(owner.position.dx + _direction(owner.side) * .035, .04, .96),
          _clamp(
            owner.position.dy + (_random.nextDouble() - .5) * .035,
            .05,
            .95,
          ),
        );
        ball.position = owner.position;
        _announce('#${owner.data.number} PASSOU PELO MARCADOR NO DRIBLE!');
        _actionCooldown = .12 + _random.nextDouble() * .10;
        return;
      }

      final ratingEdge = tacklerSkill - ownerSkill;
      final foulChance = _clamp(.045 + ratingEdge.abs() * .0012, .04, .13);
      if (_random.nextDouble() < foulChance) {
        fouls[tackler.side.index]++;
        tackler.foulsCommitted++;
        var cardText = '';
        final ratingGap = (tacklerSkill - ownerSkill).abs();
        final eligibleForCard =
            ratingGap > 10 &&
            tackler.foulsCommitted > 2 &&
            tackler.data.role != 'GOL';
        final cardChance = _clamp(.18 + (ratingGap - 10) * .009, .18, .48);
        if (eligibleForCard && _random.nextDouble() < cardChance) {
          tackler.yellowCards++;
          yellowCards[tackler.side.index]++;
          if (tackler.yellowCards >= 2) {
            tackler.sentOff = true;
            redCards[tackler.side.index]++;
            cardText = ' VERMELHO! #${tackler.data.number} EXPULSO!';
          } else {
            cardText = ' AMARELO PARA #${tackler.data.number}.';
          }
        }
        final progress = _direction(owner.side) > 0
            ? owner.position.dx
            : 1 - owner.position.dx;
        final insideBox =
            progress > .84 && (owner.position.dy - .5).abs() < .20;
        _startRestart(
          insideBox ? _RestartKind.penalty : _RestartKind.freeKick,
          owner.side,
          insideBox
              ? Offset(_direction(owner.side) > 0 ? .86 : .14, .5)
              : owner.position,
          (insideBox
                  ? 'PÊNALTI PARA ${teamName(owner.side)}!'
                  : 'FALTA! TIRO LIVRE PARA ${teamName(owner.side)}') +
              cardText,
        );
        return;
      }

      // A nota é o principal fator da dividida, com pequena incerteza esportiva.
      final ownerPower = ownerSkill + 12 + _random.nextDouble() * 28;
      final tacklerPower = tacklerSkill + _random.nextDouble() * 28;
      if (tacklerPower > ownerPower) {
        ball.ownerId = tackler.id;
        _lastTouchSide = tackler.side;
        _announce(
          '#${tackler.data.number} ${teamName(tackler.side)} VENCEU A DIVIDIDA',
        );
      } else {
        _announce('#${owner.data.number} PROTEGEU A BOLA');
      }
      _actionCooldown = .22 + _random.nextDouble() * .18;
      return;
    }

    final progress = _direction(owner.side) > 0
        ? owner.position.dx
        : 1 - owner.position.dx;
    final central = (owner.position.dy - .5).abs() < .24;
    final finishing = owner.data.attributes.finishing;
    final insideBox = progress > .82 && central;
    final nearBox = progress > .72 && central;
    final longShotSkill =
        finishing * .80 +
        owner.data.attributes.dribbling * .12 +
        owner.data.attributes.passing * .08;
    final eliteLongShot =
        progress > .52 && central && !nearBox && longShotSkill >= 84;

    // O time trabalha a bola até perto da área. De longe, apenas atletas
    // realmente especiais recebem uma probabilidade relevante de arriscar.
    final shotChance = insideBox
        ? .46 + finishing * .0038
        : nearBox
        ? .14 + finishing * .0030
        : eliteLongShot
        ? .04 + (longShotSkill - 84) * .013
        : 0.0;
    if (_random.nextDouble() < shotChance) {
      _shoot(owner, longRange: progress < .72);
      return;
    }

    final isWide = owner.position.dy < .27 || owner.position.dy > .73;
    if (progress > .60 && isWide && _random.nextDouble() < .78) {
      _cross(owner);
      return;
    }

    final isDefender = const {
      'GOL',
      'ZAG',
      'LD',
      'LE',
      'VOL',
    }.contains(owner.data.role);
    // A construção curta é o comportamento normal; lançamentos continuam
    // mais comuns entre defensores e bons passadores procurando a inversão.
    final passing = owner.data.attributes.passing;
    final longPassChance = isDefender
        ? .30 + passing * .0012
        : .08 + passing * .0008;
    if (_random.nextDouble() < longPassChance) {
      _pass(owner, long: true);
    } else {
      _pass(owner, long: false);
    }
  }

  void _shoot(MatchPlayer shooter, {bool longRange = false}) {
    shots[shooter.side.index]++;
    _lastShooterId = shooter.id;
    _lastTouchSide = shooter.side;
    _isShot = true;
    ball.ownerId = null;
    ball.targetId = null;

    final finishing = shooter.data.attributes.finishing;
    final accuracy = .42 + finishing * .0052 - (longRange ? .10 : 0);
    final onTarget = _random.nextDouble() < accuracy;
    final targetY = onTarget
        ? .40 + _random.nextDouble() * .20
        : (_random.nextBool()
              ? .27 + _random.nextDouble() * .11
              : .62 + _random.nextDouble() * .11);
    final target = Offset(_direction(shooter.side) > 0 ? 1.03 : -.03, targetY);
    final delta = target - shooter.position;
    ball.velocity =
        delta / max(delta.distance, .001) * (1.05 + finishing * .004);
    _announce(
      longRange
          ? 'BOMBA DE LONGE DO #${shooter.data.number}!'
          : 'CHUTE A GOL DO #${shooter.data.number}!',
    );
    _actionCooldown = .45;
  }

  void _cross(MatchPlayer owner) {
    final targets =
        players
            .where(
              (p) =>
                  !p.sentOff &&
                  p.side == owner.side &&
                  p.id != owner.id &&
                  const {
                    'CA',
                    'SA',
                    'PD',
                    'PE',
                    'MC',
                    'MEI',
                  }.contains(p.data.role),
            )
            .toList()
          ..sort(
            (a, b) => b.data.attributes.finishing.compareTo(
              a.data.attributes.finishing,
            ),
          );
    final receiver = targets[_random.nextInt(min(3, targets.length))];
    final boxX = _direction(owner.side) > 0 ? .86 : .14;
    final aim = Offset(boxX, .40 + _random.nextDouble() * .20);
    _releasePass(
      owner,
      receiver,
      aim,
      .72,
      .52 + owner.data.attributes.passing * .004,
      'CRUZAMENTO DO #${owner.data.number}!',
    );
  }

  void _pass(MatchPlayer owner, {required bool long}) {
    var mates = players
        .where(
          (p) =>
              !p.sentOff &&
              p.side == owner.side &&
              p.id != owner.id &&
              p.data.role != 'GOL',
        )
        .toList();
    mates.sort((a, b) {
      final advanceA =
          _direction(owner.side) * (a.position.dx - owner.position.dx);
      final advanceB =
          _direction(owner.side) * (b.position.dx - owner.position.dx);
      final scoreA = long
          ? advanceA * 2 + _receivingSkill(a) * .004
          : -(a.position - owner.position).distance + advanceA * .4;
      final scoreB = long
          ? advanceB * 2 + _receivingSkill(b) * .004
          : -(b.position - owner.position).distance + advanceB * .4;
      return scoreB.compareTo(scoreA);
    });
    final receiver = mates[_random.nextInt(min(long ? 4 : 3, mates.length))];
    final distance = (receiver.position - owner.position).distance;
    final accuracy = _clamp(
      .48 +
          owner.data.attributes.passing * .0048 -
          distance * (long ? .20 : .09),
      .42,
      .94,
    );
    final error = (1 - accuracy) * (long ? .32 : .18);
    final lead =
        _direction(owner.side) *
        (long ? .035 + owner.data.attributes.passing * .00035 : .012);
    final aim =
        receiver.position +
        Offset(
          lead + (_random.nextDouble() - .5) * error,
          (_random.nextDouble() - .5) * error,
        );
    _releasePass(
      owner,
      receiver,
      aim,
      long ? .76 : .58,
      accuracy,
      long
          ? 'LANÇAMENTO DO #${owner.data.number}'
          : 'PASSE: #${owner.data.number} → #${receiver.data.number}',
    );
  }

  void _releasePass(
    MatchPlayer owner,
    MatchPlayer receiver,
    Offset aim,
    double speed,
    double accuracy,
    String label,
  ) {
    final success = _random.nextDouble() < accuracy;
    final delta = aim - owner.position;
    ball.ownerId = null;
    ball.targetId = success ? receiver.id : null;
    ball.velocity = delta / max(delta.distance, .001) * speed;
    _lastTouchSide = owner.side;
    _isShot = false;
    _announce(success ? label : 'PASSE DIFÍCIL DO #${owner.data.number}');
    _actionCooldown = .18 + _random.nextDouble() * .18;
  }

  void _moveLooseBall(double dt) {
    ball.position += ball.velocity * dt;
    ball.velocity *= pow(.945, dt * 10).toDouble();

    if (ball.position.dx < 0 || ball.position.dx > 1) {
      final attackingSide = _sideAttackingGoal(ball.position.dx > 1);
      if (ball.position.dy > .38 && ball.position.dy < .62 && _isShot) {
        _resolveShot(attackingSide);
        return;
      }
      final defendingSide = attackingSide == TeamSide.yellow
          ? TeamSide.blue
          : TeamSide.yellow;
      if (_lastTouchSide == defendingSide) {
        corners[attackingSide.index]++;
        final spot = Offset(
          ball.position.dx > 1 ? .985 : .015,
          ball.position.dy < .5 ? .02 : .98,
        );
        _startRestart(
          _RestartKind.corner,
          attackingSide,
          spot,
          'ESCANTEIO PARA ${teamName(attackingSide)}!',
        );
      } else {
        final spot = Offset(ball.position.dx > 1 ? .92 : .08, .5);
        _startRestart(
          _RestartKind.goalKick,
          defendingSide,
          spot,
          'TIRO DE META PARA ${teamName(defendingSide)}',
        );
      }
      return;
    }

    if (ball.position.dy < 0 || ball.position.dy > 1) {
      final side = _lastTouchSide == TeamSide.yellow
          ? TeamSide.blue
          : TeamSide.yellow;
      throwIns[side.index]++;
      final spot = Offset(
        _clamp(ball.position.dx, .06, .94),
        ball.position.dy < 0 ? .02 : .98,
      );
      _startRestart(
        _RestartKind.throwIn,
        side,
        spot,
        'LATERAL PARA ${teamName(side)}',
      );
      return;
    }

    final nearby = players
        .where(
          (p) => !p.sentOff && (p.position - ball.position).distance < .030,
        )
        .toList();
    if (nearby.isNotEmpty) {
      final candidates =
          nearby
              .map(
                (player) => MapEntry(
                  player,
                  _looseBallSkill(player) + _random.nextDouble() * 22,
                ),
              )
              .toList()
            ..sort((a, b) => b.value.compareTo(a.value));
      ball.ownerId = candidates.first.key.id;
      ball.targetId = null;
      _lastTouchSide = candidates.first.key.side;
      _actionCooldown = .14 + _random.nextDouble() * .16;
    }
  }

  void _resolveShot(TeamSide attackingSide) {
    final shooter = _lastShooterId == null ? null : players[_lastShooterId!];
    final keeper = players[attackingSide == TeamSide.yellow ? 11 : 0];
    final shooterRating = shooter?.data.attributes.finishing ?? 60;
    final saveChance = _clamp(
      .28 + (keeper.data.attributes.goalkeeping - shooterRating) * .006,
      .10,
      .67,
    );

    if (_random.nextDouble() < saveChance) {
      if (_random.nextDouble() < .72) {
        ball.ownerId = keeper.id;
        ball.position = keeper.position;
        ball.velocity = Offset.zero;
        ball.targetId = null;
        _isShot = false;
        _actionCooldown = .35;
        _announce('DEFESAÇA DO GOLEIRO #1!');
      } else {
        corners[attackingSide.index]++;
        final spot = Offset(
          _direction(attackingSide) > 0 ? .985 : .015,
          ball.position.dy < .5 ? .02 : .98,
        );
        _startRestart(
          _RestartKind.corner,
          attackingSide,
          spot,
          'GOLEIRO ESPALMA! ESCANTEIO!',
        );
      }
      return;
    }

    score[attackingSide.index]++;
    _announce('GOOOOOOL — ${teamName(attackingSide)}!');
    _kickoff(
      attackingSide == TeamSide.yellow ? TeamSide.blue : TeamSide.yellow,
      preserveEvent: true,
    );
  }

  void _startRestart(
    _RestartKind kind,
    TeamSide side,
    Offset spot,
    String label,
  ) {
    if (kind == _RestartKind.goalKick) {
      // No tiro de meta o desenho escolhido volta a ficar evidente.
      for (final player in players) {
        if (player.sentOff) continue;
        player.position = player.home;
        player.movementVelocity = Offset.zero;
      }
    }
    _restart = kind;
    _restartSide = side;
    _restartDelay = .65;
    ball = MatchBall(position: spot);
    _announce(label);
  }

  void _takeRestart() {
    final kind = _restart;
    _restart = _RestartKind.none;
    final candidates =
        players
            .where(
              (p) =>
                  !p.sentOff &&
                  p.side == _restartSide &&
                  (kind == _RestartKind.goalKick || p.data.role != 'GOL'),
            )
            .toList()
          ..sort(
            (a, b) => (a.position - ball.position).distance.compareTo(
              (b.position - ball.position).distance,
            ),
          );
    final taker = kind == _RestartKind.goalKick
        ? players[_restartSide.index * 11]
        : candidates.first;
    taker.position = ball.position;
    ball.ownerId = taker.id;
    _lastTouchSide = _restartSide;
    _actionCooldown = .05;

    if (kind == _RestartKind.corner) {
      _cross(taker);
      _announce('COBRANÇA DE ESCANTEIO!');
    } else if (kind == _RestartKind.penalty) {
      _shoot(taker);
      _announce('COBRANÇA DE PÊNALTI!');
    } else if (kind == _RestartKind.freeKick) {
      final progress = _direction(_restartSide) > 0
          ? ball.position.dx
          : 1 - ball.position.dx;
      if (progress > .60 && _random.nextDouble() < .62) {
        _shoot(taker, longRange: progress < .72);
        _announce('FALTA COBRADA DIRETO PARA O GOL!');
      } else {
        _pass(taker, long: true);
        _announce('FALTA COBRADA NA ÁREA!');
      }
    } else {
      _pass(taker, long: kind == _RestartKind.goalKick || _random.nextBool());
    }
  }

  void _kickoff(TeamSide side, {bool preserveEvent = false}) {
    for (final p in players) {
      p.position = _kickoffPosition(p);
      p.movementVelocity = Offset.zero;
    }
    final kickoffOptions =
        players
            .where((p) => p.side == side && !p.sentOff && p.data.role != 'GOL')
            .toList()
          ..sort(
            (a, b) => (a.home - const Offset(.5, .5)).distance.compareTo(
              (b.home - const Offset(.5, .5)).distance,
            ),
          );
    final starter = kickoffOptions.first.id;
    players[starter].position = const Offset(.5, .5);
    ball = MatchBall(position: const Offset(.5, .5), ownerId: starter);
    _lastTouchSide = side;
    _lastShooterId = null;
    _isShot = false;
    _restart = _RestartKind.none;
    _actionCooldown = .28;
    if (!preserveEvent) _announce('SAÍDA DE BOLA — ${teamName(side)}');
  }

  Offset _kickoffPosition(MatchPlayer player) {
    // Comprime temporariamente a formação dentro do campo defensivo. Assim,
    // todos respeitam a linha central e se expandem para suas âncoras após o apito.
    final attacksRight = _direction(player.side) > 0;
    final distanceFromOwnGoal = attacksRight
        ? player.home.dx
        : 1 - player.home.dx;
    final compressedDistance = .035 + distanceFromOwnGoal * .63;
    final x = attacksRight
        ? min(.48, compressedDistance)
        : max(.52, 1 - compressedDistance);
    return Offset(x, player.home.dy);
  }

  double _clamp(double value, double low, double high) =>
      max(low, min(high, value));

  double _ballSkill(MatchPlayer player) =>
      player.data.attributes.dribbling * .55 +
      player.data.attributes.speed * .20 +
      player.data.attributes.passing * .15 +
      player.data.attributes.finishing * .10;

  double _receivingSkill(MatchPlayer player) =>
      player.data.attributes.speed * .55 +
      player.data.attributes.finishing * .45;

  double _looseBallSkill(MatchPlayer player) =>
      player.data.attributes.defense * .65 + player.data.attributes.speed * .35;

  int _direction(TeamSide side) {
    final firstHalfDirection = side == TeamSide.yellow ? 1 : -1;
    return half == 1 ? firstHalfDirection : -firstHalfDirection;
  }

  TeamSide _sideAttackingGoal(bool rightGoal) {
    return TeamSide.values.firstWhere(
      (side) => rightGoal ? _direction(side) > 0 : _direction(side) < 0,
    );
  }

  void _switchEnds() {
    for (final player in players) {
      player.home = Offset(1 - player.home.dx, player.home.dy);
      player.position = player.home;
      player.movementVelocity = Offset.zero;
    }
  }

  void _announce(String message) {
    event = message;
    eventPosition = Offset(
      _clamp(ball.position.dx, 0, 1),
      _clamp(ball.position.dy, 0, 1),
    );
    eventSerial++;
  }

  void _notify() {
    if (!_suppressNotifications) notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
