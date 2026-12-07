import 'dart:math' as math;

import 'arena_catalog.dart';

class BattleOutcome {
  const BattleOutcome({required this.winner, required this.draw});

  final int? winner;
  final bool draw;
}

class BattleUnit {
  BattleUnit({
    required this.id,
    required this.sprite,
    required this.team,
    required this.x,
    required this.y,
    required this.hp,
    required this.maxHp,
    required this.damage,
    required this.speed,
    required this.range,
    required this.hit,
    required this.ability,
    this.building = false,
    this.king = false,
    this.turret = false,
    this.spawner = false,
    this.parentId = 0,
  });

  final int id;
  final String sprite;
  final int team;
  double x;
  double y;
  double hp;
  final double maxHp;
  final double damage;
  final double speed;
  final double range;
  final double hit;
  final CardAbility ability;
  final bool building;
  final bool king;
  final bool turret;
  final bool spawner;
  final int parentId;
  double attackCd = 0;
  double face = 0;
  double attackT = 0;
  double born = 0;
  bool moving = false;
  double slowT = 0;
  double rootT = 0;
  double burnT = 0;
  int attacks = 0;
  bool opened = false;
  bool alive = true;
}

class BattleShot {
  BattleShot({
    required this.x,
    required this.y,
    required this.attackerId,
    required this.targetId,
    required this.damage,
    required this.team,
    required this.ability,
  });

  double x;
  double y;
  final int attackerId;
  final int targetId;
  final double damage;
  final int team;
  final CardAbility ability;
  bool done = false;
}

class BattlePing {
  BattlePing(this.x, this.y, this.radius, this.life);

  final double x;
  final double y;
  final double radius;
  double life;
}

class _Delayed {
  _Delayed(this.targetId, this.damage, this.team, this.ability, this.t);

  final int targetId;
  final double damage;
  final int team;
  final CardAbility ability;
  double t;
}

class BattleSim {
  BattleSim({
    required List<String> playerDeck,
    required List<String> enemyDeck,
    required this.seed,
    this.bot = false,
    this.kiGrace = 0,
  }) {
    _rng = math.Random(seed);
    _brain = PlazaBot(_rng);
    hand = [
      playerDeck.sublist(0, 4),
      enemyDeck.sublist(0, 4),
    ];
    queue = [
      playerDeck.sublist(4),
      enemyDeck.sublist(4),
    ];
    ki = [arenaStartKi, arenaStartKi];
    ring = [arenaRingHp, arenaRingHp];
    _addKing(0, 90);
    _addKing(1, 10);
  }

  final int seed;
  final bool bot;
  final double kiGrace;
  late final math.Random _rng;
  late final PlazaBot _brain;
  late final List<List<String>> hand;
  late final List<List<String>> queue;
  late final List<double> ki;
  late final List<double> ring;
  final List<BattleUnit> units = [];
  final List<BattleShot> shots = [];
  final List<BattlePing> pings = [];
  final List<String> soundCues = [];
  final List<String> netSounds = [];
  final List<_Delayed> _delayed = [];
  double time = 0;
  BattleOutcome? outcome;
  int _seq = 1;
  double _botWait = 0.35;

  BattleUnit kingOf(int team) => units.firstWhere((unit) => unit.king && unit.team == team);

  BattleUnit? unitById(int id) {
    for (final unit in units) {
      if (unit.id == id) return unit;
    }
    return null;
  }

