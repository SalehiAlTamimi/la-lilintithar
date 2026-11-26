import 'package:shared_preferences/shared_preferences.dart';

/// Two new accounts on this device, then the next one waits until 24 hours
/// have passed since the older of those two. Each device keeps its own count.
class DeviceCooldown {
  static const _key = 'signup.times.v1';
  static const _window = Duration(hours: 24);

  static Future<String?> blockReason() async {
    final recent = await _recent();
    if (recent.length >= 2) {
      return 'يمكن إنشاء حسابين فقط من هذا الجهاز كل 24 ساعة';
    }
    return null;
  }

  static Future<void> record() async {
    final prefs = await SharedPreferences.getInstance();
    final recent = await _recent();
    recent.add(DateTime.now().millisecondsSinceEpoch);
    await prefs.setStringList(_key, [for (final time in recent) '$time']);
  }

  static Future<List<int>> _recent() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    final window = _window.inMilliseconds;
    final recent = <int>[];
    for (final raw in prefs.getStringList(_key) ?? const <String>[]) {
      final time = int.tryParse(raw);
      if (time != null && now - time < window) recent.add(time);
    }
    return recent;
  }
}
