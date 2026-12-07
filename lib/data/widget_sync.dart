import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';

import 'favorite_store.dart';
import 'local_alerts.dart';
import 'wait_store.dart';
import 'week_plan_store.dart';
import 'widget_nav.dart';
import 'widget_snapshot.dart';

/// Writes favorites and their latest waits into the storage the widgets read.
class WidgetSync {
  static var _started = false;
  static var _ticket = 0;
  static Timer? _debounce;
  static final List<Object> _kept = [];
  static final Map<String, StreamSubscription<WaitReport?>> _subs = {};
  static final Map<String, WaitReport?> _reports = {};

  /// Bumps when a favorite's wait changes, so the in-app list can read [reportFor]
  /// instead of opening a second Firestore listener.
  static final revision = ValueNotifier<int>(0);

  static WaitReport? reportFor(String key) => _reports[key];

  static bool get _signedIn => Firebase.apps.isNotEmpty && FirebaseAuth.instance.currentUser != null;

  static Future<void> start() async {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(_WidgetLifecycle());
    FavoriteStore.instance.addListener(_onFavorites);
    _listenForAuth();
    _listenForClicks();
    try {
      await HomeWidget.setAppGroupId(widgetAppGroupId);
    } catch (_) {}
    if (FavoriteStore.instance.ready) _onFavorites();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_readInitialLaunch());
    });
    await _readInitialLaunch();
  }

  static Future<void> onResume() async {
    await LocalNotes.markForeground();
    await PlanReminder.instance.reschedule();
    if (!FavoriteStore.instance.ready) return;
    await FavoriteStore.instance.reload();
  }

  static void _listenForAuth() {
    if (Firebase.apps.isEmpty) return;
    var skipCurrent = true;
    _kept.add(FirebaseAuth.instance.authStateChanges().listen((_) {
      if (skipCurrent) {
        skipCurrent = false;
        return;
      }
      unawaited(_onAccount());
    }));
  }

  static Future<void> _onAccount() async {
    await FavoriteStore.instance.ensureLoaded();
    await WeekPlanStore.instance.ensureLoaded();
    await ShortWaitAlerts.instance.reloadForAuth();
    await PlanReminder.instance.reloadForAuth();
  }

  static void _listenForClicks() {
    try {
      _kept.add(HomeWidget.widgetClicked.listen(WidgetNav.handle, onError: (Object _) {}));
    } catch (_) {}
  }

  static Future<void> _readInitialLaunch() async {
    try {
      WidgetNav.handle(await HomeWidget.initiallyLaunchedFromHomeWidget());
    } catch (_) {}
  }

  static void _onFavorites() {
    if (!FavoriteStore.instance.ready) return;
    _bindWaits();
    _schedulePublish();
  }

  static void _bindWaits() {
    for (final sub in _subs.values) {
      sub.cancel();
    }
    _subs.clear();
    if (!_signedIn || !WaitStore.ready) {
      _reports.clear();
      return;
    }
    final places = FavoriteStore.instance.places;
    final live = {for (final place in places) place.key};
    _reports.removeWhere((key, _) => !live.contains(key));
    for (final place in places) {
      _subs[place.key] = WaitStore.watch(place.wait).listen((report) {
        _reports[place.key] = report;
        revision.value++;
        _schedulePublish();
        unawaited(ShortWaitAlerts.instance.consider(place, report?.waitLabel));
      }, onError: (Object _, StackTrace _) {});
    }
  }

  static void _schedulePublish() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () {
      unawaited(_publish());
    });
  }

  static Future<void> _publish() async {
    final ticket = ++_ticket;
    final payload = buildFavoritesWidgetPayload(
      signedIn: _signedIn,
      places: FavoriteStore.instance.places,
      reports: _reports,
    );
    if (ticket != _ticket) return;
    try {
      await HomeWidget.saveWidgetData<String>(widgetSnapshotKey, payload);
      if (ticket != _ticket) return;
      await HomeWidget.updateWidget(
        name: widgetAndroidProvider,
        androidName: widgetAndroidProvider,
        qualifiedAndroidName: 'com.lalilintithar.app.$widgetAndroidProvider',
        iOSName: widgetIosKind,
      );
    } catch (_) {}
  }
}

class _WidgetLifecycle extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(WidgetSync.onResume());
    }
  }
}
