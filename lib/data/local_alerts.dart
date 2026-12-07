import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:workmanager/workmanager.dart';

import '../firebase_options.dart';
import 'favorite_store.dart';
import 'short_wait.dart';
import 'week_plan_store.dart';

const _channelId = 'la_waits';
const _morningHour = 8;
const _eveningHour = 19;
const _planBaseId = 7200;
const _foregroundGap = Duration(minutes: 10);
const _backgroundGap = Duration(minutes: 12);

final _plugin = FlutterLocalNotificationsPlugin();
tz.Location? _riyadh;
var _pluginReady = false;
var _zonesReady = false;
var _workReady = false;

NotificationDetails get _details => const NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        'تنبيهات الانتظار',
        channelDescription: 'تذكير الخطة وتنبيه قصر الانتظار',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true, presentBadge: false),
    );

/// Local notifications only. Nothing here calls a paid API or Cloud Functions.
class LocalNotes {
  static Future<void> start() async {
    await init();
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await Workmanager().initialize(shortWaitDispatcher);
        _workReady = true;
      } catch (_) {}
    }
    WeekPlanStore.instance.addListener(() {
      unawaited(PlanReminder.instance.reschedule());
    });
    await WeekPlanStore.instance.ensureLoaded();
    await PlanReminder.instance.load();
    await ShortWaitAlerts.instance.load();
    await PlanReminder.instance.reschedule();
    await ShortWaitAlerts.instance.syncBackground();
  }

  static Future<void> init() async {
    if (!_zonesReady) {
      tzdata.initializeTimeZones();
      _riyadh = tz.getLocation('Asia/Riyadh');
      _zonesReady = true;
    }
    if (_pluginReady) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    try {
      await _plugin.initialize(settings: settings);
      _pluginReady = true;
    } catch (_) {}
  }

  /// Asks only when the user turns a reminder on. Null or true counts as allowed
  /// (Android before 13 returns null because the permission does not exist).
  static Future<bool> ensurePermission() async {
    await init();
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        final allowed = await android?.requestNotificationsPermission();
        return allowed != false;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
        final allowed = await ios?.requestPermissions(alert: true, badge: false, sound: true);
        return allowed == true;
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  static Future<void> showShort(FavoritePlace place, String label) async {
    await init();
    if (!_pluginReady) return;
    final where = place.neighborhood.isEmpty ? place.placeName : '${place.placeName} · ${place.neighborhood}';
    try {
      await _plugin.show(
        id: 8000 + (place.key.hashCode & 0x3ff),
        title: 'الانتظار قصير',
        body: '$where: $label',
        notificationDetails: _details,
      );
    } catch (_) {}
  }

  static DateTime? _marked;

  static Future<void> markForeground() async {
    final now = DateTime.now();
    if (_marked != null && now.difference(_marked!) < const Duration(minutes: 1)) return;
    _marked = now;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('shortwait.foregroundAt', now.millisecondsSinceEpoch);
  }
}

/// Morning 8:00 and evening 7:00 in Asia/Riyadh, for each planned slot in the next week.
class PlanReminder extends ChangeNotifier {
  PlanReminder._();

  static final instance = PlanReminder._();

  var _enabled = false;
  String? _bound;
  Future<void>? _loading;
  Future<void> _rescheduleQueue = Future.value();

  bool get enabled => _enabled;

  String? get _uid {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser?.uid;
  }

  Future<void> load() {
    final uid = _uid ?? 'local';
    if (_bound == uid) return Future.value();
    final pending = _loading;
    if (pending != null) return pending;
    _loading = _read(uid);
    return _loading!;
  }

