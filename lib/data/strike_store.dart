import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

const strikeWarning =
    'انت على وشك تخسر مشوارك مع الستريك! قم بتحديث واحد صحيح يفيد غيرك متى خرجت من بيتك حتى يجدد الستريك نفسه . مع تحية فريق التطوير';

const strikeWeek = Duration(days: 7);
const _strikeWarnAt = Duration(days: 6);

const chatEmojiIds = [
  'capybara',
  'kevin',
  'jackson',
  'sink',
  'gates',
  'pout',
  'palm',
  'cat',
  'shrek',
  'bale',
  'monkey',
  'glare',
];

class StrikeRow {
  const StrikeRow({required this.uid, required this.username, required this.strike, this.emoji = ''});

  final String uid;
  final String username;
  final int strike;
  final String emoji;
}

class OwnStrike {
  const OwnStrike({this.count = 0, this.at});

  final int count;
  final DateTime? at;
}

class StrikeStore {
  static bool get ready => Firebase.apps.isNotEmpty;

  static int liveStrike(int stored, DateTime? at, DateTime now) {
    if (stored <= 0 || at == null) return 0;
    if (now.difference(at) >= strikeWeek) return 0;
    return stored;
  }

  static Future<void> ensureRegistered() async {
    if (!ready) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final ref = FirebaseFirestore.instance.collection('registry').doc(user.uid);
      final snap = await ref.get();
      if (snap.exists) return;
      await ref.set({'createdAt': FieldValue.serverTimestamp()});
    } catch (_) {}
  }

  static Future<int> accountCount() async {
    if (!ready) return 0;
    try {
      final count = await FirebaseFirestore.instance.collection('registry').count().get();
      return count.count ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Stream<List<StrikeRow>> watchTop() {
    if (!ready) return Stream.value(const []);
    return FirebaseFirestore.instance.collection('strikes').orderBy('strike', descending: true).limit(40).snapshots().map((snap) {
      final now = DateTime.now();
      final rows = <StrikeRow>[];
      for (final doc in snap.docs) {
        final data = doc.data();
        final at = data['strikeAt'];
        final stored = (data['strike'] as num?)?.toInt() ?? 0;
        final strike = liveStrike(stored, at is Timestamp ? at.toDate() : null, now);
        final name = (data['username'] as String?)?.trim() ?? '';
        final emoji = (data['emoji'] as String?) ?? '';
        if (strike <= 0 || name.isEmpty) continue;
        rows.add(StrikeRow(uid: doc.id, username: name, strike: strike, emoji: chatEmojiIds.contains(emoji) ? emoji : ''));
      }
      rows.sort((a, b) => b.strike.compareTo(a.strike));
      if (rows.length > 15) return rows.sublist(0, 15);
      return rows;
    });
  }

  static Stream<int> watchUser(String uid) {
    if (!ready || uid.isEmpty) return Stream.value(0);
    return FirebaseFirestore.instance.collection('strikes').doc(uid).snapshots().map((snap) => _liveCount(snap.data()));
  }

  /// The signed-in user's live strike, the same number the leaderboard shows.
  static Stream<OwnStrike> watchOwn() {
    if (!ready) return Stream.value(const OwnStrike());
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(const OwnStrike());
    return FirebaseFirestore.instance.collection('strikes').doc(user.uid).snapshots().map((snap) {
      final data = snap.data();
      final count = _liveCount(data);
      final at = data?['strikeAt'];
      final when = at is Timestamp ? at.toDate() : null;
      return OwnStrike(count: count, at: count == 0 ? null : when);
    });
  }

  static int _liveCount(Map<String, dynamic>? data) {
    if (data == null) return 0;
    final at = data['strikeAt'];
    return liveStrike((data['strike'] as num?)?.toInt() ?? 0, at is Timestamp ? at.toDate() : null, DateTime.now());
  }

  /// Called after a wait update is saved. One accepted update adds one strike.
  /// A week with no update clears the count first, then this update starts it at 1.
  static Future<void> recordUpdate(String username) async {
    if (!ready) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final accountRef = FirebaseFirestore.instance.collection('accounts').doc(user.uid);
    final strikeRef = FirebaseFirestore.instance.collection('strikes').doc(user.uid);
    final name = username.trim().isEmpty ? (user.email ?? '') : username.trim();
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final account = await tx.get(accountRef);
      final data = account.data() ?? {};
      if (data['banned'] == true) {
        final until = data['banUntil'];
        if (until is! Timestamp || until.toDate().isAfter(DateTime.now())) return;
      }
      final at = data['strikeAt'];
      final next = liveStrike((data['strike'] as num?)?.toInt() ?? 0, at is Timestamp ? at.toDate() : null, DateTime.now()) + 1;
      final stamp = FieldValue.serverTimestamp();
      tx.set(accountRef, {'strike': next, 'strikeAt': stamp}, SetOptions(merge: true));
      tx.set(strikeRef, {'username': name, 'strike': next, 'strikeAt': stamp, 'uid': user.uid}, SetOptions(merge: true));
    });
  }

  static Future<void> clear(String uid, String username) async {
    if (!ready || uid.isEmpty) return;
    try {
      await FirebaseFirestore.instance.collection('strikes').doc(uid).set({
        'username': username,
        'strike': 0,
        'strikeAt': FieldValue.serverTimestamp(),
        'uid': uid,
      }, SetOptions(merge: true));
      await FirebaseFirestore.instance.collection('accounts').doc(uid).set({
        'strike': 0,
        'strikeAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  static Future<void> setEmoji(String emojiId) async {
    if (!ready || !chatEmojiIds.contains(emojiId)) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await FirebaseFirestore.instance.collection('strikes').doc(user.uid).set({'emoji': emojiId}, SetOptions(merge: true));
  }

  /// The warning text when this account is inside the last day of its strike. Null otherwise.
  static Future<String?> takeWarning() async {
    if (!ready) return null;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    try {
      await ensureRegistered();
      final data = (await FirebaseFirestore.instance.collection('accounts').doc(user.uid).get()).data();
      if (data == null) return null;
      final at = data['strikeAt'];
      if (at is! Timestamp) return null;
      final stored = (data['strike'] as num?)?.toInt() ?? 0;
      final last = at.toDate();
      if (liveStrike(stored, last, DateTime.now()) == 0) {
        if (stored > 0) await clear(user.uid, (data['username'] as String?) ?? '');
        return null;
      }
      if (DateTime.now().difference(last) < _strikeWarnAt) return null;
      final prefs = await SharedPreferences.getInstance();
      final key = 'strike.warned.${user.uid}.${last.millisecondsSinceEpoch}';
      if (prefs.getBool(key) == true) return null;
      await prefs.setBool(key, true);
      return strikeWarning;
    } catch (_) {
      return null;
    }
  }
}
