import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'arena_catalog.dart';
import 'arena_store.dart';

class PlazaSeat {
  const PlazaSeat({
    required this.matchId,
    required this.host,
    required this.opponentName,
    required this.opponentDeck,
    required this.seed,
  });

  final String matchId;
  final bool host;
  final String opponentName;
  final List<String> opponentDeck;
  final int seed;
}

class PlazaMatchmaker {
  Future<PlazaSeat?> seek(ArenaProfile me) async {
    if (!ArenaRepository.shared.online) return null;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final queue = FirebaseFirestore.instance.collection('arenaQueue').doc(user.uid);
    try {
      await queue.set({
        'uid': user.uid,
        'nickname': me.nickname,
        'deck': me.deck,
        'joinedAt': FieldValue.serverTimestamp(),
        'claimedBy': null,
      });
      final mine = await queue.get();
      final myJoin = mine.data()?['joinedAt'];
      if (myJoin is! Timestamp) {
        await queue.delete();
        return null;
      }
      PlazaSeat? found;
      final sub = FirebaseFirestore.instance.collection('arenaMatches').where('b', isEqualTo: user.uid).limit(3).snapshots().listen((snap) {
        for (final doc in snap.docs) {
          final data = doc.data();
          if (data['status'] != 'live' || found != null) continue;
          final deck = _deck(data['aDeck']);
          if (deck == null) continue;
          found = PlazaSeat(
            matchId: doc.id,
            host: false,
            opponentName: (data['aName'] as String?) ?? 'خصم',
            opponentDeck: deck,
            seed: (data['seed'] as num?)?.toInt() ?? 1,
          );
        }
      });
      final deadline = DateTime.now().add(const Duration(seconds: 7));
      while (found == null && DateTime.now().isBefore(deadline)) {
        found = await _claim(user.uid, me, myJoin);
        if (found != null) break;
        await Future<void>.delayed(const Duration(milliseconds: 420));
      }
      await sub.cancel();
      try {
        await queue.delete();
      } catch (_) {}
      return found;
    } catch (_) {
      try {
        await queue.delete();
      } catch (_) {}
      return null;
    }
  }

  Future<PlazaSeat?> _claim(String uid, ArenaProfile me, Timestamp myJoin) async {
    final waiting = await FirebaseFirestore.instance.collection('arenaQueue').orderBy('joinedAt').limit(6).get();
    for (final doc in waiting.docs) {
      if (doc.id == uid) continue;
      final data = doc.data();
      if (data['claimedBy'] != null) continue;
      final joined = data['joinedAt'];
      if (joined is! Timestamp || !joined.toDate().isBefore(myJoin.toDate())) continue;
      final deck = _deck(data['deck']);
      if (deck == null) continue;
      final matchId = '${_cut(uid)}_${_cut(doc.id)}_${DateTime.now().millisecondsSinceEpoch}';
      final seed = DateTime.now().millisecondsSinceEpoch & 0x7fffffff;
      try {
        await FirebaseFirestore.instance.runTransaction((tx) async {
          final fresh = await tx.get(doc.reference);
          if (!fresh.exists || fresh.data()?['claimedBy'] != null) {
            throw StateError('taken');
          }
          tx.update(doc.reference, {'claimedBy': uid});
          tx.set(FirebaseFirestore.instance.collection('arenaMatches').doc(matchId), {
            'a': uid,
            'b': doc.id,
            'aName': me.nickname,
            'bName': (fresh.data()?['nickname'] as String?) ?? 'خصم',
            'aDeck': me.deck,
            'bDeck': deck,
            'seed': seed,
            'status': 'live',
            'createdAt': FieldValue.serverTimestamp(),
            'winner': null,
          });
          tx.delete(FirebaseFirestore.instance.collection('arenaQueue').doc(uid));
        });
        return PlazaSeat(
          matchId: matchId,
          host: true,
          opponentName: (data['nickname'] as String?) ?? 'خصم',
          opponentDeck: deck,
          seed: seed,
        );
      } catch (_) {}
    }
    return null;
  }

  String _cut(String value) => value.substring(0, value.length < 6 ? value.length : 6);

  List<String>? _deck(Object? raw) {
    if (raw is! List || raw.length != arenaDeckSize) return null;
    final deck = [for (final item in raw) item.toString()];
    if (deck.any((id) => !arenaById.containsKey(id))) return null;
    return deck;
  }
}
