import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'arena_catalog.dart';

class ChestRecord {
  const ChestRecord({required this.coins, required this.cardId, required this.at});

  final int coins;
  final String cardId;
  final DateTime at;
}

class ArenaProfile {
  const ArenaProfile({
    required this.nickname,
    required this.coins,
    required this.owned,
    required this.deck,
    required this.bannerColor,
    required this.bannerEmblem,
    required this.bannerMotto,
    required this.winStreak,
    required this.wins,
    required this.losses,
    required this.draws,
    required this.dailyDay,
    required this.lastChestCard,
  });

  final String nickname;
  final int coins;
  final Map<String, int> owned;
  final List<String> deck;
  final int bannerColor;
  final int bannerEmblem;
  final int bannerMotto;
  final int winStreak;
  final int wins;
  final int losses;
  final int draws;
  final int dailyDay;
  final String lastChestCard;

  int countOf(String id) => owned[id] ?? 0;

  bool get deckReady {
    if (deck.length != arenaDeckSize) return false;
    if (deck.toSet().length != arenaDeckSize) return false;
    return deck.every((id) => countOf(id) > 0);
  }
}

class ArenaRepository {
  ArenaRepository();

  static final shared = ArenaRepository();

  ArenaProfile? memory;
  final List<ChestRecord> memoryChests = [];
  DateTime? memoryMatchAt;

  void debugReset() {
    memory = null;
    memoryChests.clear();
    memoryMatchAt = null;
  }

  bool get online {
    if (Firebase.apps.isEmpty) return false;
    return FirebaseAuth.instance.currentUser != null;
  }

  String? get uid {
    if (!online) return 'local';
    return FirebaseAuth.instance.currentUser?.uid;
  }

