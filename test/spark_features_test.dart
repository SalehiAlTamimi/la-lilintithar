import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:la_lilintithar/data/maps_link.dart';
import 'package:la_lilintithar/data/short_wait.dart';
import 'package:la_lilintithar/data/wait_store.dart';
import 'package:la_lilintithar/screens/waiting_branch_screens.dart';

void main() {
  test('a wait older than two hours is stale', () {
    final now = DateTime.utc(2026, 12, 7, 12);
    expect(waitIsStale(now.subtract(const Duration(hours: 2)), now), isFalse);
    expect(waitIsStale(now.subtract(const Duration(hours: 2, minutes: 1)), now), isTrue);
    expect(waitStaleLabel, 'قد لا يكون محدثاً');
  });

  test('short-wait alerts only fire on a change into 0-5 or 5-15', () {
    expect(shortWaitBecameShort(null, '0-5 دقائق'), isFalse);
    expect(shortWaitBecameShort('', '5-15 دقيقة'), isTrue);
    expect(shortWaitBecameShort('+30 دقيقة', '0-5 دقائق'), isTrue);
    expect(shortWaitBecameShort('0-5 دقائق', '5-15 دقيقة'), isFalse);
    expect(shortWaitBecameShort('5-15 دقيقة', '15-30 دقيقة'), isFalse);
    expect(isShortWait('15-30 دقيقة'), isFalse);
  });

  test('map search uses Apple on iOS and Google elsewhere, with no coordinates', () {
    final ios = mapsSearchUri(platform: TargetPlatform.iOS, placeName: 'النهدي', neighborhood: 'شمال الرياض');
    expect(ios.scheme, 'https');
    expect(ios.host, 'maps.apple.com');
    expect(ios.queryParameters['q'], 'النهدي شمال الرياض الرياض');

    final android = mapsSearchUri(platform: TargetPlatform.android, placeName: 'الجوازات', neighborhood: '');
    expect(android.host, 'www.google.com');
    expect(android.path, '/maps/search/');
    expect(android.queryParameters['api'], '1');
    expect(android.queryParameters['query'], 'الجوازات الرياض');
    expect(android.queryParameters.containsKey('ll'), isFalse);
  });

  test('search reaches pharmacies and banks, not only restaurants', () {
    final civic = searchPlaces('النهدي');
    expect(civic.hits, isNotEmpty);
    expect(civic.hits.every((hit) => hit.wait.category == 'صيدليات وخدمات حكومية'), isTrue);
    expect(civic.hits.map((hit) => hit.wait.neighborhood), contains('شمال الرياض'));

    final bank = searchPlaces('مصرف الراجحي');
    expect(bank.hits.any((hit) => hit.wait.category == 'مصارف وبنوك'), isTrue);

    final cafe = searchPlaces('ستاربكس');
    expect(cafe.hits.any((hit) => hit.wait.category == 'مقاهي'), isTrue);

    expect(searchPlaces('   ').hits, isEmpty);
  });
}