  void step(double dt) {
    if (outcome != null) return;
    time += dt;
    for (var team = 0; team < 2; team++) {
      ki[team] = math.min(arenaKiMax, ki[team] + arenaKiPerSec * dt);
    }
    if (bot) {
      _botWait -= dt;
      if (_botWait <= 0) {
        _botWait = ki[1] > 9 ? 0.2 : 0.45 + _rng.nextDouble() * 0.35;
        _brain.act(this);
      }
    }
    for (final unit in units) {
      if (!unit.alive) continue;
      if (unit.slowT > 0) unit.slowT -= dt;
      if (unit.rootT > 0) unit.rootT -= dt;
      if (unit.attackCd > 0) unit.attackCd -= dt;
      if (unit.attackT > 0) unit.attackT = math.max(0, unit.attackT - dt);
      unit.moving = false;
      if (unit.burnT > 0) {
        unit.burnT -= dt;
        _hurt(unit, 18 * dt);
      }
    }
    for (final unit in List<BattleUnit>.from(units)) {
      if (unit.alive && unit.spawner && unit.attackCd <= 0) _spawnChild(unit);
    }
    final actors = units.where((unit) => unit.alive && !unit.spawner).toList()..sort((a, b) => a.id.compareTo(b.id));
    for (final unit in actors) {
      if (!unit.alive) continue;
      if (unit.speed <= 0) {
        _tryAttack(unit, dt);
        continue;
      }
      final target = _acquire(unit);
      if (target == null) {
        _advance(unit, dt);
        continue;
      }
      final reach = unit.range + (target.king ? 2.2 : 1.6);
      if (_dist(unit, target) > reach) {
        _moveToward(unit, target.x, target.y, dt);
      } else {
        _tryAttack(unit, dt, target);
      }
    }
    _separate();
    _tickShots(dt);
    _tickDelayed(dt);
    _reap();
    for (final ping in pings) {
      ping.life -= dt;
    }
    pings.removeWhere((ping) => ping.life <= 0);
    if (outcome == null && time >= arenaMatchSeconds) _resolveTime();
  }

  String? deploy(int team, int handIndex, double x, double y) {
    if (outcome != null) return 'انتهت المعركة';
    if (handIndex < 0 || handIndex > 3) return 'بطاقة غير موجودة';
    final id = hand[team][handIndex];
    final card = arenaById[id];
    if (card == null) return 'بطاقة غير موجودة';
    if (ki[team] + kiGrace < card.ki) return 'لا يكفي الكي';
    if (x < 8 || x > 92 || y < 6 || y > 94) return 'خارج الساحة';
    final ownHalf = team == 0 ? y >= 50 : y <= 50;
    if (!ownHalf) return 'نصفك فقط';
    if (card.kind == CardKind.spell) {
      final fits = team == 0 ? y - card.radius >= 50 : y + card.radius <= 50;
      if (!fits) return 'التعويذة تبقى كلها في نصفك';
    }
    ki[team] = math.max(0, ki[team] - card.ki);
    final played = hand[team][handIndex];
    hand[team][handIndex] = queue[team].removeAt(0);
    queue[team].add(played);
    if (card.kind == CardKind.spell) {
      _heal(team, x, y, card.heal.toDouble(), card.radius);
      _cue('dew');
    } else {
      _spawnCard(card, team, x, y);
    }
    pings.add(BattlePing(x, y, card.kind == CardKind.spell ? card.radius : 2.2, 0.35));
    return null;
  }

  String? deployCard(int team, String cardId, double x, double y) {
    final index = hand[team].indexOf(cardId);
    if (index < 0) return 'ليست في يدك';
    return deploy(team, index, x, y);
  }

  void debugDamageKing(int team, double amount) => _hurt(kingOf(team), amount);

  void forceOutcome(int? winner) {
    outcome = BattleOutcome(winner: winner, draw: winner == null);
  }

  Map<String, Object?> snapshot() {
    String over = '';
    final end = outcome;
    if (end != null) over = end.draw ? 'draw' : (end.winner == 0 ? 'a' : 'b');
    final snap = {
      't': time,
      'over': over,
      'pKing': kingOf(0).hp,
      'pRing': ring[0],
      'eKing': kingOf(1).hp,
      'eRing': ring[1],
      'units': [
        for (final unit in units)
          if (unit.alive && !unit.king)
            {
              'card': unit.sprite,
              'team': unit.team,
              'x': unit.x,
              'y': unit.y,
              'hp': unit.hp,
              'max': unit.maxHp,
              'b': unit.building,
              'id': unit.id,
              'face': unit.face,
              'atk': unit.attackT,
              'mv': unit.moving,
              'ab': unit.ability.index,
              'born': unit.born,
            },
      ],
      'pFace': kingOf(0).face,
      'pAtk': kingOf(0).attackT,
      'eFace': kingOf(1).face,
      'eAtk': kingOf(1).attackT,
      'snd': List<String>.from(netSounds),
    };
    netSounds.clear();
    return snap;
  }

