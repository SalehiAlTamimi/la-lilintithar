import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'admin_log.dart';
import 'wait_place.dart';

const favoriteLimit = 5;

class FavoritePlace {
  const FavoritePlace({
    required this.category,
    required this.district,
    required this.neighborhood,
    required this.placeName,
  });

  final String category;
  final String district;
  final String neighborhood;
  final String placeName;

  String get key => '$category|$district|$neighborhood|$placeName';

  WaitPlace get wait => WaitPlace(
        category: category,
        district: district,
        neighborhood: neighborhood,
        placeName: placeName,
      );

  String encode() => [category, district, neighborhood, placeName].join('\u001f');

  static FavoritePlace decode(String raw) {
    final parts = raw.split('\u001f');
    if (parts.length == 4) {
      return FavoritePlace(category: parts[0], district: parts[1], neighborhood: parts[2], placeName: parts[3]);
    }
    return FavoritePlace(category: '', district: '', neighborhood: '', placeName: raw);
  }
}

enum FavoriteToggle { added, removed, limited }

/// Places the signed-in account starred. Capped at five, and never shared across accounts.
class FavoriteStore extends ChangeNotifier {
  FavoriteStore._();

  static final instance = FavoriteStore._();

  final List<FavoritePlace> _places = [];
  var _ready = false;
  String? _bound;
  var _ticket = 0;

  List<FavoritePlace> get places => List.unmodifiable(_places);

  bool get ready => _ready;

  bool contains(FavoritePlace place) => _places.any((item) => item.key == place.key);

  String? get _uid {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser?.uid;
  }

  Future<void> ensureLoaded() async {
    final uid = _uid;
    if (_ready && uid == _bound) return;
    final ticket = ++_ticket;
    _bound = uid;
    _ready = false;
    _places.clear();
    notifyListeners();
    if (uid != null) {
      final prefs = await SharedPreferences.getInstance();
      if (ticket != _ticket) return;
      _places.addAll((prefs.getStringList('favorites.$uid') ?? const []).map(FavoritePlace.decode));
      notifyListeners();
      await _pullRemote(ticket, uid);
    }
    if (ticket != _ticket) return;
    _ready = true;
    notifyListeners();
  }

  /// Re-reads the signed-in account's favorites without clearing the list first.
  /// Used when the app resumes so the home-screen widget can publish a fresh snapshot.
  Future<void> reload() async {
    final uid = _uid;
    if (!_ready || uid != _bound) {
      await ensureLoaded();
      return;
    }
    if (uid == null) {
      notifyListeners();
      return;
    }
    final ticket = ++_ticket;
    await _pullRemote(ticket, uid);
    if (ticket != _ticket) return;
    _ready = true;
    notifyListeners();
  }

  Future<void> _pullRemote(int ticket, String uid) async {
    if (Firebase.apps.isEmpty) return;
    try {
      final data = (await FirebaseFirestore.instance.collection('userFavorites').doc(uid).get()).data();
      if (ticket != _ticket) return;
      final names = data?['names'];
      if (names is! List) return;
      _places
        ..clear()
        ..addAll(names.whereType<String>().where((name) => name.isNotEmpty).map(FavoritePlace.decode));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('favorites.$uid', [for (final place in _places) place.encode()]);
    } catch (_) {}
  }

  Future<FavoriteToggle> toggle(FavoritePlace place) async {
    await ensureLoaded();
    final removed = _places.indexWhere((item) => item.key == place.key);
    if (removed >= 0) {
      _places.removeAt(removed);
      notifyListeners();
      await _persist();
      await AdminLog.add(_actor(), 'إزالة مفضل: ${place.placeName}');
      return FavoriteToggle.removed;
    }
    if (_places.length >= favoriteLimit) return FavoriteToggle.limited;
    _places.add(place);
    notifyListeners();
    await _persist();
    await AdminLog.add(_actor(), 'إضافة مفضل: ${place.placeName}');
    return FavoriteToggle.added;
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = _uid;
    if (uid != null) await prefs.setStringList('favorites.$uid', [for (final place in _places) place.encode()]);
    await _syncRemote();
  }

  String _actor() {
    if (Firebase.apps.isEmpty) return '';
    return FirebaseAuth.instance.currentUser?.email ?? '';
  }

  Future<void> _syncRemote() async {
    if (Firebase.apps.isEmpty) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.emailVerified) return;
    try {
      await FirebaseFirestore.instance.collection('userFavorites').doc(user.uid).set({
        'names': [for (final place in _places) place.encode()],
        'active': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }
}
