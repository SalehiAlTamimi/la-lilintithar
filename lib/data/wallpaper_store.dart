import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Personal wallpaper for the signed-in account.
/// The picture is kept in memory immediately, then written to this device.
class WallpaperStore extends ChangeNotifier {
  WallpaperStore._();

  static final instance = WallpaperStore._();

  Uint8List? bytes;
  String? _loadedFor;

  static String get _key {
    final uid = Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser?.uid;
    return 'wallpaper.${uid ?? 'local'}';
  }

  Future<void> ensureLoaded() async {
    final key = _key;
    if (_loadedFor == key) return;
    _loadedFor = key;
    bytes = await _read(key);
    notifyListeners();
  }

  Future<void> save(Uint8List next) async {
    bytes = next;
    _loadedFor = _key;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, base64Encode(next));
  }

  Future<void> clear() async {
    bytes = null;
    _loadedFor = _key;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  static Future<Uint8List?> _read(String key) async {
    final raw = (await SharedPreferences.getInstance()).getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }
}