  void _addKing(int team, double y) {
    units.add(
      BattleUnit(
        id: _seq++,
        sprite: 'king',
        team: team,
        x: 50,
        y: y,
        hp: arenaKingHp,
        maxHp: arenaKingHp,
        damage: 90,
        speed: 0,
        range: 7.2,
        hit: 1.25,
        ability: CardAbility.longRange,
        building: true,
        king: true,
      ),
    );
    units.last.face = team == 0 ? -math.pi / 2 : math.pi / 2;
    units.last.born = time;
  }

  void _spawnCard(ArenaCard card, int team, double x, double y) {
    units.add(
      BattleUnit(
        id: _seq++,
        sprite: card.id,
        team: team,
        x: x,
        y: y,
        hp: card.hp.toDouble(),
        maxHp: card.hp.toDouble(),
        damage: card.damage.toDouble(),
        speed: card.speed,
        range: card.range,
        hit: card.hit,
        ability: card.ability,
        building: card.kind != CardKind.fighter,
        turret: card.kind == CardKind.turret,
        spawner: card.kind == CardKind.spawner,
      ),
    );
    units.last.face = team == 0 ? -math.pi / 2 : math.pi / 2;
    units.last.born = time;
    _cue('deploy');
  }

  void _spawnChild(BattleUnit spawner) {
    final kids = units.where((unit) => unit.alive && unit.parentId == spawner.id).length;
    if (kids >= 4 || units.where((unit) => unit.alive).length >= 36) {
      spawner.attackCd = 0.4;
      return;
    }
    final swallow = spawner.ability == CardAbility.spawnSwallow;
    final dir = spawner.team == 0 ? -1.0 : 1.0;
    units.add(
      BattleUnit(
        id: _seq++,
        sprite: swallow ? 'swallow' : 'paper',
        team: spawner.team,
        x: (spawner.x + (kids.isEven ? -2.4 : 2.4)).clamp(10, 90),
        y: (spawner.y + dir * 4).clamp(8, 92),
        hp: swallow ? 95 : 170,
        maxHp: swallow ? 95 : 170,
        damage: swallow ? 28 : 36,
        speed: swallow ? 11 : 6.5,
        range: 2.2,
        hit: swallow ? 0.7 : 0.95,
        ability: CardAbility.lunge,
        parentId: spawner.id,
      ),
    );
    units.last.face = spawner.face;
    units.last.born = time;
    spawner.attackCd = spawner.hit;
    _cue(spawner.sprite);
  }

  void _heal(int team, double x, double y, double amount, double radius) {
    pings.add(BattlePing(x, y, radius, 0.7));
    for (final unit in units) {
      if (!unit.alive || unit.team != team) continue;
      if (unit.turret || unit.spawner) continue;
      if (_distXY(unit.x, unit.y, x, y) <= radius) {
        unit.hp = math.min(unit.maxHp, unit.hp + amount);
      }
    }
  }

  BattleUnit? _acquire(BattleUnit unit) {
    BattleUnit? best;
    var bestScore = 99;
    var bestDist = 1e9;
    for (final other in units) {
      if (!other.alive || other.team == unit.team) continue;
      final dist = _dist(unit, other);
      int score;
      if (unit.turret) {
        if (other.building || other.king || dist > unit.range + 1.8) continue;
        score = 1;
      } else if (unit.king) {
        if (dist > unit.range + 2.4) continue;
        score = other.king ? 3 : 1;
      } else if (other.ability == CardAbility.taunt && !other.building && dist <= _sight + 2.5) {
        score = 0;
      } else if (!other.king && dist <= _sight) {
        score = 1;
      } else if (other.king && dist <= _kingRadius) {
        score = 3;
      } else {
        continue;
      }
      if (score < bestScore || (score == bestScore && (dist < bestDist || (dist == bestDist && other.id < (best?.id ?? 1 << 30))))) {
        best = other;
        bestScore = score;
        bestDist = dist;
      }
    }
    return best;
  }

  static const _sight = 16.0;
  static const _kingRadius = 20.0;

  /// March up the lane. The king is not a destination until [_acquire] says so.
  void _advance(BattleUnit unit, double dt) {
    final goalY = unit.team == 0 ? 8.0 : 92.0;
    _moveToward(unit, unit.x, goalY, dt);
  }

