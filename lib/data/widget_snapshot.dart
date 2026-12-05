import 'dart:convert';

import 'favorite_store.dart';
import 'wait_store.dart';
import 'wait_place.dart';

/// Custom scheme the home-screen widgets use to open the app.
const widgetUrlScheme = 'lalilintithar';

/// Shared-preferences / App Group key for the widget snapshot JSON.
const widgetSnapshotKey = 'favorites_snapshot';

/// App Group shared by the iOS app and the widget extension.
const widgetAppGroupId = 'group.com.lalilintithar.app';

/// iOS WidgetKit kind. Must match `FavoritesWidget` in the extension.
const widgetIosKind = 'FavoritesWidget';

/// Android `AppWidgetProvider` class name.
const widgetAndroidProvider = 'FavoritesWidgetProvider';

/// Builds the JSON the native widgets render. The widget never reads Firestore.
String buildFavoritesWidgetPayload({
  required bool signedIn,
  required List<FavoritePlace> places,
  required Map<String, WaitReport?> reports,
  DateTime? now,
}) {
  final moment = now ?? DateTime.now();
  final shown = signedIn ? places : const <FavoritePlace>[];
  final state = !signedIn ? 'signedOut' : (shown.isEmpty ? 'empty' : 'ready');
  return jsonEncode({
    'state': state,
    'refreshedAt': moment.millisecondsSinceEpoch,
    'places': [
      for (final place in shown)
        {
          'id': place.wait.id,
          'title': place.neighborhood.isEmpty ? place.placeName : '${place.placeName} · ${place.neighborhood}',
          'waitLabel': reports[place.key]?.waitLabel ?? '',
          'updatedAt': reports[place.key]?.updatedAt.millisecondsSinceEpoch,
        },
    ],
  });
}

/// Place encoded in a widget tap, or null when the tap only opens the app.
WaitPlace? waitPlaceFromWidgetUri(Uri? uri) {
  if (uri == null) return null;
  if (uri.scheme.toLowerCase() != widgetUrlScheme) return null;
  if (uri.host.toLowerCase() != 'place') return null;
  final id = uri.queryParameters['id'];
  if (id == null || id.isEmpty) return null;
  return WaitPlace.tryFromId(id);
}
