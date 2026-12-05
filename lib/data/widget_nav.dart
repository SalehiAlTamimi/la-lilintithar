import 'package:material_ui/material_ui.dart';

import 'auth_service.dart';
import 'wait_place.dart';
import 'widget_snapshot.dart';
import '../routes.dart';

/// Opens the place a home-screen widget was tapped on.
class WidgetNav {
  static final navigatorKey = GlobalKey<NavigatorState>();

  static var splashHolding = true;
  static WaitPlace? _pending;
  static String? _recent;
  static DateTime? _recentAt;

  static void handle(Uri? uri) {
    if (uri == null || uri.scheme.toLowerCase() != widgetUrlScheme) return;
    final stamp = uri.toString();
    final now = DateTime.now();
    if (_recent == stamp && _recentAt != null && now.difference(_recentAt!) < const Duration(seconds: 2)) {
      return;
    }
    _recent = stamp;
    _recentAt = now;
    final place = waitPlaceFromWidgetUri(uri);
    if (place == null) return;
    if (splashHolding) {
      _pending = place;
      return;
    }
    _open(place);
  }

  /// Same hand-off the splash used before, plus a waiting place when the widget asked for one.
  static void finishSplash(BuildContext context, String next) {
    final place = _pending;
    _pending = null;
    splashHolding = false;
    final navigator = Navigator.of(context);
    navigator.pushReplacementNamed(next);
    if (place != null && next == AppRoutes.home) {
      navigator.pushNamed(AppRoutes.wait, arguments: place);
    }
  }

  static void _open(WaitPlace place) {
    final navigator = navigatorKey.currentState;
    if (navigator == null) {
      _pending = place;
      splashHolding = true;
      return;
    }
    if (AuthService.ready && !AuthService.canEnter) return;
    navigator.pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
    navigator.pushNamed(AppRoutes.wait, arguments: place);
  }
}