  void _moveToward(BattleUnit unit, double tx, double ty, double dt) {
    final speed = _speedOf(unit);
    if (speed <= 0) return;
    final dx = tx - unit.x;
    final dy = ty - unit.y;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist < 0.05) return;
    final step = math.min(dist, speed * dt);
    unit.x = (unit.x + dx / dist * step).clamp(6, 94);
    unit.y = (unit.y + dy / dist * step).clamp(6, 94);
    unit.moving = true;
    _aim(unit, tx, ty, dt);
  }

  void _aim(BattleUnit unit, double tx, double ty, double dt) {
    final want = math.atan2(ty - unit.y, tx - unit.x);
    var delta = want - unit.face;
    while (delta > math.pi) {
      delta -= math.pi * 2;
    }
    while (delta < -math.pi) {
      delta += math.pi * 2;
    }
    final step = math.min(delta.abs(), 9 * dt);
    unit.face += delta.sign * step;
  }

  void _cue(String id) {
    if (soundCues.length < 16) soundCues.add(id);
    if (netSounds.length < 16) netSounds.add(id);
  }

  double _speedOf(BattleUnit unit) {
    if (unit.rootT > 0 || unit.speed <= 0) return 0;
    var speed = unit.speed;
    if (unit.slowT > 0) speed *= 0.55;
    if (_aura(unit, CardAbility.warDrum, 5.5)) speed *= 1.28;
    return speed;
  }

  void _tryAttack(BattleUnit unit, double dt, [BattleUnit? locked]) {
    if (!unit.alive || unit.damage <= 0) return;
    final target = locked ?? _acquire(unit);
    if (target == null || !target.alive) return;
    final reach = unit.range + (target.king ? 2.2 : 1.6);
    if (_dist(unit, target) > reach) return;
    _aim(unit, target.x, target.y, dt);
    if (unit.attackCd > 0) return;
    var interval = unit.hit;
    if (_aura(unit, CardAbility.auraHaste, 5)) interval /= 1.22;
    if (_enemyAura(unit, CardAbility.dissonance, 4.8)) interval *= 1.28;
    unit.attackCd = interval;
    unit.attacks += 1;
    unit.attackT = 0.34;
    _cue(unit.sprite);
    var damage = unit.damage;
    if (!unit.opened && unit.ability == CardAbility.lunge) {
      damage *= 1.75;
      unit.opened = true;
    } else if (!unit.opened && unit.ability == CardAbility.firstStrike) {
      damage *= 2.1;
      unit.opened = true;
    }
    if (unit.range >= 5) {
      shots.add(BattleShot(x: unit.x, y: unit.y, attackerId: unit.id, targetId: target.id, damage: damage, team: unit.team, ability: unit.ability));
    } else {
      _impact(unit, target, damage, unit.ability);
    }
    if (unit.ability == CardAbility.doubleHit) {
      _delayed.add(_Delayed(target.id, damage * 0.55, unit.team, CardAbility.lunge, 0.12));
    }
  }

  void _impact(BattleUnit? attacker, BattleUnit target, double damage, CardAbility ability) {
    _hurt(target, damage, kingBonus: ability == CardAbility.moon);
    if (!target.alive && ability != CardAbility.knockback) {
      // Still apply splash around the spot if the target died.
    }
    if (ability == CardAbility.slow || ability == CardAbility.bowSlow) target.slowT = math.max(target.slowT, 2);
    if (ability == CardAbility.root) target.rootT = math.max(target.rootT, 0.85);
    if (ability == CardAbility.burn) target.burnT = math.max(target.burnT, 3);
    if (ability == CardAbility.knockback && attacker != null) _knock(attacker, target);
    if (ability == CardAbility.pierce) _pierce(attacker, target, damage * 0.6);
    if (ability == CardAbility.splash) _splash(target, damage * 0.7, 2.6, attacker?.team ?? -1);
    if (ability == CardAbility.cannonSplash) _splash(target, damage * 0.75, 2.8, attacker?.team ?? -1);
    if (ability == CardAbility.star) _splash(target, damage * 0.4, 2.3, attacker?.team ?? -1);
    if (ability == CardAbility.slam && attacker != null && attacker.attacks % 3 == 0) {
      _splash(target, damage, 3.4, attacker.team);
    }
  }

  void _hurt(BattleUnit unit, double amount, {bool kingBonus = false}) {
    if (!unit.alive || amount <= 0) return;
    var damage = amount;
    if (unit.ability == CardAbility.guard) damage *= 0.72;
    if (unit.king && ring[unit.team] > 0) {
      ring[unit.team] = math.max(0, ring[unit.team] - damage);
      return;
    }
    if (unit.king && kingBonus) damage *= 1.5;
    unit.hp -= damage;
    if (unit.hp <= 0) {
      unit.hp = 0;
      unit.alive = false;
      if (unit.king) outcome = BattleOutcome(winner: 1 - unit.team, draw: false);
    }
  }

  void _knock(BattleUnit attacker, BattleUnit target) {
    if (target.king || target.building) return;
    final dx = target.x - attacker.x;
    final dy = target.y - attacker.y;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist < 0.01) return;
    target.x = (target.x + dx / dist * 3.2).clamp(8, 92);
    target.y = (target.y + dy / dist * 3.2).clamp(8, 92);
  }

  void _pierce(BattleUnit? attacker, BattleUnit target, double damage) {
    if (attacker == null) return;
    BattleUnit? extra;
    var best = 1e9;
    for (final other in units) {
      if (!other.alive || other.team == attacker.team || other.id == target.id) continue;
      final away = _dist(attacker, other) > _dist(attacker, target) - 0.2;
      final near = _dist(target, other);
      if (away && near < 4.6 && near < best) {
        extra = other;
        best = near;
      }
    }
    if (extra != null) _hurt(extra, damage);
  }

  void _splash(BattleUnit origin, double damage, double radius, int team) {
    if (team < 0) return;
    for (final other in units) {
      if (!other.alive || other.team == team || other.id == origin.id) continue;
      if (_dist(origin, other) <= radius) _hurt(other, damage);
    }
  }

  void _tickShots(double dt) {
    for (final shot in shots) {
      final target = unitById(shot.targetId);
      if (target == null || !target.alive) {
        shot.done = true;
        continue;
      }
      final dx = target.x - shot.x;
      final dy = target.y - shot.y;
      final dist = math.sqrt(dx * dx + dy * dy);
      final step = 32 * dt;
      if (dist <= step + 0.7) {
        _impact(unitById(shot.attackerId), target, shot.damage, shot.ability);
        shot.done = true;
      } else {
        shot.x += dx / dist * step;
        shot.y += dy / dist * step;
      }
    }
    shots.removeWhere((shot) => shot.done);
  }

  void _tickDelayed(double dt) {
    for (final hit in _delayed) {
      hit.t -= dt;
      if (hit.t > 0) continue;
      final target = unitById(hit.targetId);
      if (target != null && target.alive) _hurt(target, hit.damage);
    }
    _delayed.removeWhere((hit) => hit.t <= 0);
  }

  void _separate() {
    final bodies = units.where((unit) => unit.alive && !unit.building).toList()..sort((a, b) => a.id.compareTo(b.id));
    for (var i = 0; i < bodies.length; i++) {
      for (var j = i + 1; j < bodies.length; j++) {
        final a = bodies[i];
        final b = bodies[j];
        if (a.team != b.team) continue;
        final dx = b.x - a.x;
        final dy = b.y - a.y;
        final dist = math.sqrt(dx * dx + dy * dy);
        if (dist >= 3 || dist < 0.001) continue;
        final push = (3 - dist) / 2;
        final nx = dx / dist;
        final ny = dy / dist;
        a.x = (a.x - nx * push).clamp(6, 94);
        a.y = (a.y - ny * push).clamp(6, 94);
        b.x = (b.x + nx * push).clamp(6, 94);
        b.y = (b.y + ny * push).clamp(6, 94);
      }
    }
  }

  void _reap() {
    if (outcome != null) return;
    for (final unit in units) {
      if (unit.king && !unit.alive) {
        outcome = BattleOutcome(winner: 1 - unit.team, draw: false);
        return;
      }
    }
  }

  void _resolveTime() {
    final score = List<double>.generate(2, (team) => kingOf(team).hp + ring[team]);
    if ((score[0] - score[1]).abs() < 1) {
      outcome = const BattleOutcome(winner: null, draw: true);
    } else {
      outcome = BattleOutcome(winner: score[0] > score[1] ? 0 : 1, draw: false);
    }
  }

  bool _aura(BattleUnit unit, CardAbility ability, double radius) {
    for (final other in units) {
      if (!other.alive || other.team != unit.team || other.ability != ability) continue;
      if (_dist(unit, other) <= radius) return true;
    }
    return false;
  }

  bool _enemyAura(BattleUnit unit, CardAbility ability, double radius) {
    for (final other in units) {
      if (!other.alive || other.team == unit.team || other.ability != ability) continue;
      if (_dist(unit, other) <= radius) return true;
    }
    return false;
  }

  double _dist(BattleUnit a, BattleUnit b) => _distXY(a.x, a.y, b.x, b.y);

  double _distXY(double ax, double ay, double bx, double by) {
    final dx = ax - bx;
    final dy = ay - by;
    return math.sqrt(dx * dx + dy * dy);
  }
}

