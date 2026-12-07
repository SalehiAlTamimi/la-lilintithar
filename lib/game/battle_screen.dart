import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'arena_audio.dart';
import 'arena_catalog.dart';
import 'arena_net.dart';
import 'arena_store.dart';
import 'arena_widgets.dart';
import 'battle_sim.dart';

class BattleScreen extends StatefulWidget {
  const BattleScreen({
    required this.profile,
    required this.seat,
    super.key,
  });

  final ArenaProfile profile;
  final PlazaSeat? seat;

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _Actor {
  const _Actor({
    required this.sprite,
    required this.id,
    required this.x,
    required this.y,
    required this.hp,
    required this.maxHp,
    required this.mine,
    required this.building,
    required this.face,
    required this.attack,
    required this.moving,
    required this.ability,
    required this.born,
  });

  final String sprite;
  final int id;
  final double x;
  final double y;
  final double hp;
  final double maxHp;
  final bool mine;
  final bool building;
  final double face;
  final double attack;
  final bool moving;
  final CardAbility ability;
  final double born;
}

class _ClientHand {
  _ClientHand(List<String> deck)
      : hand = deck.sublist(0, 4),
        queue = deck.sublist(4);

  final List<String> hand;
  final List<String> queue;
  double ki = arenaStartKi;
  int seq = 0;

  void regen(double dt) => ki = math.min(arenaKiMax, ki + arenaKiPerSec * dt);

  String play(int index) {
    final id = hand[index];
    ki -= arenaCard(id).ki;
    hand[index] = queue.removeAt(0);
    queue.add(id);
    seq += 1;
    return id;
  }
}

class _BattleScreenState extends State<BattleScreen> with SingleTickerProviderStateMixin {
  final _repo = ArenaRepository.shared;
  BattleSim? _sim;
  _ClientHand? _hand;
  Ticker? _ticker;
  Duration _last = Duration.zero;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _playsSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _matchSub;
  final Map<int, Map<String, dynamic>> _inbox = {};
  int _nextSeq = 1;
  double _publishIn = 0;
  Map<String, dynamic>? _remote;
  double _clock = 0;
  double? _heardAt;
  final _boardKey = GlobalKey();
  double _shake = 0;
  int? _hover;
  final Map<int, double> _seenHp = {};
  final Map<int, double> _seenRing = {};
  final Map<int, double> _flashUntil = {};
  final List<_Pop> _pops = [];
  int? _selected;
  String? _note;
  bool _saved = false;
  bool? _won;
  bool _draw = false;
  String _chestCard = '';
  String? _saveError;

  bool get _flip => widget.seat != null && !widget.seat!.host;
  bool get _ended => _won != null || _draw;

  @override
  void initState() {
    super.initState();
    final seat = widget.seat;
    if (seat == null || seat.host) {
      _sim = BattleSim(
        playerDeck: widget.profile.deck,
        enemyDeck: seat?.opponentDeck ?? arenaBotDeck,
        seed: seat?.seed ?? DateTime.now().millisecondsSinceEpoch,
        bot: seat == null,
        kiGrace: seat?.host == true ? 1.5 : 0,
      );
      if (seat != null && seat.host) _listenPlays(seat.matchId);
    } else {
      _hand = _ClientHand(widget.profile.deck);
      _listenMatch(seat.matchId);
    }
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _playsSub?.cancel();
    _matchSub?.cancel();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final dt = (_last == Duration.zero ? 0.016 : (elapsed - _last).inMicroseconds / 1000000).clamp(0.0, 0.05);
    _last = elapsed;
    _clock += dt;
    if (_shake > 0) _shake = math.max(0, _shake - dt * 3);
    for (final pop in _pops) {
      pop.life -= dt;
    }
    _pops.removeWhere((pop) => pop.life <= 0);
    final sim = _sim;
    if (sim != null && sim.outcome == null) {
      sim.step(dt);
      _noteHits(sim);
      for (final id in sim.soundCues) {
        ArenaAudio.instance.play(id);
      }
      sim.soundCues.clear();
      if (widget.seat?.host == true) {
        _publishIn += dt;
        if (_publishIn >= 0.4) {
          _publishIn = 0;
          _publish(sim);
        }
      }
      if (sim.outcome != null) {
        _publish(sim);
        _finishLocal(sim.outcome!);
      }
    } else {
      _hand?.regen(dt);
    }
    if (mounted) setState(() {});
  }