  /// Personal banner art stays on this phone. It is not a Firestore field.
  Future<String> loadBannerArt() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('arena_banner_art_${uid ?? 'local'}') ?? '';
    return arenaBannerArtById(id) == null ? '' : id;
  }

  Future<void> saveBannerArt(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'arena_banner_art_${uid ?? 'local'}';
    if (arenaBannerArtById(id) == null) {
      await prefs.remove(key);
      return;
    }
    await prefs.setString(key, id);
  }

  DocumentReference<Map<String, dynamic>>? get _doc {
    if (!online) return null;
    final id = FirebaseAuth.instance.currentUser?.uid;
    if (id == null) return null;
    return FirebaseFirestore.instance.collection('arenaProfiles').doc(id);
  }

  Future<ArenaProfile?> load() async {
    final doc = _doc;
    if (doc == null) return memory;
    try {
      final snap = await doc.get();
      if (!snap.exists) return null;
      return _profile(snap.data() ?? {});
    } catch (_) {
      return memory;
    }
  }

  Future<List<ChestRecord>> chests() async {
    final doc = _doc;
    if (doc == null) return List<ChestRecord>.from(memoryChests.reversed);
    try {
      final snap = await doc.collection('chests').orderBy('at', descending: true).limit(8).get();
      return [
        for (final item in snap.docs)
          ChestRecord(
            coins: (item.data()['coins'] as num?)?.toInt() ?? 0,
            cardId: item.data()['card'] as String? ?? '',
            at: item.data()['at'] is Timestamp ? (item.data()['at'] as Timestamp).toDate() : DateTime.now(),
          ),
      ];
    } catch (_) {
      return List<ChestRecord>.from(memoryChests.reversed);
    }
  }

  Future<String?> create(String nickname) async {
    final name = nickname.trim();
    if (!arenaNickOk(name)) return 'الأحرف الإنجليزية والأرقام فقط، من ٣ إلى ١٤';
    final profile = ArenaProfile(
      nickname: name,
      coins: arenaStartCoins,
      owned: arenaStarterOwned(),
      deck: List<String>.from(arenaStarterDeck),
      bannerColor: 0,
      bannerEmblem: 0,
      bannerMotto: 0,
      winStreak: 0,
      wins: 0,
      losses: 0,
      draws: 0,
      dailyDay: 0,
      lastChestCard: '',
    );
    final doc = _doc;
    if (doc == null) {
      memory = profile;
      return null;
    }
    try {
      await doc.set({
        ..._map(profile),
        'lastBuy': '',
        'lastMatchAt': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      memory = profile;
      return null;
    } catch (_) {
      return 'تعذر حفظ الاسم';
    }
  }

  Future<String?> rename(ArenaProfile profile, String nickname) async {
    final name = nickname.trim();
    if (!arenaNickOk(name)) return 'الأحرف الإنجليزية والأرقام فقط، من ٣ إلى ١٤';
    final doc = _doc;
    final next = ArenaProfile(
      nickname: name,
      coins: profile.coins,
      owned: profile.owned,
      deck: profile.deck,
      bannerColor: profile.bannerColor,
      bannerEmblem: profile.bannerEmblem,
      bannerMotto: profile.bannerMotto,
      winStreak: profile.winStreak,
      wins: profile.wins,
      losses: profile.losses,
      draws: profile.draws,
      dailyDay: profile.dailyDay,
      lastChestCard: profile.lastChestCard,
    );
    if (doc == null) {
      memory = next;
      return null;
    }
    try {
      await doc.update({'nickname': name, 'updatedAt': FieldValue.serverTimestamp()});
      memory = next;
      return null;
    } catch (_) {
      return 'تعذر حفظ الاسم';
    }
  }

  Future<String?> saveDeck(ArenaProfile profile, List<String> deck) async {
    if (deck.length != arenaDeckSize || deck.toSet().length != arenaDeckSize) return 'المجموعة عشر بطاقات مختلفة';
    if (deck.any((id) => !arenaById.containsKey(id) || profile.countOf(id) < 1)) return 'بطاقة غير مملوكة';
    final doc = _doc;
    if (doc == null) {
      memory = _with(profile, deck: deck);
      return null;
    }
    try {
      await doc.update({'deck': deck, 'updatedAt': FieldValue.serverTimestamp()});
      memory = _with(profile, deck: deck);
      return null;
    } catch (_) {
      return 'تعذر حفظ المجموعة';
    }
  }

  Future<String?> saveBanner(ArenaProfile profile, {required int color, required int emblem, required int motto}) async {
    if (color < 0 || color > 5 || emblem < 0 || emblem > 5 || motto < 0 || motto >= arenaMottos.length) {
      return 'راية غير صالحة';
    }
    final doc = _doc;
    final next = _with(profile, bannerColor: color, bannerEmblem: emblem, bannerMotto: motto);
    if (doc == null) {
      memory = next;
      return null;
    }
    try {
      await doc.update({
        'bannerColor': color,
        'bannerEmblem': emblem,
        'bannerMotto': motto,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      memory = next;
      return null;
    } catch (_) {
      return 'تعذر حفظ الراية';
    }
  }

  Future<String?> buy(ArenaProfile profile, String cardId) async {
    final card = arenaById[cardId];
    if (card == null || !card.inShop) return 'لا تُباع هذه البطاقة';
    if (profile.countOf(cardId) > 0) return 'تملكها';
    if (profile.coins < card.price) return 'عملاتك لا تكفي';
    final owned = Map<String, int>.from(profile.owned);
    owned[cardId] = 1;
    final next = _with(profile, coins: profile.coins - card.price, owned: owned);
    final doc = _doc;
    if (doc == null) {
      memory = next;
      return null;
    }
    try {
      await doc.update({
        'coins': FieldValue.increment(-card.price),
        'owned.$cardId': FieldValue.increment(1),
        'lastBuy': cardId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      memory = next;
      return null;
    } catch (_) {
      return 'تعذر الشراء';
    }
  }

  Future<String?> claimDaily(ArenaProfile profile) async {
    final today = arenaDayKey(DateTime.now().toUtc());
    if (profile.dailyDay == today) return 'استلمتها اليوم';
    final next = _with(profile, coins: profile.coins + arenaDailyCoins, dailyDay: today);
    final doc = _doc;
    if (doc == null) {
      memory = next;
      return null;
    }
    try {
      await doc.update({
        'coins': FieldValue.increment(arenaDailyCoins),
        'dailyDay': today,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      memory = next;
      return null;
    } catch (_) {
      return 'تعذر استلام المكافأة';
    }
  }

  Future<String?> recordBattle(ArenaProfile profile, {required bool win, required bool draw, String cardId = ''}) async {
    if (cardId.isNotEmpty && arenaById[cardId]?.exclusive != true) return 'بطاقة غير صالحة';
    final now = DateTime.now();
    if (memoryMatchAt != null && now.difference(memoryMatchAt!) < const Duration(seconds: 20) && _doc == null) {
      return 'انتظر قليلاً قبل معركة أخرى';
    }
    final owned = Map<String, int>.from(profile.owned);
    var coins = profile.coins;
    var streak = profile.winStreak;
    var wins = profile.wins;
    var losses = profile.losses;
    var draws = profile.draws;
    var chest = '';
    if (win) {
      coins += arenaWinCoins;
      streak += 1;
      wins += 1;
      if (cardId.isNotEmpty) {
        owned[cardId] = (owned[cardId] ?? 0) + 1;
        chest = cardId;
      }
    } else if (draw) {
      draws += 1;
    } else {
      losses += 1;
      streak = 0;
    }
    final next = ArenaProfile(
      nickname: profile.nickname,
      coins: coins,
      owned: owned,
      deck: profile.deck,
      bannerColor: profile.bannerColor,
      bannerEmblem: profile.bannerEmblem,
      bannerMotto: profile.bannerMotto,
      winStreak: streak,
      wins: wins,
      losses: losses,
      draws: draws,
      dailyDay: profile.dailyDay,
      lastChestCard: chest,
    );
    final doc = _doc;
    if (doc == null) {
      memory = next;
      memoryMatchAt = now;
      if (win) memoryChests.add(ChestRecord(coins: arenaWinCoins, cardId: chest, at: now));
      return null;
    }
    try {
      final payload = <String, Object?>{
        'lastMatchAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'lastChestCard': chest,
      };
      if (win) {
        payload['coins'] = FieldValue.increment(arenaWinCoins);
        payload['wins'] = FieldValue.increment(1);
        payload['winStreak'] = FieldValue.increment(1);
        if (chest.isNotEmpty) payload['owned.$chest'] = FieldValue.increment(1);
      } else if (draw) {
        payload['draws'] = FieldValue.increment(1);
      } else {
        payload['losses'] = FieldValue.increment(1);
        payload['winStreak'] = 0;
      }
      await doc.update(payload);
      if (win) {
        await doc.collection('chests').add({
          'coins': arenaWinCoins,
          'card': chest,
          'at': FieldValue.serverTimestamp(),
        });
      }
      memory = next;
      return null;
    } catch (_) {
      return 'تعذر حفظ النتيجة';
    }
  }

  String? rollExclusive(ArenaProfile profile, int seed) {
    final pool = ['yoru', 'sena'].where((id) => profile.countOf(id) == 0).toList();
    if (pool.isEmpty) return null;
    final roll = seed.abs() % 100;
    if (roll >= 18) return null;
    return pool[seed.abs() % pool.length];
  }

  ArenaProfile _with(
    ArenaProfile profile, {
    int? coins,
    Map<String, int>? owned,
    List<String>? deck,
    int? bannerColor,
    int? bannerEmblem,
    int? bannerMotto,
    int? dailyDay,
  }) {
    return ArenaProfile(
      nickname: profile.nickname,
      coins: coins ?? profile.coins,
      owned: owned ?? profile.owned,
      deck: deck ?? profile.deck,
      bannerColor: bannerColor ?? profile.bannerColor,
      bannerEmblem: bannerEmblem ?? profile.bannerEmblem,
      bannerMotto: bannerMotto ?? profile.bannerMotto,
      winStreak: profile.winStreak,
      wins: profile.wins,
      losses: profile.losses,
      draws: profile.draws,
      dailyDay: dailyDay ?? profile.dailyDay,
      lastChestCard: profile.lastChestCard,
    );
  }

  Map<String, Object?> _map(ArenaProfile profile) {
    return {
      'nickname': profile.nickname,
      'coins': profile.coins,
      'owned': profile.owned,
      'deck': profile.deck,
      'bannerColor': profile.bannerColor,
      'bannerEmblem': profile.bannerEmblem,
      'bannerMotto': profile.bannerMotto,
      'winStreak': profile.winStreak,
      'wins': profile.wins,
      'losses': profile.losses,
      'draws': profile.draws,
      'dailyDay': profile.dailyDay,
      'lastChestCard': profile.lastChestCard,
    };
  }

  ArenaProfile _profile(Map<String, dynamic> data) {
    final ownedRaw = data['owned'];
    final owned = <String, int>{
      for (final card in arenaCards) card.id: 0,
    };
    if (ownedRaw is Map) {
      for (final entry in ownedRaw.entries) {
        final key = entry.key.toString();
        if (owned.containsKey(key)) owned[key] = (entry.value as num?)?.toInt() ?? 0;
      }
    }
    final deckRaw = data['deck'];
    final deck = deckRaw is List ? [for (final item in deckRaw) item.toString()] : List<String>.from(arenaStarterDeck);
    return ArenaProfile(
      nickname: (data['nickname'] as String?) ?? '',
      coins: (data['coins'] as num?)?.toInt() ?? 0,
      owned: owned,
      deck: deck,
      bannerColor: (data['bannerColor'] as num?)?.toInt() ?? 0,
      bannerEmblem: (data['bannerEmblem'] as num?)?.toInt() ?? 0,
      bannerMotto: (data['bannerMotto'] as num?)?.toInt() ?? 0,
      winStreak: (data['winStreak'] as num?)?.toInt() ?? 0,
      wins: (data['wins'] as num?)?.toInt() ?? 0,
      losses: (data['losses'] as num?)?.toInt() ?? 0,
      draws: (data['draws'] as num?)?.toInt() ?? 0,
      dailyDay: (data['dailyDay'] as num?)?.toInt() ?? 0,
      lastChestCard: (data['lastChestCard'] as String?) ?? '',
    );
  }
}