  Future<void> _read(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if ((_uid ?? 'local') != uid) return;
      _enabled = prefs.getBool('weekplan.remind.$uid') ?? false;
      _bound = uid;
      notifyListeners();
    } finally {
      _loading = null;
    }
  }

  Future<void> reloadForAuth() async {
    _bound = null;
    await load();
    await reschedule();
  }

  /// Null when the toggle stuck. Otherwise an Arabic reason it stayed off.
  Future<String?> setEnabled(bool value) async {
    await load();
    if (value) {
      final allowed = await LocalNotes.ensurePermission();
      if (!allowed) {
        _enabled = false;
        await _save();
        notifyListeners();
        return 'فعّل الإشعارات من إعدادات الجهاز ليصلك التذكير';
      }
    }
    _enabled = value;
    await _save();
    notifyListeners();
    await reschedule();
    return null;
  }

  Future<void> _save() async {
    final uid = _bound ?? _uid ?? 'local';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('weekplan.remind.$uid', _enabled);
  }

  Future<void> reschedule() {
    _rescheduleQueue = _rescheduleQueue.then((_) => _reschedule());
    return _rescheduleQueue;
  }

  Future<void> _reschedule() async {
    await LocalNotes.init();
    await load();
    await WeekPlanStore.instance.ensureLoaded();
    for (var id = 0; id < 14; id++) {
      try {
        await _plugin.cancel(id: _planBaseId + id);
      } catch (_) {}
    }
    if (!_enabled || !_pluginReady || _riyadh == null) return;
    final zone = _riyadh!;
    final now = tz.TZDateTime.now(zone);
    for (var offset = 0; offset < 7; offset++) {
      final day = now.add(Duration(days: offset));
      final name = _arabicDay(day.weekday);
      await _scheduleSlot(zone, now, day, name, 'day', _morningHour, _planBaseId + offset * 2);
      await _scheduleSlot(zone, now, day, name, 'night', _eveningHour, _planBaseId + offset * 2 + 1);
    }
  }

  Future<void> _scheduleSlot(
    tz.Location zone,
    tz.TZDateTime now,
    DateTime day,
    String dayName,
    String slot,
    int hour,
    int id,
  ) async {
    final place = WeekPlanStore.instance.read(dayName, slot);
    if (place == null) return;
    final when = tz.TZDateTime(zone, day.year, day.month, day.day, hour);
    if (!when.isAfter(now)) return;
    final where = place.neighborhood.isEmpty ? place.placeName : '${place.placeName} · ${place.neighborhood}';
    final period = slot == 'day' ? 'الصباح' : 'الليل';
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: 'تذكير خطتك',
        body: '$where — $period',
        scheduledDate: when,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {}
  }
}

String _arabicDay(int weekday) {
  return switch (weekday) {
    DateTime.saturday => 'السبت',
    DateTime.sunday => 'الأحد',
    DateTime.monday => 'الاثنين',
    DateTime.tuesday => 'الثلاثاء',
    DateTime.wednesday => 'الأربعاء',
    DateTime.thursday => 'الخميس',
    DateTime.friday => 'الجمعة',
    _ => '',
  };
}

/// Per-favorite "notify me when the wait becomes short". Best-effort and local.
class ShortWaitAlerts extends ChangeNotifier {
  ShortWaitAlerts._();

  static final instance = ShortWaitAlerts._();

  final Set<String> _armed = {};
  final Map<String, String> _seen = {};
  String? _bound;
  Future<void>? _loading;
  Future<void> _queue = Future.value();

  bool armed(FavoritePlace place) => _armed.contains(place.key);

  String? get _uid {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser?.uid;
  }

  Future<void> load() {
    final uid = _uid ?? 'local';
    if (_bound == uid) return Future.value();
    final pending = _loading;
    if (pending != null) return pending;
    _loading = _read(uid);
    return _loading!;
  }