  void _noteHits(BattleSim sim) {
    for (final unit in sim.units) {
      final prev = _seenHp[unit.id];
      if (prev != null && unit.hp < prev - 1) {
        _pops.add(_Pop(unit.x, unit.y, 0.55, '${(prev - unit.hp).round()}', 1));
        _flashUntil[unit.id] = sim.time + 0.14;
        if (unit.king || prev - unit.hp > 160) _shake = math.max(_shake, unit.king ? 0.55 : 0.28);
      }
      if (prev != null && prev > 0 && !unit.alive) {
        _pops.add(_Pop(unit.x, unit.y, 0.5, '', 2));
      }
      _seenHp[unit.id] = unit.alive ? unit.hp : 0;
      if (unit.king) {
        final ringPrev = _seenRing[unit.team];
        if (ringPrev != null && ringPrev > 0 && sim.ring[unit.team] <= 0) {
          _pops.add(_Pop(unit.x, unit.y, 0.85, '', 3));
          _shake = 0.8;
        }
        _seenRing[unit.team] = sim.ring[unit.team];
      }
    }
  }

  void _noteRemoteHits(Map<dynamic, dynamic> raw) {
    final units = raw['units'];
    if (units is! List) return;
    for (final item in units) {
      if (item is! Map) continue;
      final id = (item['id'] as num?)?.toInt();
      final hp = (item['hp'] as num?)?.toDouble();
      if (id == null || hp == null) continue;
      final prev = _seenHp[id];
      if (prev != null && hp < prev - 1) _flashUntil[id] = _clock + 0.14;
      _seenHp[id] = hp;
    }
  }

  void _dropCard(Offset global, int handIndex) {
    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final local = box.globalToLocal(global);
    final px = local.dx / box.size.width * 100;
    final py = local.dy / box.size.height * 100;
    final logical = logicalFromPlaza(py);
    setState(() => _selected = handIndex);
    _tapField(px, _flip ? 100 - logical : logical);
  }

  void _listenPlays(String matchId) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    _playsSub = FirebaseFirestore.instance.collection('arenaMatches').doc(matchId).collection('plays').snapshots().listen((snap) {
      for (final doc in snap.docs) {
        final data = doc.data();
        if (data['uid'] == uid) continue;
        final seq = (data['seq'] as num?)?.toInt() ?? 0;
        _inbox[seq] = data;
      }
      final sim = _sim;
      if (sim == null) return;
      while (_inbox.containsKey(_nextSeq)) {
        final play = _inbox.remove(_nextSeq)!;
        sim.deployCard(1, (play['card'] as String?) ?? '', (play['x'] as num?)?.toDouble() ?? 50, (play['y'] as num?)?.toDouble() ?? 30);
        _nextSeq += 1;
      }
    });
  }

  void _listenMatch(String matchId) {
    _matchSub = FirebaseFirestore.instance.collection('arenaMatches').doc(matchId).snapshots().listen((snap) {
      final data = snap.data();
      if (data == null) return;
      final raw = data['snap'];
      if (raw is Map) {
        _remote = Map<String, dynamic>.from(raw);
        _noteRemoteHits(raw);
        final stamp = (raw['t'] as num?)?.toDouble();
        if (stamp != null && stamp != _heardAt) {
          _heardAt = stamp;
          final sounds = raw['snd'];
          if (sounds is List) {
            for (final id in sounds) {
              ArenaAudio.instance.play(id.toString());
            }
          }
        }
        if (mounted) setState(() {});
        if (_saved) return;
        final over = raw['over'];
        if (over == 'b') {
          _finish(win: true, draw: false);
        } else if (over == 'a') {
          _finish(win: false, draw: false);
        } else if (over == 'draw') {
          _finish(win: false, draw: true);
        }
      }
    });
  }