class PlazaBot {
  PlazaBot(this.rng);

  final math.Random rng;

  void act(BattleSim sim) {
    const team = 1;
    if (sim.ki[team] < 3) return;
    if (_heal(sim, team)) return;
    final threats = sim.units.where((unit) {
      if (!unit.alive || unit.team == team || unit.king) return false;
      return unit.y < 48;
    }).toList()..sort((a, b) => a.y.compareTo(b.y));
    if (threats.isNotEmpty && sim.ki[team] >= 3) {
      final cardIndex = _best(sim, team, defending: true, crowds: threats.length);
      if (cardIndex != null) {
        final x = threats.first.x.clamp(16, 84).toDouble();
        sim.deploy(team, cardIndex, x, 30);
        return;
      }
    }
    if (sim.ki[team] < 5) return;
    final cardIndex = _best(sim, team, defending: false, crowds: 0);
    if (cardIndex == null) return;
    final left = sim.units.where((unit) => unit.alive && unit.team == 0 && unit.x < 50).length;
    final right = sim.units.where((unit) => unit.alive && unit.team == 0 && unit.x >= 50).length;
    final x = (left <= right ? 32.0 : 68.0) + rng.nextDouble() * 6 - 3;
    sim.deploy(team, cardIndex, x.clamp(16, 84), 36);
  }