  Future<void> _read(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if ((_uid ?? 'local') != uid) return;
      _armed
        ..clear()
        ..addAll(prefs.getStringList('shortwait.$uid') ?? const []);
      _seen
        ..clear()
        ..addAll(_decodeSeen(prefs.getString('shortwait.seen.$uid')));
      _bound = uid;
      notifyListeners();
    } finally {
      _loading = null;
    }
  }

  Future<void> reloadForAuth() async {
    _bound = null;
    await load();
    await syncBackground();
  }

  /// [currentLabel] is the wait already on screen. Passing it keeps an already-short
  /// wait from notifying the moment the toggle turns on.
  Future<String?> toggle(FavoritePlace place, {String? currentLabel}) async {
    await load();
    if (_armed.contains(place.key)) {
      _armed.remove(place.key);
      await _saveArmed();
      notifyListeners();
      await syncBackground();
      return null;
    }
    final allowed = await LocalNotes.ensurePermission();
    if (!allowed) return 'فعّل الإشعارات من إعدادات الجهاز ليصلك التنبيه';
    _armed.add(place.key);
    if (currentLabel != null) {
      _seen[place.key] = currentLabel;
      await _saveSeen();
    }
    await _saveArmed();
    notifyListeners();
    await syncBackground();
    return null;
  }

  Future<void> consider(FavoritePlace place, String? next) {
    final label = next ?? '';
    _queue = _queue.then((_) => _consider(place, label));
    return _queue;
  }

  Future<void> _consider(FavoritePlace place, String next) async {
    await load();
    await LocalNotes.markForeground();
    final had = _seen.containsKey(place.key);
    final previous = _seen[place.key];
    if (had && previous == next) return;
    _seen[place.key] = next;
    await _saveSeen();
    if (!had || !_armed.contains(place.key)) return;
    if (shortWaitBecameShort(previous, next)) {
      await LocalNotes.showShort(place, next);
    }
  }

  Future<void> syncBackground() async {
    if (defaultTargetPlatform != TargetPlatform.android || !_workReady) return;
    try {
      if (_armed.isEmpty) {
        await Workmanager().cancelByUniqueName('short-wait');
        return;
      }
      await Workmanager().registerPeriodicTask(
        'short-wait',
        'short-wait',
        frequency: const Duration(minutes: 15),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
        constraints: Constraints(networkType: NetworkType.connected),
      );
    } catch (_) {}
  }

  Future<void> _saveArmed() async {
    final uid = _bound ?? _uid ?? 'local';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('shortwait.$uid', _armed.toList());
  }

  Future<void> _saveSeen() async {
    final uid = _bound ?? _uid ?? 'local';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('shortwait.seen.$uid', jsonEncode(_seen));
  }
}

Map<String, String> _decodeSeen(String? raw) {
  if (raw == null || raw.isEmpty) return {};
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return {};
    return {for (final entry in decoded.entries) if (entry.key is String && entry.value is String) entry.key as String: entry.value as String};
  } catch (_) {
    return {};
  }
}

/// Android-only periodic check. Reads at most the armed favorites, and skips
/// when the app itself checked recently.
@pragma('vm:entry-point')
void shortWaitDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      await _checkShortWaitsInBackground();
    } catch (_) {}
    return true;
  });
}

Future<void> _checkShortWaitsInBackground() async {
  final prefs = await SharedPreferences.getInstance();
  final now = DateTime.now().millisecondsSinceEpoch;
  final foregroundAt = prefs.getInt('shortwait.foregroundAt') ?? 0;
  if (now - foregroundAt < _foregroundGap.inMilliseconds) return;
  final checkedAt = prefs.getInt('shortwait.checkedAt') ?? 0;
  if (now - checkedAt < _backgroundGap.inMilliseconds) return;
  if (!DefaultFirebaseOptions.configured) return;
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  }
  var user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    try {
      user = await FirebaseAuth.instance.authStateChanges().first.timeout(const Duration(seconds: 4));
    } catch (_) {
      user = FirebaseAuth.instance.currentUser;
    }
  }
  if (user == null) return;
  final armed = prefs.getStringList('shortwait.${user.uid}') ?? const <String>[];
  if (armed.isEmpty) return;
  await prefs.setInt('shortwait.checkedAt', now);
  final names = prefs.getStringList('favorites.${user.uid}') ?? const <String>[];
  final places = names.map(FavoritePlace.decode).where((place) => armed.contains(place.key)).toList();
  if (places.isEmpty) return;
  final seen = _decodeSeen(prefs.getString('shortwait.seen.${user.uid}'));
  var changed = false;
  await LocalNotes.init();
  for (final place in places) {
    final snap = await FirebaseFirestore.instance.collection('placeWaits').doc(place.wait.id).get();
    final label = snap.data()?['waitLabel'] as String? ?? '';
    final had = seen.containsKey(place.key);
    final previous = seen[place.key];
    if (!had || previous != label) {
      seen[place.key] = label;
      changed = true;
    }
    if (had && shortWaitBecameShort(previous, label)) {
      await LocalNotes.showShort(place, label);
    }
  }
  if (changed) {
    await prefs.setString('shortwait.seen.${user.uid}', jsonEncode(seen));
  }
}