  Future<void> _publish(BattleSim sim) async {
    final seat = widget.seat;
    if (seat == null || !seat.host) return;
    try {
      final over = sim.outcome == null ? '' : (sim.outcome!.draw ? 'draw' : (sim.outcome!.winner == 0 ? 'a' : 'b'));
      await FirebaseFirestore.instance.collection('arenaMatches').doc(seat.matchId).set({
        'snap': sim.snapshot(),
        'snapAt': FieldValue.serverTimestamp(),
        'aPing': FieldValue.serverTimestamp(),
        if (sim.outcome != null) 'status': 'done',
        if (sim.outcome != null) 'winner': over,
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  void _finishLocal(BattleOutcome outcome) {
    _finish(win: outcome.winner == 0, draw: outcome.draw);
  }

  Future<void> _finish({required bool win, required bool draw}) async {
    if (_saved) return;
    _saved = true;
    final seed = widget.seat?.seed ?? _sim?.seed ?? 1;
    final card = win ? (_repo.rollExclusive(widget.profile, seed) ?? '') : '';
    final error = await _repo.recordBattle(widget.profile, win: win, draw: draw, cardId: card);
    if (!mounted) return;
    setState(() {
      _won = win;
      _draw = draw;
      _chestCard = card;
      _saveError = error;
    });
  }

  Future<void> _leave() async {
    if (_ended) {
      Navigator.of(context).popUntil((route) => route.settings.name == '/home' || route.isFirst);
      return;
    }
    final giveUp = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text('العودة الآن تُحسب هزيمة وتنقطع السلسلة.', style: arenaText(color: ArenaColors.ink)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('أبقى', style: arenaText(color: ArenaColors.ink))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('هزيمة وخروج', style: arenaText(color: ArenaColors.crimson))),
        ],
      ),
    );
    if (giveUp != true || !mounted) return;
    _sim?.forceOutcome(1);
    await _finish(win: false, draw: false);
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.settings.name == '/home' || route.isFirst);
  }

  void _tapField(double simX, double simY) {
    if (_ended || _selected == null) return;
    final sim = _sim;
    if (sim != null) {
      final error = sim.deploy(0, _selected!, simX, simY);
      setState(() {
        _note = error;
        if (error == null) _selected = null;
      });
      return;
    }
    final hand = _hand!;
    final card = arenaCard(hand.hand[_selected!]);
    String? error;
    if (hand.ki < card.ki) {
      error = 'لا يكفي الكي';
    } else if (simY > 50 || simX < 8 || simX > 92) {
      error = 'نصفك فقط';
    } else if (card.kind == CardKind.spell && simY + card.radius > 50) {
      error = 'التعويذة تبقى كلها في نصفك';
    }
    if (error != null) {
      setState(() => _note = error);
      return;
    }
    final played = hand.play(_selected!);
    final seq = hand.seq;
    setState(() {
      _note = null;
      _selected = null;
    });
    final seat = widget.seat;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (seat == null || uid == null) return;
    FirebaseFirestore.instance.collection('arenaMatches').doc(seat.matchId).collection('plays').doc('${uid}_$seq').set({
      'uid': uid,
      'card': played,
      'x': simX,
      'y': simY,
      'seq': seq,
    });
  }

