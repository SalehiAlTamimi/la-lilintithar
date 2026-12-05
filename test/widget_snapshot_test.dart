import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:la_lilintithar/data/favorite_store.dart';
import 'package:la_lilintithar/data/wait_place.dart';
import 'package:la_lilintithar/data/wait_store.dart';
import 'package:la_lilintithar/data/widget_snapshot.dart';

void main() {
  const place = WaitPlace(
    category: 'مقاهي',
    district: 'شمال الرياض',
    neighborhood: 'الياسمين',
    placeName: 'بارنز',
  );

  test('place ids round-trip, including a bar in the name', () {
    expect(WaitPlace.tryFromId(place.id)?.placeName, 'بارنز');
    expect(WaitPlace.tryFromId(place.id)?.neighborhood, 'الياسمين');
    const piped = WaitPlace(category: 'a', district: 'b', neighborhood: 'c', placeName: 'n|ame');
    expect(WaitPlace.tryFromId(piped.id)?.placeName, 'n|ame');
    expect(WaitPlace.tryFromId(''), isNull);
    expect(WaitPlace.tryFromId('@@@'), isNull);
  });

  test('widget links decode only a place tap', () {
    final uri = Uri.parse('lalilintithar://place?homeWidget=1&id=${place.id}');
    final decoded = waitPlaceFromWidgetUri(uri);
    expect(decoded?.category, place.category);
    expect(decoded?.district, place.district);
    expect(waitPlaceFromWidgetUri(Uri.parse('lalilintithar://open?homeWidget=1')), isNull);
    expect(waitPlaceFromWidgetUri(Uri.parse('https://example.com')), isNull);
    expect(waitPlaceFromWidgetUri(null), isNull);
  });

  test('snapshot json covers signed-out, empty, and a wait', () {
    final favorite = FavoritePlace(
      category: place.category,
      district: place.district,
      neighborhood: place.neighborhood,
      placeName: place.placeName,
    );
    final signedOut = jsonDecode(buildFavoritesWidgetPayload(
      signedIn: false,
      places: [favorite],
      reports: {},
      now: DateTime.utc(2026, 12, 5, 3, 20),
    )) as Map<String, dynamic>;
    expect(signedOut['state'], 'signedOut');
    expect(signedOut['places'], isEmpty);
    expect(signedOut['refreshedAt'], DateTime.utc(2026, 12, 5, 3, 20).millisecondsSinceEpoch);

    final empty = jsonDecode(buildFavoritesWidgetPayload(
      signedIn: true,
      places: const [],
      reports: {},
    )) as Map<String, dynamic>;
    expect(empty['state'], 'empty');

    final ready = jsonDecode(buildFavoritesWidgetPayload(
      signedIn: true,
      places: [favorite],
      reports: {
        favorite.key: WaitReport(
          waitLabel: '5-15 دقيقة',
          username: 'sara',
          uid: 'u1',
          updatedAt: DateTime.utc(2026, 12, 5, 3),
        ),
      },
      now: DateTime.utc(2026, 12, 5, 3, 20),
    )) as Map<String, dynamic>;
    expect(ready['state'], 'ready');
    final row = (ready['places'] as List).single as Map<String, dynamic>;
    expect(row['title'], 'بارنز · الياسمين');
    expect(row['waitLabel'], '5-15 دقيقة');
    expect(row['id'], place.id);
    expect(row['updatedAt'], DateTime.utc(2026, 12, 5, 3).millisecondsSinceEpoch);
  });
}