  bool _heal(BattleSim sim, int team) {
    final index = _index(sim, team, (card) => card.kind == CardKind.spell);
    if (index == null) return false;
    final friends = sim.units.where((unit) => unit.alive && unit.team == team && !unit.turret && !unit.spawner);
    final hurt = friends.where((unit) => unit.hp < unit.maxHp * 0.72).length;
    final king = sim.kingOf(team);
    if (king.hp > king.maxHp * 0.72 && hurt < 3) return false;
    return sim.deploy(team, index, 50, 16) == null;
  }

  int? _best(BattleSim sim, int team, {required bool defending, required int crowds}) {
    int? choice;
    var score = -1e9;
    for (var i = 0; i < 4; i++) {
      final card = arenaById[sim.hand[team][i]];
      if (card == null || card.kind == CardKind.spell || sim.ki[team] + sim.kiGrace < card.ki) continue;
      var value = card.hp / 18 + card.damage * 1.4 - card.ki * 4;
      if (defending && card.ability == CardAbility.taunt) value += 90;
      if (defending && card.kind == CardKind.turret) value += 46;
      if (defending && crowds >= 3 && (card.ability == CardAbility.splash || card.ability == CardAbility.cannonSplash)) value += 70;
      if (!defending && card.speed >= 8) value += 18;
      if (!defending && card.kind == CardKind.spawner) value += 24;
      if (value > score) {
        score = value;
        choice = i;
      }
    }
    return choice;
  }

  int? _index(BattleSim sim, int team, bool Function(ArenaCard card) test) {
    for (var i = 0; i < 4; i++) {
      final card = arenaById[sim.hand[team][i]];
      if (card != null && test(card) && sim.ki[team] + sim.kiGrace >= card.ki) return i;
    }
    return null;
  }
}
