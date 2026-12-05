import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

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
  const _Actor(this.sprite, this.x, this.y, this.hp, this.maxHp, this.mine, this.building);

  final String sprite;
  final double x;
  final double y;
  final double hp;
  final double maxHp;
  final bool mine;
  final bool building;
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
    if (!_ended) _clock += dt;
    final sim = _sim;
    if (sim != null && sim.outcome == null) {
      sim.step(dt);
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
    _ticker?.stop();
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

  void _tapField(double viewX, double viewY) {
    if (_ended || _selected == null) return;
    final simX = viewX;
    final simY = _flip ? 100 - viewY : viewY;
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
          body: SafeArea(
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
                SizedBox(height: 112, child: _handRow()),
                const SizedBox(height: 6),
              ],
            ),
          ),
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
    final shots = <Offset>[];
    final pings = <BattlePing>[];
    final sim = _sim;
    if (sim != null) {
      bottomKing = sim.kingOf(0).hp;
      bottomRing = sim.ring[0];
      topKing = sim.kingOf(1).hp;
      topRing = sim.ring[1];
      for (final unit in sim.units) {
        if (!unit.alive || unit.king) continue;
        actors.add(_Actor(unit.sprite, unit.x, unit.y, unit.hp, unit.maxHp, unit.team == 0, unit.building));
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
      final rawUnits = _remote!['units'];
      if (rawUnits is List) {
        for (final item in rawUnits) {
          if (item is! Map) continue;
          final y = (item['y'] as num?)?.toDouble() ?? 50;
          actors.add(_Actor(
            (item['card'] as String?) ?? 'rino',
            (item['x'] as num?)?.toDouble() ?? 50,
            100 - y,
            (item['hp'] as num?)?.toDouble() ?? 1,
            (item['max'] as num?)?.toDouble() ?? 1,
            item['team'] == 1,
            item['b'] == true,
          ));
        }
      }
    }
    actors.sort((a, b) => a.y.compareTo(b.y));
    return LayoutBuilder(
      builder: (context, constraints) {
        Offset at(double x, double y) => Offset(x / 100 * constraints.maxWidth, y / 100 * constraints.maxHeight);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) {
            _tapField(details.localPosition.dx / constraints.maxWidth * 100, details.localPosition.dy / constraints.maxHeight * 100);
          },
          child: SizedBox(
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            child: Stack(
            children: [
              Positioned.fill(child: Image.asset('assets/arena/plaza.png', fit: BoxFit.cover)),
              Positioned(left: 0, right: 0, top: constraints.maxHeight / 2, bottom: 0, child: const IgnorePointer(child: ColoredBox(color: Color(0x1400C88A)))),
              _king(at(50, 10), topKing, topRing, false),
              _king(at(50, 90), bottomKing, bottomRing, true),
              for (final actor in actors) _unit(at(actor.x, actor.y), actor),
              for (final shot in shots)
                Positioned(
                  left: at(shot.dx, shot.dy).dx - 5,
                  top: at(shot.dx, shot.dy).dy - 5,
                  child: Container(width: 10, height: 10, decoration: const BoxDecoration(color: ArenaColors.gold, shape: BoxShape.circle)),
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
    );
  }

  Widget _king(Offset at, double hp, double ring, bool mine) {
    final ringFrac = (ring / arenaRingHp).clamp(0.0, 1.0);
    return Positioned(
      left: at.dx - 62,
      top: at.dy - 58,
      width: 124,
      height: 116,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: const Size(124, 90), painter: _RingPainter(ringFrac)),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _bars(hp / arenaKingHp, ringFrac, mine),
              Image.asset('assets/arena/king.png', width: 62, height: 78, fit: BoxFit.contain),
            ],
          ),
        ],
      ),
    );
  }

  Widget _unit(Offset at, _Actor actor) {
    final width = actor.sprite == 'swallow' || actor.sprite == 'paper' ? 36.0 : (actor.building ? 64.0 : 52.0);
    return Positioned(
      left: at.dx - width / 2,
      top: at.dy - width,
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _bars(actor.maxHp == 0 ? 0 : actor.hp / actor.maxHp, null, actor.mine),
          Image.asset('assets/arena/${actor.sprite}.png', width: width, height: width * 1.15, fit: BoxFit.contain),
        ],
      ),
    );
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
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 12,
                child: Stack(
                  children: [
                    const ColoredBox(color: Colors.black45, child: SizedBox.expand()),
                    FractionallySizedBox(
                      widthFactor: (ki / arenaKiMax).clamp(0, 1),
                      child: const ColoredBox(color: ArenaColors.ki),
                    ),
                  ],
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
    return ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      children: [
        for (var i = 0; i < ids.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ArenaCardFace(
              card: arenaCard(ids[i]),
              compact: true,
              selected: _selected == i,
              dim: ki < arenaCard(ids[i]).ki,
              onTap: () {
                if (_ended) {
                  openArenaCard(context, arenaCard(ids[i]));
                  return;
                }
                setState(() => _selected = _selected == i ? null : i);
              },
            ),
          ),
        if (next != null)
          Padding(
            padding: const EdgeInsets.only(left: 8, top: 18),
            child: Opacity(
              opacity: 0.7,
              child: Column(
                children: [
                  Text('التالية', style: arenaText(size: 11)),
                  Image.asset(arenaCard(next).asset, width: 42, height: 52, fit: BoxFit.contain),
                ],
              ),
            ),
          ),
      ],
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
    return ColoredBox(
      color: const Color(0xCC100C20),
      child: Center(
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
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.fraction);

  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    final alive = (fraction * 10).ceil();
    final center = Offset(size.width / 2, size.height / 2);
    for (var i = 0; i < 10; i++) {
      if (i >= alive) continue;
      final angle = -math.pi / 2 + i * math.pi * 2 / 10;
      final point = Offset(center.dx + math.cos(angle) * size.width * 0.38, center.dy + math.sin(angle) * size.height * 0.36);
      final rect = Rect.fromCenter(center: point, width: 18, height: 14);
      canvas.drawOval(rect.shift(const Offset(1, 2)), Paint()..color = const Color(0xFF6E655C));
      canvas.drawOval(rect, Paint()..color = const Color(0xFFC8BBA8));
      canvas.drawOval(rect.deflate(3), Paint()..color = const Color(0xFFE7DCCA));
      if (fraction < 0.55) {
        canvas.drawLine(rect.centerLeft, rect.bottomRight, Paint()..color = const Color(0xFF6E655C)..strokeWidth = 1);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) => oldDelegate.fraction != fraction;
}