  @override
  Widget build(BuildContext context) {
    final opponent = widget.seat?.opponentName ?? 'حارس الساحة';
    final clock = _sim?.time ?? _clock;
    final left = math.max(0, arenaMatchSeconds - clock);
    final minutes = left ~/ 60;
    final seconds = left.toInt() % 60;
    return Theme(
      data: arenaTheme(),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFF07060F),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => Center(child: _phoneFrame(constraints, opponent, minutes, seconds)),
            ),
          ),
        ),
      ),
    );
  }

  /// Portrait phone column. Wide windows letterbox it; a real phone fills the screen.
  Widget _phoneFrame(BoxConstraints constraints, String opponent, int minutes, int seconds) {
    const maxWidth = 430.0;
    final size = constraints.biggest;
    late final double width;
    late final double height;
    if (size.width <= maxWidth) {
      width = size.width;
      height = size.height;
    } else {
      height = math.min(size.height, maxWidth * 19.5 / 9);
      width = math.min(maxWidth, height * 9 / 19.5);
    }
    return SizedBox(
      key: const Key('battle-phone'),
      width: width,
      height: height,
      child: ColoredBox(
        color: ArenaColors.night,
        child: Column(
          children: [
            ArenaHud(
              streak: widget.profile.winStreak,
              nickname: widget.profile.nickname,
              center: '${arenaDigits(minutes)}:${arenaDigits(seconds).padLeft(2, '٠')}',
              onExit: _leave,
            ),
            Text(widget.seat == null ? 'ضد حارس الساحة' : 'ضد $opponent', style: arenaText(size: 13, color: ArenaColors.gold)),
            Expanded(child: _field()),
            if (_note != null) Text(_note!, style: arenaText(size: 13, color: ArenaColors.crimson)),
            _kiBar(),
            SizedBox(height: 118, child: _handRow()),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _field() {
    final actors = <_Actor>[];
    var bottomKing = arenaKingHp;
    var bottomRing = arenaRingHp;
    var topKing = arenaKingHp;
    var topRing = arenaRingHp;
    var bottomFace = -math.pi / 2;
    var topFace = math.pi / 2;
    var bottomAtk = 0.0;
    var topAtk = 0.0;
    final shots = <Offset>[];
    final pings = <BattlePing>[];
    final sim = _sim;
    if (sim != null) {
      final mine = sim.kingOf(0);
      final theirs = sim.kingOf(1);
      bottomKing = mine.hp;
      bottomRing = sim.ring[0];
      topKing = theirs.hp;
      topRing = sim.ring[1];
      bottomFace = mine.face;
      topFace = theirs.face;
      bottomAtk = mine.attackT;
      topAtk = theirs.attackT;
      for (final unit in sim.units) {
        if (!unit.alive || unit.king) continue;
        actors.add(_Actor(
          sprite: unit.sprite,
          id: unit.id,
          x: unit.x,
          y: unit.y,
          hp: unit.hp,
          maxHp: unit.maxHp,
          mine: unit.team == 0,
          building: unit.building,
          face: unit.face,
          attack: unit.attackT,
          moving: unit.moving,
          ability: unit.ability,
          born: unit.born,
        ));
      }
      for (final shot in sim.shots) {
        shots.add(Offset(shot.x, shot.y));
      }
      pings.addAll(sim.pings);
    } else if (_remote != null) {
      bottomKing = (_remote!['eKing'] as num?)?.toDouble() ?? arenaKingHp;
      topKing = (_remote!['pKing'] as num?)?.toDouble() ?? arenaKingHp;
      bottomRing = (_remote!['eRing'] as num?)?.toDouble() ?? arenaRingHp;
      topRing = (_remote!['pRing'] as num?)?.toDouble() ?? arenaRingHp;
      bottomFace = -((_remote!['eFace'] as num?)?.toDouble() ?? math.pi / 2);
      topFace = -((_remote!['pFace'] as num?)?.toDouble() ?? -math.pi / 2);
      bottomAtk = (_remote!['eAtk'] as num?)?.toDouble() ?? 0;
      topAtk = (_remote!['pAtk'] as num?)?.toDouble() ?? 0;
      final rawUnits = _remote!['units'];
      if (rawUnits is List) {
        for (final item in rawUnits) {
          if (item is! Map) continue;
          final y = (item['y'] as num?)?.toDouble() ?? 50;
          final abilityIndex = ((item['ab'] as num?)?.toInt() ?? 0).clamp(0, CardAbility.values.length - 1);
          actors.add(_Actor(
            sprite: (item['card'] as String?) ?? 'rino',
            id: (item['id'] as num?)?.toInt() ?? 0,
            x: (item['x'] as num?)?.toDouble() ?? 50,
            y: 100 - y,
            hp: (item['hp'] as num?)?.toDouble() ?? 1,
            maxHp: (item['max'] as num?)?.toDouble() ?? 1,
            mine: item['team'] == 1,
            building: item['b'] == true,
            face: -((item['face'] as num?)?.toDouble() ?? 0),
            attack: (item['atk'] as num?)?.toDouble() ?? 0,
            moving: item['mv'] == true,
            ability: CardAbility.values[abilityIndex],
            born: (item['born'] as num?)?.toDouble() ?? 0,
          ));
        }
      }
    }
    actors.sort((a, b) => a.y.compareTo(b.y));
    final clock = sim?.time ?? _clock;
    return LayoutBuilder(
      builder: (context, constraints) {
        const aspect = 1080 / 1920;
        var boardW = constraints.maxWidth;
        var boardH = boardW / aspect;
        if (boardH > constraints.maxHeight) {
          boardH = constraints.maxHeight;
          boardW = boardH * aspect;
        }
        final field = Size(boardW, boardH);
        Offset at(double x, double y) => Offset(x / 100 * field.width, plazaPercent(y) / 100 * field.height);
        final shakeX = math.sin(_clock * 48) * _shake * 7;
        return Center(
          child: Transform(
            alignment: Alignment.center,
            filterQuality: FilterQuality.low,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.00055)
              ..rotateX(-0.16)
              ..translateByDouble(shakeX, 0, 0, 1),
            child: DragTarget<int>(
              onWillAcceptWithDetails: (_) => !_ended,
              onAcceptWithDetails: (details) => _dropCard(details.offset, details.data),
              builder: (context, candidates, _) {
                return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) {
            final px = details.localPosition.dx / field.width * 100;
            final py = details.localPosition.dy / field.height * 100;
            final logical = logicalFromPlaza(py);
            _tapField(px, _flip ? 100 - logical : logical);
          },
          child: SizedBox(
            key: _boardKey,
            width: field.width,
            height: field.height,
            child: Stack(
            children: [
              Positioned.fill(child: Image.asset('assets/arena/plaza.png', fit: BoxFit.fill, filterQuality: FilterQuality.medium)),
              if (candidates.isNotEmpty || _selected != null)
                Positioned(
                  left: 0,
                  right: 0,
                  top: plazaPercent(50) / 100 * field.height,
                  bottom: 0,
                  child: const IgnorePointer(child: ColoredBox(color: Color(0x3328C878))),
                ),
              _king(at(50, 10), topKing, topRing, false, topFace, topAtk, field, clock),
              _king(at(50, 90), bottomKing, bottomRing, true, bottomFace, bottomAtk, field, clock),
              for (final actor in actors) _unit(at(actor.x, actor.y), actor, field, clock),
              for (final shot in shots)
                Positioned(
                  left: at(shot.dx, shot.dy).dx - 16,
                  top: at(shot.dx, shot.dy).dy - 4,
                  child: IgnorePointer(
                    child: Container(
                      width: 28,
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        gradient: const LinearGradient(colors: [Color(0x00FFE7A0), Color(0xFFFFE7A0)]),
                      ),
                    ),
                  ),
                ),
              for (final pop in _pops)
                Positioned(
                  left: at(pop.x, _flip ? 100 - pop.y : pop.y).dx - 18,
                  top: at(pop.x, _flip ? 100 - pop.y : pop.y).dy - 22,
                  child: IgnorePointer(
                    child: pop.kind == 1
                        ? Text(pop.text, style: arenaText(size: 13, color: const Color(0xFFFFF1C9)))
                        : Container(
                            width: pop.kind == 3 ? 46 : 28,
                            height: pop.kind == 3 ? 46 : 28,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: (pop.kind == 3 ? const Color(0xFFE7D3A1) : const Color(0xFFD9D3EA)).withValues(alpha: (pop.life / pop.max).clamp(0, 1)),
                            ),
                          ),
                  ),
                ),
              for (final ping in pings)
                Positioned(
                  left: at(ping.x, ping.y).dx - ping.radius / 100 * constraints.maxWidth,
                  top: at(ping.x, ping.y).dy - ping.radius / 100 * constraints.maxHeight,
                  width: ping.radius / 50 * constraints.maxWidth,
                  height: ping.radius / 50 * constraints.maxHeight,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0x3328C878),
                        border: Border.all(color: const Color(0xAA7EE0C6)),
                      ),
                    ),
                  ),
                ),
              if (_ended) Positioned.fill(child: _result()),
            ],
          ),
          ),
        );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _king(Offset at, double hp, double ring, bool mine, double face, double attackT, Size field, double clock) {
    final ringFrac = (ring / arenaRingHp).clamp(0.0, 1.0);
    final wall = field.width * 0.30;
    final figure = wall * 0.28;
    final attack = (attackT / 0.34).clamp(0.0, 1.0);
    final flip = math.cos(face) < 0 ? -1.0 : 1.0;
    final breath = 1 + math.sin(clock * 2.1 + (mine ? 0 : 1)) * 0.018;
    final sway = math.sin(clock * 1.3 + (mine ? 0.4 : 0)) * 0.04;
    final flash = attack > 0.7 ? 0.45 : 0.0;
    return Positioned(
      left: at.dx - wall / 2,
      top: at.dy - wall * 0.62,
      width: wall,
      height: wall * 1.05,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            bottom: wall * 0.08,
            child: Container(
              width: wall * 0.72,
              height: 12,
              decoration: BoxDecoration(color: const Color(0x55000000), borderRadius: BorderRadius.circular(12)),
            ),
          ),
          Transform.translate(
            offset: Offset(0, wall * 0.07),
            child: ColorFiltered(
              colorFilter: const ColorFilter.mode(Color(0xFF8A7560), BlendMode.modulate),
              child: Image.asset('assets/arena/match3d/stone.png', width: wall, height: wall * 0.42, fit: BoxFit.fitWidth),
            ),
          ),
          Opacity(
            opacity: ringFrac <= 0 ? 0.15 : 0.45 + 0.55 * ringFrac,
            child: Image.asset('assets/arena/match3d/stone.png', width: wall, height: wall, fit: BoxFit.contain),
          ),
          if (ringFrac < 0.72) CustomPaint(size: Size(wall, wall), painter: _CrackPainter(1 - ringFrac)),
          Transform.translate(
            offset: Offset(flip * attack * 6, -wall * 0.06 - attack * 2),
            child: Transform(
              alignment: Alignment.bottomCenter,
              transform: Matrix4.identity()
                ..rotateZ(sway + flip * attack * 0.08)
                ..scaleByDouble(flip * breath, breath * (1 + attack * 0.04), 1, 1),
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(Colors.white.withValues(alpha: flash), BlendMode.srcATop),
                child: Image.asset('assets/arena/match3d/king.png', width: figure, height: figure, fit: BoxFit.contain),
              ),
            ),
          ),
          Opacity(
            opacity: ringFrac <= 0 ? 0.15 : 0.45 + 0.55 * ringFrac,
            child: Image.asset('assets/arena/match3d/stone_front.png', width: wall, height: wall, fit: BoxFit.contain),
          ),
          Positioned(top: 0, child: _bars(hp / arenaKingHp, ringFrac, mine)),
        ],
      ),
    );
  }

  /// Strike and a few flight frames are drawn smaller on the same canvas.
  /// Scale them back to the side pose so the body does not jump.
  static const _poseFit = <String, double>{
    'rino_strike': 1.25,
    'mira_strike': 1.10,
    'kaito_windup': 1.06,
    'kaito_strike': 1.32,
    'yuna_strike': 1.11,
    'haru_strike': 1.06,
    'sora_strike': 1.29,
    'daichi_strike': 1.25,
    'aoi_strike': 1.08,
    'shin_strike': 1.27,
    'hana_strike': 1.55,
    'ryo_strike': 1.26,
    'nari_strike': 1.27,
    'toka_strike': 1.34,
    'kumo_strike': 1.15,
    'ren_strike': 1.29,
    'mio_strike': 1.36,
    'yoru_strike': 1.29,
    'paper_windup': 1.24,
    'paper_strike': 1.29,
    'swallow_down': 1.31,
    'swallow_up': 1.63,
  };

  /// Pose frame for a unit: wind-up then strike inside the 0.34s attack window,
  /// _down / _up while walking mostly toward / away from the camera, otherwise the side sprite
  /// (mirrored by `flip`). Buildings only have the one front image.
  String _frame(_Actor a, double attack) {
    if (a.building) return a.sprite;
    if (attack > 0.62) return '${a.sprite}_windup';
    if (attack > 0.12) return '${a.sprite}_strike';
    final s = math.sin(a.face);
    if (a.moving && s > 0.72) return '${a.sprite}_down';
    if (a.moving && s < -0.72) return '${a.sprite}_up';
    return a.sprite;
  }

  Widget _unit(Offset at, _Actor actor, Size field, double clock) {
    final mini = actor.sprite == 'swallow' || actor.sprite == 'paper';
    final width = (mini ? 46.0 : (actor.building ? 70.0 : 64.0)) * (0.78 + 0.28 * (actor.y / 100));
    final flip = math.cos(actor.face) < 0 ? -1.0 : 1.0;
    final step = actor.moving ? math.sin(clock * 12 + actor.id) : 0.0;
    final attack = (actor.attack / 0.34).clamp(0.0, 1.0);
    final frame = _frame(actor, attack);
    final sideFrame = !frame.endsWith('_down') && !frame.endsWith('_up');
    final flashing = (_flashUntil[actor.id] ?? 0) > clock;
    final age = (clock - actor.born).clamp(0.0, 2.0);
    final drop = age < 0.42 ? Curves.elasticOut.transform(age / 0.42) : 1.0;
    final fit = _poseFit[frame] ?? 1.0;
    final sx = (1 + step * 0.07 - attack * 0.08) * drop * fit;
    final sy = (1 - step * 0.07 + attack * 0.1) * drop * fit;
    final lean = flip * (actor.moving ? 0.05 : 0.02) + flip * attack * 0.12;
    return Positioned(
      left: at.dx - width / 2 + flip * attack * 10,
      top: at.dy - width * 0.82 + step * 4 - (1 - drop) * 10,
      width: width,
      height: width + 14,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          if (age < 0.5)
            Positioned(
              bottom: 0,
              child: IgnorePointer(
                child: Opacity(
                  opacity: (1 - age / 0.5) * 0.7,
                  child: Container(
                    width: width * (0.35 + 1.1 * age / 0.5),
                    height: width * (0.10 + 0.14 * age / 0.5),
                    decoration: BoxDecoration(color: const Color(0xFFFFF3DC), borderRadius: BorderRadius.circular(width)),
                  ),
                ),
              ),
            ),
          Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.identity()
              ..rotateZ(lean.clamp(-0.18, 0.18))
              ..scaleByDouble((sideFrame ? flip : 1.0) * sx, sy, 1, 1),
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(Colors.white.withValues(alpha: flashing ? 0.55 : 0.0), BlendMode.srcATop),
              child: Image.asset('assets/arena/match3d/$frame.png', width: width, height: width, fit: BoxFit.contain, gaplessPlayback: true),
            ),
          ),
          if (attack > 0.05)
            Positioned(
              bottom: width * 0.35,
              child: IgnorePointer(
                child: Container(
                  width: 8 + 18 * attack,
                  height: 8 + 18 * attack,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _flourish(actor.ability).withValues(alpha: 0.45 * attack),
                  ),
                ),
              ),
            ),
          Positioned(top: 0, child: _bars(actor.maxHp == 0 ? 0 : actor.hp / actor.maxHp, null, actor.mine)),
        ],
      ),
    );
  }

  Color _flourish(CardAbility ability) {
    return switch (ability) {
      CardAbility.burn => const Color(0xFFFF8A3D),
      CardAbility.slow || CardAbility.root || CardAbility.bowSlow => const Color(0xFF8FD4FF),
      CardAbility.splash || CardAbility.slam || CardAbility.star || CardAbility.cannonSplash => const Color(0xFFFFD56A),
      _ => const Color(0xFFFFF6E4),
    };
  }

  Widget _bars(double hp, double? ring, bool mine) {
    Widget bar(double value, Color color) {
      return Container(
        height: 4,
        margin: const EdgeInsets.only(bottom: 2),
        decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(3)),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: value.clamp(0, 1),
          child: DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        ),
      );
    }

    return SizedBox(
      width: 48,
      child: Column(
        children: [
          bar(hp, mine ? ArenaColors.good : ArenaColors.crimson),
          if (ring != null) bar(ring, const Color(0xFFB7A894)),
        ],
      ),
    );
  }

  Widget _kiBar() {
    final ki = _sim?.ki[0] ?? _hand?.ki ?? 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Row(
        children: [
          Text('كي ${arenaDigits(ki, fraction: 1)}', style: arenaText(size: 14, color: ArenaColors.ki)),
          const SizedBox(width: 8),
          for (var i = 0; i < 10; i++)
            Expanded(
              child: Container(
                height: 14,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  color: const Color(0xFF10241E),
                  border: Border.all(color: const Color(0xFF7EE0C6), width: 1),
                ),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: (ki - i).clamp(0, 1).toDouble(),
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: Color.lerp(const Color(0xFF1FA87A), const Color(0xFFD8FFF2), (ki - i).clamp(0, 1))!,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _handRow() {
    final ids = _sim?.hand[0] ?? _hand?.hand ?? const <String>[];
    final next = _sim?.queue[0].firstOrNull ?? _hand?.queue.firstOrNull;
    final ki = _sim?.ki[0] ?? _hand?.ki ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 4; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutBack,
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.bottomCenter,
                    children: [...previous, ?current],
                  ),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(scale: animation, alignment: Alignment.bottomCenter, child: child),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(i < ids.length ? 'slot-$i-${ids[i]}' : 'slot-$i-empty'),
                    child: i < ids.length ? _handSlot(i, ids[i], ki) : const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          SizedBox(
            width: 52,
            child: next == null
                ? const SizedBox.shrink()
                : Opacity(
                    opacity: 0.72,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text('التالية', style: arenaText(size: 10)),
                        const SizedBox(height: 2),
                        Image.asset(arenaCard(next).asset, width: 40, height: 48, fit: BoxFit.contain),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _handSlot(int index, String id, double ki) {
    final lifted = _hover == index || _selected == index;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = index),
      onExit: (_) => setState(() => _hover = null),
      child: Transform.translate(
        offset: Offset(0, lifted ? -8 : 0),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.bottomCenter,
          child: Draggable<int>(
            data: index,
            feedback: Material(
              color: Colors.transparent,
              child: Transform.scale(scale: 1.08, child: ArenaCardFace(card: arenaCard(id), compact: true)),
            ),
            childWhenDragging: Opacity(opacity: 0.35, child: ArenaCardFace(card: arenaCard(id), compact: true)),
            child: ArenaCardFace(
              card: arenaCard(id),
              compact: true,
              selected: _selected == index,
              dim: ki < arenaCard(id).ki,
              onTap: () {
                if (_ended) {
                  openArenaCard(context, arenaCard(id));
                  return;
                }
                setState(() => _selected = _selected == index ? null : index);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _result() {
    final win = _won == true && !_draw;
    final title = _draw ? 'تعادل' : (win ? 'نصر' : 'هزيمة');
    final body = _draw
        ? 'السلسلة كما هي.'
        : win
            ? 'صندوق أحمر: ${arenaDigits(arenaWinCoins)} عملة'
            : 'انقطعت سلسلة الانتصارات.';
    final pulse = 0.94 + math.sin(_clock * 3) * 0.04;
    return ColoredBox(
      color: const Color(0xCC100C20),
      child: Center(
        child: Transform.scale(
          scale: pulse,
          child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: ArenaColors.panel, borderRadius: BorderRadius.circular(18), border: Border.all(color: ArenaColors.gold)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: arenaText(size: 28, color: win ? ArenaColors.gold : Colors.white)),
              const SizedBox(height: 8),
              if (win) Image.asset('assets/arena/chest_open.png', height: 110),
              Text(body, textAlign: TextAlign.center, style: arenaText(size: 16)),
              if (_chestCard.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('بطاقة حصرية', style: arenaText(size: 14, color: ArenaColors.gold)),
                ArenaCardFace(card: arenaCard(_chestCard), onTap: () => openArenaCard(context, arenaCard(_chestCard))),
              ],
              if (_saveError != null) Text(_saveError!, style: arenaText(size: 13, color: ArenaColors.crimson)),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('حسناً', style: arenaText(size: 18, color: ArenaColors.ki)),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

const _kingTop = 248 / 1920 * 100;
const _kingBot = 1672 / 1920 * 100;

/// Maps a battle coordinate (10 = far king, 90 = near king) onto the plaza pads.
double plazaPercent(double logicalY) => _kingTop + (logicalY - 10) / 80 * (_kingBot - _kingTop);

double logicalFromPlaza(double percent) => 10 + (percent - _kingTop) / (_kingBot - _kingTop) * 80;

class _Pop {
  _Pop(this.x, this.y, this.life, this.text, this.kind) : max = life;

  final double x;
  final double y;
  final String text;
  final int kind;
  final double max;
  double life;
}

class _CrackPainter extends CustomPainter {
  _CrackPainter(this.amount);

  final double amount;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF4A3B2A).withValues(alpha: 0.35 + 0.5 * amount)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final c = Offset(size.width / 2, size.height / 2);
    for (var i = 0; i < (3 + amount * 5).floor(); i++) {
      final a = i * 1.3;
      canvas.drawLine(c, c + Offset(math.cos(a) * size.width * 0.28, math.sin(a) * size.height * 0.22), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CrackPainter oldDelegate) => oldDelegate.amount != amount;
}
