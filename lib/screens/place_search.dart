part of 'waiting_branch_screens.dart';

/// One place the search box can open. The fields match the wait the lists post.
class IndexedPlace {
  const IndexedPlace({
    required this.category,
    required this.district,
    required this.neighborhood,
    required this.name,
  });

  final String category;
  final String district;
  final String neighborhood;
  final String name;

  WaitPlace get wait => WaitPlace(
        category: category,
        district: district,
        neighborhood: neighborhood,
        placeName: name,
      );

  String get subtitle {
    return [category, district, neighborhood].where((part) => part.trim().isNotEmpty).join(' · ');
  }
}

class PlaceSearchResult {
  const PlaceSearchResult(this.hits, {required this.truncated});

  final List<IndexedPlace> hits;
  final bool truncated;
}

List<IndexedPlace>? _placeIndex;

/// Client-side search over the lists already in the app. No Firestore reads.
PlaceSearchResult searchPlaces(String raw) {
  final query = raw.trim().toLowerCase();
  if (query.isEmpty) return const PlaceSearchResult([], truncated: false);
  final all = _placeIndex ??= _buildPlaceIndex();
  final hits = <IndexedPlace>[];
  for (final place in all) {
    if (place.name.toLowerCase().contains(query)) hits.add(place);
  }
  hits.sort((a, b) {
    final rank = _searchRank(a.name, query).compareTo(_searchRank(b.name, query));
    if (rank != 0) return rank;
    return a.name.compareTo(b.name);
  });
  const limit = 40;
  return PlaceSearchResult(hits.take(limit).toList(), truncated: hits.length > limit);
}

int _searchRank(String name, String query) {
  final folded = name.toLowerCase();
  if (folded == query) return 0;
  if (folded.startsWith(query)) return 1;
  return 2;
}

bool _placeLineOpens(String line) {
  final trimmed = line.trim();
  if (trimmed.isEmpty) return false;
  if (trimmed.endsWith(':')) return false;
  if (trimmed.startsWith('ملاحظة') || trimmed.startsWith('بقضية') || trimmed.startsWith('غسل التقليدي')) return false;
  return true;
}

List<IndexedPlace> _buildPlaceIndex() {
  final hits = <IndexedPlace>[];
  final seen = <String>{};

  void add(String category, String district, String neighborhood, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final key = '$category|$district|$neighborhood|$trimmed';
    if (!seen.add(key)) return;
    hits.add(IndexedPlace(category: category, district: district, neighborhood: neighborhood, name: trimmed));
  }

  const areas = [_northArea, _westArea, _eastArea, _southArea, _centralArea];
  for (final area in areas) {
    for (final neighborhood in area.names) {
      for (final entry in _copiedEntries(area.slug, neighborhood, 'restaurants')) {
        add('مطاعم', area.direction, neighborhood, entry.title);
      }
      for (final entry in _copiedEntries(area.slug, neighborhood, 'cafes')) {
        add('مقاهي', area.direction, neighborhood, entry.title);
      }
      final truck = _copiedTruck(area.slug, neighborhood);
      if (truck != null) {
        for (final entry in [...truck.registered, ...truck.previous, ...truck.seasonal, ...truck.gatherings]) {
          add('فود تركس', area.direction, neighborhood, entry.title);
        }
      }
    }
  }

  void addFast(List<FastestEntry> entries, String category) {
    for (final entry in entries) {
      for (final area in entry.areas) {
        add(category, area.direction, area.neighborhood, entry.name);
      }
    }
  }

  addFast(fastestRestaurants, 'مطاعم');
  addFast(fastestCafes, 'مقاهي');
  addFast(fastestTrucks, 'فود تركس');

  for (final place in northBoardPlaces) {
    add(place.category, 'شمال الرياض', place.neighborhood, place.name);
  }

  for (final label in bankHubLabels) {
    final placeName = label.replaceAll('\n', ' ');
    final pages = snapshotBankPages[bankStorageKey(placeName)] ?? const <SnapshotColumns>[];
    for (final page in pages) {
      for (final line in [...page.right, ...page.left]) {
        if (_placeLineOpens(line)) add('مصارف وبنوك', '', line, placeName);
      }
    }
  }

  for (final entry in snapshotBarbers.entries) {
    for (final line in [...entry.value.right, ...entry.value.left]) {
      if (_placeLineOpens(line)) add('حلاقين', '', entry.key, line);
    }
  }

  for (final entry in snapshotWashPages.entries) {
    for (final page in entry.value) {
      for (final line in [...page.right, ...page.left]) {
        if (_placeLineOpens(line)) add('مغاسل السيارات', '', entry.key, line);
      }
    }
  }

  for (final company in telecomCompanies) {
    for (final neighborhood in telecomNeighborhoods) {
      add('خدمات الإتصال', '', neighborhood, company);
    }
  }

  for (final name in civicServices) {
    for (final direction in riyadhDirections) {
      add(civicCategory, '', direction, name);
    }
  }

  return hits;
}

class _PlaceSearchResults extends StatelessWidget {
  const _PlaceSearchResults({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    final result = searchPlaces(query);
    if (result.hits.isEmpty) {
      return const Center(child: Text('لا توجد نتائج', style: TextStyle(fontSize: 14)));
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        for (final hit in result.hits)
          InkWell(
            onTap: () => openWait(context, hit.wait),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(hit.name, textAlign: TextAlign.right, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(hit.subtitle, textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, color: Color(0xFF6B6B6B))),
                ],
              ),
            ),
          ),
        if (result.truncated)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('اكتب أكثر لتضييق النتائج', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Color(0xFF8A8A8A))),
          ),
      ],
    );
  }
}
