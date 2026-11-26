import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'favorite_store.dart';

const weekDays = ['السبت', 'الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة'];

class WeekPlanStore extends ChangeNotifier {
  WeekPlanStore._();

  static final instance = WeekPlanStore._();

  final Map<String, FavoritePlace> _slots = {};
  String? _bound;

  FavoritePlace? read(String day, String slot) => _slots['$day|$slot'];

  Future<void> ensureLoaded() async {
    final uid = _uid ?? 'local';
    if (uid == _bound) return;
    _bound = uid;
    _slots.clear();
    final raw = (await SharedPreferences.getInstance()).getString('weekplan.$uid');
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        decoded.forEach((key, value) {
          if (key is String && value is String && value.isNotEmpty) _slots[key] = FavoritePlace.decode(value);
        });
      }
    }
    notifyListeners();
  }

  /// Returns a short refusal when the same place is already on the other period of this day.
  Future<String?> assign(String day, String slot, FavoritePlace place) async {
    await ensureLoaded();
    final other = slot == 'day' ? 'night' : 'day';
    final taken = _slots['$day|$other'];
    if (taken != null && taken.key == place.key) return 'هذا الاسم موجود في الفترة الثانية من نفس اليوم';
    _slots['$day|$slot'] = place;
    notifyListeners();
    await _save();
    return null;
  }

  Future<void> clear(String day, String slot) async {
    await ensureLoaded();
    _slots.remove('$day|$slot');
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    final uid = _uid ?? 'local';
    await (await SharedPreferences.getInstance()).setString(
      'weekplan.$uid',
      jsonEncode({for (final entry in _slots.entries) entry.key: entry.value.encode()}),
    );
  }

  String? get _uid {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser?.uid;
  }
}
