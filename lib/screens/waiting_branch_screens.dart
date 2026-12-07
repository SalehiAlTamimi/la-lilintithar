import 'package:material_ui/material_ui.dart';

import '../data/catalog.dart';
import '../data/fastest_branch_data.dart';
import '../data/fastest_trucks.dart';
import '../data/favorite_store.dart';
import '../data/north_board_places.dart';
import '../data/snapshot_lists.dart';
import '../data/wait_place.dart';
import '../routes.dart';
import '../ui/flow_scaffold.dart';
import '../ui/personal_deck.dart';
import '../ui/place_star.dart';

part 'north_food_truck_screens.dart';
part 'north_cafe_screens.dart';
part 'copied_area_lists.dart';
part 'place_search.dart';

/// iPhone 16 & 17 Pro - 4. Home "تحديثات الانتظار" navigates here.
class WaitingUpdatesScreen extends StatefulWidget {
  const WaitingUpdatesScreen({super.key});

  @override
  State<WaitingUpdatesScreen> createState() => _WaitingUpdatesScreenState();
}

class _WaitingUpdatesScreenState extends State<WaitingUpdatesScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    FavoriteStore.instance.ensureLoaded();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            height: double.infinity,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 36, 28, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'الانتظار',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'وش رايق له اليوم؟',
                          textAlign: TextAlign.right,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 12),
                      _TextBack(onTap: () => popToHome(context)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _search,
                    onChanged: (value) => setState(() => _query = value.trim()),
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 14),
                    decoration: const InputDecoration(
                      hintText: 'ابحث بالاسم',
                      filled: true,
                      fillColor: Color(0xFFD9D9D9),
                      isDense: true,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_query.isNotEmpty)
                    Expanded(child: _PlaceSearchResults(query: _query))
                  else ...[
                  _WideGreen(
                    label: 'مطاعم , مقاهي , فود تركس',
                    onTap: () => Navigator.pushNamed(context, AppRoutes.waitingAreas),
                  ),
                  const SizedBox(height: 12),
                  _WideGreen(
                    label: 'ميزه اسرع فرع',
                    onTap: () => Navigator.pushNamed(context, AppRoutes.fastestHub),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '( لا يشمل الطلبات الخارجية مطاعم ومقاهي)',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 14),
                  const Align(
                    alignment: Alignment.centerRight,
                    child: Text('اخرى:', style: TextStyle(fontSize: 14)),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: _SmallChip(
                      label: 'حلاقين (رجالي)',
                      onTap: () => Navigator.pushNamed(context, AppRoutes.barberHub),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: _SmallChip(
                      label: 'مصارف وبنوك',
                      onTap: () => Navigator.pushNamed(context, AppRoutes.bankHub),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: _SmallChip(
                      label: 'مغاسل السيارات',
                      onTap: () => Navigator.pushNamed(context, AppRoutes.washBoard),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: _SmallChip(
                      label: 'خدمات الإتصال',
                      onTap: () => Navigator.pushNamed(context, AppRoutes.telecom),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: _SmallChip(
                      label: civicCategory,
                      onTap: () => Navigator.pushNamed(context, AppRoutes.civic),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Align(
                    alignment: Alignment.centerRight,
                    child: Text('القائمة الشخصية للمفضل:', style: TextStyle(fontSize: 13)),
                  ),
                  const SizedBox(height: 8),
                  const Expanded(child: PersonalDeck()),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// iPhone 16 & 17 Pro - 5. The restaurants button on frame 4 navigates here.
class WaitingAreasScreen extends StatelessWidget {
  const WaitingAreasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(36, 36, 36, 24),
              child: Column(
                children: [
                  const Text(
                    'الانتظار',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: Text(
                          'ابحث الفروع اللي في الحي اللي لمه',
                          textAlign: TextAlign.right,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.35),
                        ),
                      ),
                      const SizedBox(width: 12),
                      _TextBack(onTap: () => Navigator.pop(context)),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _WideGreen(
                    label: 'شمال الرياض',
                    onTap: () => Navigator.pushNamed(context, AppRoutes.waitingNorth),
                  ),
                  const SizedBox(height: 14),
                  _WideGreen(
                    label: 'غرب الرياض',
                    onTap: () => Navigator.pushNamed(context, AppRoutes.waitingWest),
                  ),
                  const SizedBox(height: 14),
                  _WideGreen(
                    label: 'وسط الرياض',
                    onTap: () => Navigator.pushNamed(context, AppRoutes.waitingCentral),
                  ),
                  const SizedBox(height: 14),
                  _WideGreen(
                    label: 'شرق الرياض',
                    onTap: () => Navigator.pushNamed(context, AppRoutes.waitingEast),
                  ),
                  const SizedBox(height: 14),
                  _WideGreen(
                    label: 'جنوب الرياض',
                    onTap: () => Navigator.pushNamed(context, AppRoutes.waitingSouth),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class NorthRiyadhWaitingScreen extends StatelessWidget {
  const NorthRiyadhWaitingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AreaBoard(area: _northArea);
  }
}

class WestRiyadhWaitingScreen extends StatelessWidget {
  const WestRiyadhWaitingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AreaBoard(area: _westArea);
  }
}

class CentralRiyadhWaitingScreen extends StatelessWidget {
  const CentralRiyadhWaitingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AreaBoard(area: _centralArea);
  }
}

class EastRiyadhWaitingScreen extends StatelessWidget {
  const EastRiyadhWaitingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AreaBoard(area: _eastArea);
  }
}

class SouthRiyadhWaitingScreen extends StatelessWidget {
  const SouthRiyadhWaitingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AreaBoard(area: _southArea);
  }
}

class AreaCategoryScreen extends StatelessWidget {
  const AreaCategoryScreen({super.key, required this.areaSlug, required this.neighborhood, required this.kind});

  final String areaSlug;
  final String neighborhood;
  final String kind;

  @override
  Widget build(BuildContext context) {
    final area = _areaBySlug(areaSlug);
    final board = AppRoutes.areaBoard(areaSlug);
    final restaurants = AppRoutes.areaPlace(areaSlug, neighborhood);
    final cafes = AppRoutes.areaPlace(areaSlug, neighborhood, 'cafes');
    final trucks = AppRoutes.areaPlace(areaSlug, neighborhood, 'trucks');
    return switch (kind) {
      'cafes' => _CafePage(
          neighborhood: neighborhood,
          direction: area.direction,
          boardRoute: board,
          countLine: _copiedCount(areaSlug, neighborhood, 'cafes') ?? 'مراجعة المصادر: 15 نوفمبر 2026',
          restaurantRoute: restaurants,
          truckRoute: trucks,
          entries: _copiedEntries(areaSlug, neighborhood, 'cafes'),
        ),
      'trucks' => _FoodTruckPage(
          neighborhood: neighborhood,
          direction: area.direction,
          boardRoute: board,
          registeredCount: _copiedTruck(areaSlug, neighborhood)?.registeredCount ?? '0',
          previousCount: _copiedTruck(areaSlug, neighborhood)?.previousCount ?? '0',
          seasonalCount: _copiedTruck(areaSlug, neighborhood)?.seasonalCount ?? '0',
          gatheringCount: _copiedTruck(areaSlug, neighborhood)?.gatheringCount ?? '0',
          registered: _copiedTruck(areaSlug, neighborhood)?.registered ?? const [],
          previous: _copiedTruck(areaSlug, neighborhood)?.previous ?? const [],
          seasonal: _copiedTruck(areaSlug, neighborhood)?.seasonal ?? const [],
          gatherings: _copiedTruck(areaSlug, neighborhood)?.gatherings ?? const [],
          emptyBody: _copiedTruck(areaSlug, neighborhood)?.emptyBody,
          onRestaurants: () => Navigator.pushReplacementNamed(context, restaurants),
          onCafes: () => Navigator.pushReplacementNamed(context, cafes),
        ),
      _ => _NeighborhoodList(
          neighborhood: neighborhood,
          direction: area.direction,
          boardRoute: board,
          countLine: _copiedCount(areaSlug, neighborhood, 'restaurants') ?? 'مراجعة المصادر: 15 نوفمبر 2026',
          onCafes: () => Navigator.pushReplacementNamed(context, cafes),
          onTrucks: () => Navigator.pushReplacementNamed(context, trucks),
          entries: _copiedEntries(areaSlug, neighborhood, 'restaurants'),
        ),
    };
  }
}

class _RiyadhArea {
  const _RiyadhArea({required this.slug, required this.direction, required this.names, this.knownRoutes = const {}});

  final String slug;
  final String direction;
  final List<String> names;
  final Map<String, String> knownRoutes;
}

const _northArea = _RiyadhArea(
  slug: 'north',
  direction: 'شمال الرياض',
  names: [
    'الملقا', 'الياسمين', 'النرجس', 'العارض', 'القيروان', 'حطين', 'الصحافة', 'العقيق', 'الغدير', 'الربيع',
    'النخيل', 'الرحمانية', 'المروج', 'المصيف', 'التعاون', 'الفلاح', 'الوادي', 'النفل', 'الندى', 'النزهة',
    'الملك فهد', 'الواحة', 'الملك عبدالله', 'الورود', 'المرسلات', 'المغرزات',
  ],
  knownRoutes: {
    'الياسمين': AppRoutes.waitingYasmin,
    'الملقا': AppRoutes.waitingMalqa,
    'النرجس': AppRoutes.waitingNarjis,
    'العارض': AppRoutes.waitingArid,
    'حطين': AppRoutes.waitingHittin,
    'الصحافة': AppRoutes.waitingSahafa,
    'الغدير': AppRoutes.waitingGhadeer,
    'القيروان': AppRoutes.waitingQairawan,
    'العقيق': AppRoutes.waitingAqiq,
    'الربيع': AppRoutes.waitingRabie,
  },
);

const _westArea = _RiyadhArea(
  slug: 'west',
  direction: 'غرب الرياض',
  names: [
    'لبن', 'المهدية', 'ظهرة لبن', 'عرقة', 'السفارات', 'المعذر', 'أم الحمام الشرقي', 'المعذر الشمالي', 'أم الحمام الغربي', 'الرحمانية',
    'الهدا', 'السويدي', 'الرائد', 'السويدي الغربي', 'شبرا', 'سلطانة', 'العريجاء', 'العريجاء الوسطى', 'العريجاء الغربية', 'طويق',
    'البديعة', 'ديراب', 'ظهرة البديعة', 'نمار', 'الحزم', 'السليمانية',
  ],
);

const _eastArea = _RiyadhArea(
  slug: 'east',
  direction: 'شرق الرياض',
  names: [
    'المونسية', 'اليرموك', 'اشبيلية', 'الحمراء', 'غرناطة', 'الشهداء', 'الجنادرية', 'قرطبة', 'القادسية', 'الرمال',
    'الروضة', 'الملز', 'القدس', 'النهضة', 'الخليج', 'الأندلس', 'الريان', 'المنار', 'السلام', 'النسيم الشرقي',
    'النظيم', 'النسيم الغربي', 'الرماية', 'الجزيرة', 'السعادة', 'الفيحاء', 'السلي', 'المشاعل', 'النور', 'الفاروق',
  ],
);

const _southArea = _RiyadhArea(
  slug: 'south',
  direction: 'جنوب الرياض',
  names: [
    'الشفا', 'عكاظ', 'بدر', 'المروة', 'الدار البيضاء', 'المنصورة', 'الخالدية', 'المحمدية', 'الصناعية', 'المصفاة',
    'أحد', 'المصانع', 'الحائر', 'العزيزية',
  ],
);

const _centralArea = _RiyadhArea(
  slug: 'central',
  direction: 'وسط الرياض',
  names: [
    'الملك عبدالعزيز', 'المربع', 'الوزارات', 'الضباط', 'الفوطة', 'الوشام', 'النموذجية', 'الديرة', 'البطحاء', 'ثليم',
    'المرقب', 'جبرة', 'العمل', 'أم سليم', 'الصالحية', 'منفوحة', 'منفوحة الجديدة', 'غبيرة', 'عتيقة', 'اليمامة',
    'الصناعية القديمة', 'العليا', 'الفيصلية',
  ],
);

_RiyadhArea _areaBySlug(String slug) {
  return switch (slug) {
    'west' => _westArea,
    'east' => _eastArea,
    'south' => _southArea,
    'central' => _centralArea,
    _ => _northArea,
  };
}

class _AreaBoard extends StatefulWidget {
  const _AreaBoard({required this.area});

  final _RiyadhArea area;

  @override
  State<_AreaBoard> createState() => _AreaBoardState();
}

class _AreaBoardState extends State<_AreaBoard> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final start = _page * 10;
    final slice = widget.area.names.skip(start).take(10).toList();
    final right = <String>[];
    final left = <String>[];
    for (var i = 0; i < slice.length; i++) {
      (i.isEven ? right : left).add(slice[i]);
    }
    const pages = 3;
    return _DirectionBoard(
      direction: widget.area.direction,
      rightColumn: right,
      leftColumn: left,
      pageCount: pages,
      onPage: (index) => setState(() => _page = index),
      onNeighborhood: (name) {
        final known = widget.area.knownRoutes[name];
        final route = known ?? AppRoutes.areaPlace(widget.area.slug, name);
        Navigator.pushNamed(context, route);
      },
    );
  }
}

class _DirectionBoard extends StatelessWidget {
  const _DirectionBoard({
    required this.direction,
    required this.rightColumn,
    required this.leftColumn,
    this.onNeighborhood,
    this.pageCount = 3,
    this.onPage,
  });

  final String direction;
  final List<String> rightColumn;
  final List<String> leftColumn;
  final ValueChanged<String>? onNeighborhood;
  final int pageCount;
  final ValueChanged<int>? onPage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SizedBox(
                width: 402,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 72),
                  child: Column(
                    children: [
                      const Text(
                        'الانتظار',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        direction,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < pageCount; i++) ...[
                            if (i > 0) const SizedBox(width: 18),
                            _PagePill(label: '${i + 1}', onTap: onPage == null ? null : () => onPage!(i)),
                          ],
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _NeighborhoodColumn(names: rightColumn, onTap: onNeighborhood)),
                          const SizedBox(width: 12),
                          Expanded(child: _NeighborhoodColumn(names: leftColumn, onTap: onNeighborhood)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              bottom: 0,
              child: Material(
                color: kFlowGreen,
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  child: const SizedBox(
                    width: 64,
                    height: 56,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Icon(Icons.chevron_left, color: Colors.black, size: 32),
                    ),
                  ),
                ),
              ),
            ),
            const ReportDotSlot(),
          ],
        ),
      ),
    );
  }
}

/// Neighborhood detail reached from شمال الرياض → الياسمين.
class YasminRestaurantsScreen extends StatelessWidget {
  const YasminRestaurantsScreen({super.key});

  static const _places = <String>[
    'القرية النجدية',
    'ريجل برجر (REGAL Burger)',
    'بيض وجبن (Eggz & Cheez)',
    'ريشو',
    'جولي برجر',
    'ماد هاتر مجنون',
    'بانجان',
    'برج الحمام',
    'بياتو',
    'عسيب',
    'دومن',
    'كوخ الكشري',
    'تريزر (Tresor)',
    'ماء ورد',
    'ستيك هاوس',
    'مطعم الياسمين',
    'وكامي',
    'فوو',
    'دانك ساندوتش',
    'بيت المونة',
    'لاريو',
    'تاي سوي',
    'إيدو',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
              children: [
                const Text(
                  'الانتظار',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const HomeReturnChip(),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('الياسمين', textAlign: TextAlign.right, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                          Text('شمال الرياض', textAlign: TextAlign.right, style: TextStyle(fontSize: 16)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _TextBack(onTap: () => Navigator.pop(context)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _CategoryPill(
                      number: '3',
                      label: 'فود\nتركس',
                      onTap: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingYasminTrucks),
                    ),
                    _CategoryPill(
                      number: '2',
                      label: 'مقاهي',
                      onTap: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingYasminCafes),
                    ),
                    const _CategoryPill(number: '1', label: 'مطاعم'),
                  ],
                ),
                const SizedBox(height: 14),
                const Align(
                  alignment: Alignment.centerRight,
                  child: Text('المطاعم', style: TextStyle(color: kFlowGreen, fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 6),
                const Text(
                  '36 مطعمًا • مراجعة المصادر: 28 نوفمبر 2026',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Color(0xFF6B6B6B)),
                ),
                const SizedBox(height: 4),
                const Text(
                  'إضافات موثقة: 22 نوفمبر 2026',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: kFlowGreen),
                ),
                const SizedBox(height: 10),
                const _FeaturedPlace(
                  title: 'مطعم كاتم - فرع الياسمين',
                  lines: ['حي الياسمين، شارع أنس بن مالك', 'المصدر: maps.yango.com'],
                  category: 'مطاعم',
                  neighborhood: 'الياسمين',
                  district: 'شمال الرياض',
                ),
                const _FeaturedPlace(title: 'سيخة', lines: ['شارع الخيالية'], category: 'مطاعم', neighborhood: 'الياسمين', district: 'شمال الرياض'),
                const _FeaturedPlace(title: 'كانور', lines: ['شارع العليا'], category: 'مطاعم', neighborhood: 'الياسمين', district: 'شمال الرياض'),
                const _FeaturedPlace(title: 'ليفون', lines: ['شارع الخيالية'], category: 'مطاعم', neighborhood: 'الياسمين', district: 'شمال الرياض'),
                const _FeaturedPlace(title: 'سلة المنجا', lines: ['شارع الأمير عبدالله بن سعود'], category: 'مطاعم', neighborhood: 'الياسمين', district: 'شمال الرياض'),
                const _FeaturedPlace(title: 'رومي', lines: ['طريق أنس بن مالك'], category: 'مطاعم', neighborhood: 'الياسمين', district: 'شمال الرياض'),
                const _FeaturedPlace(title: 'ذا 60 باستا', lines: ['شارع الخيالية'], category: 'مطاعم', neighborhood: 'الياسمين', district: 'شمال الرياض'),
                const _FeaturedPlace(title: 'بيتزا روني', lines: ['شارع القادسية'], category: 'مطاعم', neighborhood: 'الياسمين', district: 'شمال الرياض'),
                const _FeaturedPlace(title: 'فاير جريل', lines: ['طريق أنس بن مالك'], category: 'مطاعم', neighborhood: 'الياسمين', district: 'شمال الرياض'),
                const _FeaturedPlace(title: 'أريباس', lines: ['طريق أنس بن مالك'], category: 'مطاعم', neighborhood: 'الياسمين', district: 'شمال الرياض'),
                const _FeaturedPlace(title: 'بركان الجبن', lines: ['طريق أنس بن مالك'], category: 'مطاعم', neighborhood: 'الياسمين', district: 'شمال الرياض'),
                for (final place in _places) _StarRow(label: place, neighborhood: 'الياسمين', district: 'شمال الرياض'),
                const SizedBox(height: 16),
                const Text(
                  'يحتاج تأكيد',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                const Text(
                  'أسماء من قائمتك لم تُدرج كمطاعم أو مقاهٍ: تصنيف غير واضح، أو نشاط خارج النطاق.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Color(0xFF8A8A8A), height: 1.4),
                ),
                const SizedBox(height: 10),
                const _NoteCard(label: 'اثنين واكثر'),
                const SizedBox(height: 8),
                const _NoteCard(label: 'مول الياسمين (مجموعة مطاعم وكافيهات)'),
                const SizedBox(height: 12),
                const Text(
                  'الأسماء من قائمتك؛ لا تمثل تأكيدًا للفروع أو كونها سلاسل.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Color(0xFF8A8A8A)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cafe frame above iPhone 16 & 17 Pro - 153. الياسمين → المقاهي.
class YasminCafesScreen extends StatelessWidget {
  const YasminCafesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _NeighborhoodList(
      neighborhood: 'الياسمين',
      sectionTitle: 'المقاهي',
      countLine: '19 مقهى • مراجعة المصادر: 28 نوفمبر 2026',
      disclaimer: 'عناوين منشورة؛ ليست تأكيدًا للتشغيل الحالي.',
      onRestaurants: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingYasmin),
      onTrucks: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingYasminTrucks),
      entries: [
        _Entry(
          title: 'قيراط للقهوة المختصة - Qirat',
          lines: [
            _Line('حي الياسمين، شارع القلعة'),
            _Line('المصدر: maps.yango.com', green: true),
          ],
        ),
        _Entry(
          title: 'ستاربكس - مبنى الياسمين، طريق الثمامة',
          outlineStar: true,
          lines: [
            _Line('Al Thumamah Road, Al Yasmeen District, Riyadh; RAYH3742, 13322'),
            _Line('المصدر: maps.yango.com', green: true),
          ],
        ),
        _Entry(
          title: 'ستاربكس - شارع القادسية، الياسمين',
          outlineStar: true,
          lines: [
            _Line('Al Qadisiyah Street, Al Yasmeen District, Riyadh; RAYD7461'),
            _Line('المصدر: maps.yango.com', green: true),
          ],
        ),
        _Entry(title: 'وودز', outlineStar: true),
        _Entry(title: 'تيم هورتنز', outlineStar: true),
        _Entry(title: 'أرو لاونج', outlineStar: true),
        _Entry(title: 'بريهانت', outlineStar: true),
        _Entry(title: 'هجين', outlineStar: true),
        _Entry(title: 'شفل', outlineStar: true),
        _Entry(title: 'إدمي', outlineStar: true),
        _Entry(title: 'ثريز', outlineStar: true),
        _Entry(title: 'عبّيه', outlineStar: true),
        _Entry(title: 'إيسلو', outlineStar: true),
        _Entry(title: 'اكسيز', outlineStar: true, lines: [_Line('شارع القادسية')]),
        _Entry(title: 'أودوري', outlineStar: true, lines: [_Line('شارع القادسية')]),
        _Entry(title: 'أكسيس', outlineStar: true, lines: [_Line('شارع القادسية')]),
        _Entry(title: 'كناكة', outlineStar: true, lines: [_Line('طريق الملك عبدالعزيز الفرعي')]),
        _Entry(title: 'موش', outlineStar: true, lines: [_Line('طريق الثمامة')]),
        _Entry(title: 'بيسمنترز', outlineStar: true),
      ],
    );
  }
}

/// iPhone frame node 80-1437. شمال الرياض → الملقا.
class MalqaRestaurantsScreen extends StatelessWidget {
  const MalqaRestaurantsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _NeighborhoodList(
      neighborhood: 'الملقا',
      countLine: '23 مطعمًا • مراجعة المصادر: 28 نوفمبر 2026',
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingMalqaCafes),
      onTrucks: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingMalqaTrucks),
      disclaimer: 'عناوين منشورة؛ ليست تأكيدًا للتشغيل الحالي.',
      entries: const [
        _Entry(
          title: 'شيرو الملقا',
          lines: [
            _Line('حي الملقا، أنس بن مالك'),
            _Line('المصدر: shiro.com.sa', green: true),
          ],
        ),
        _Entry(
          title: 'كودو - طريق الملك سلمان',
          starred: true,
          lines: [
            _Line('طريق الملك سلمان بن عبدالعزيز، حي الملقا، الرياض،'),
            _Line('RRMA4701'),
            _Line('المصدر: maps.yango.com', green: true),
          ],
        ),
        _Entry(title: 'كانتامي', starred: true),
        _Entry(title: 'ناشفيلز هوت تشكن', starred: true),
        _Entry(title: 'سبراوت', starred: true),
        _Entry(title: 'سولد أوت', starred: true),
        _Entry(title: 'بيراديز الهندي', starred: true),
        _Entry(title: 'بيك أب برجر', starred: true),
        _Entry(title: 'كوفتا', starred: true),
        _Entry(title: 'زيما', starred: true),
        _Entry(title: 'بيتوني', starred: true),
        _Entry(title: 'ماكي هاوس', starred: true),
        _Entry(title: 'كاليفورنيا برجر', starred: true),
        _Entry(title: 'شرمب نيشن', starred: true),
        _Entry(title: 'آيهوب', starred: true, lines: [_Line('طريق أنس بن مالك')]),
        _Entry(title: 'ستوك', starred: true, lines: [_Line('طريق أنس بن مالك')]),
        _Entry(title: 'البيك', starred: true, lines: [_Line('طريق أنس بن مالك، إي دبليو بلازا')]),
        _Entry(title: 'أسطا عاصم', starred: true, lines: [_Line('طريق أنس بن مالك')]),
        _Entry(title: 'بيتوتي', starred: true, lines: [_Line('طريق أنس بن مالك')]),
        _Entry(title: 'عنبة', starred: true, lines: [_Line('طريق أنس بن مالك')]),
        _Entry(title: 'ميكسيكا', starred: true, lines: [_Line('طريق أنس بن مالك')]),
        _Entry(title: '7 أضلاع', starred: true, lines: [_Line('طريق أنس بن مالك، سينيرجي')]),
        _Entry(title: 'شريمب أناتومي', starred: true, lines: [_Line('طريق أنس بن مالك')]),
      ],
      footer: 'تحقق من الفرع والموقع قبل الزيارة. القوائم ليست حصرًا شاملًا.',
    );
  }
}

/// iPhone frame node 80-1515. شمال الرياض → النرجس.
class NarjisRestaurantsScreen extends StatelessWidget {
  const NarjisRestaurantsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _NeighborhoodList(
      neighborhood: 'النرجس',
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingNarjisCafes),
      onTrucks: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingNarjisTrucks),
      countLine: '46 مطعمًا • مراجعة المصادر: 28 نوفمبر 2026',
      entries: const [
        _Entry(
          title: 'حطبة',
          lines: [
            _Line('حي النرجس، شارع أنس بن مالك'),
            _Line('المصدر: maps.yango.com', green: true),
          ],
        ),
        _Entry(title: 'ثرى (في مجمع سكة)', starred: true),
        _Entry(title: 'كم باك', starred: true),
        _Entry(title: 'تغميس', starred: true),
        _Entry(title: 'عالم كوثر', starred: true),
        _Entry(title: 'كرنش', starred: true),
        _Entry(title: 'تيك اواي النرجس', starred: true),
        _Entry(title: 'ليمونة (طريق الملك سلمان)', starred: true),
        _Entry(title: 'الرومانسية النرجس', starred: true),
        _Entry(title: 'فيرست ستريت برجر', starred: true),
        _Entry(title: 'أصياخ', starred: true),
        _Entry(title: 'كبايلا للمأكولات البحرية', starred: true),
        _Entry(title: 'لاريو', starred: true),
        _Entry(title: 'شاورمر', starred: true),
        _Entry(title: 'Ki', starred: true),
        _Entry(title: 'سينيور تاكو', starred: true),
        _Entry(title: 'مايور الهندي', starred: true),
        _Entry(title: 'لبش', starred: true),
        _Entry(title: 'نجدية', starred: true),
        _Entry(title: 'خبز وزاد', starred: true, lines: [_Line('طريق أنس بن مالك، كيان سكوير')]),
        _Entry(title: 'كودو', starred: true, lines: [_Line('طريق أنس بن مالك')]),
        _Entry(title: 'برج لولو', starred: true, lines: [_Line('طريق أنس بن مالك')]),
        _Entry(title: 'كبدة وجباتي', starred: true, lines: [_Line('طريق أنس بن مالك')]),
        _Entry(title: 'نيو هات بروستد', starred: true, lines: [_Line('طريق أنس بن مالك')]),
        _Entry(title: 'عنبة', starred: true, lines: [_Line('طريق أبي بكر الصديق')]),
        _Entry(title: 'وليمة سمك', starred: true, lines: [_Line('طريق عثمان بن عفان')]),
        _Entry(title: 'منؤشة الريف', starred: true, lines: [_Line('طريق أبي بكر الصديق')]),
        _Entry(title: 'بيت سمسم', starred: true, lines: [_Line('طريق عثمان بن عفان')]),
        _Entry(title: 'كاتم', starred: true, lines: [_Line('طريق أبي بكر الصديق')]),
        _Entry(title: 'الليوان', starred: true, lines: [_Line('طريق أبي بكر الصديق')]),
        _Entry(title: 'فاير جريل', starred: true, lines: [_Line('طريق أنس بن مالك')]),
        _Entry(title: 'البيك', starred: true),
        _Entry(title: 'هرفي', starred: true),
        _Entry(title: 'هارديز', starred: true),
        _Entry(title: 'ماكدونالدز', starred: true),
        _Entry(title: 'ونديز', starred: true),
        _Entry(title: 'بيتزا هت', starred: true),
        _Entry(title: 'ميدان الشام', starred: true),
        _Entry(title: 'فرايز ديلر', starred: true),
        _Entry(title: 'فلافل اشي زاكي', starred: true),
        _Entry(title: 'ديڤز هوت تشكن', starred: true),
        _Entry(title: 'بروستد ركن الكورنيش', starred: true),
      ],
      pending: const ['فود باي هند', 'باسكن روبنز', 'لوت (Loot)'],
    );
  }
}

/// iPhone frame node 80-1554. شمال الرياض → العارض.
class AridRestaurantsScreen extends StatelessWidget {
  const AridRestaurantsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _NeighborhoodList(
      neighborhood: 'العارض',
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingAridCafes),
      onTrucks: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingAridTrucks),
      countLine: '12 مطعمًا • مراجعة المصادر: 15 نوفمبر 2026',
      disclaimer: 'عناوين منشورة؛ ليست تأكيدًا للتشغيل الحالي.',
      entries: const [
        _Entry(
          title: 'الرومانسية - العارض',
          starred: true,
          lines: [
            _Line('طريق الملك فهد الفرعي، العارض، الرياض'),
            _Line('المصدر: alromansiah.com', green: true),
          ],
        ),
        _Entry(
          title: 'ماكدونالدز - ريحانة بنت زيد',
          starred: true,
          lines: [
            _Line('شارع ريحانة بنت زيد، حي العارض، الرياض،'),
            _Line('RRRA5228'),
            _Line('المصدر: maps.yango.com', green: true),
          ],
        ),
        _Entry(title: 'برجر كنج', starred: true),
        _Entry(title: 'دي برجر', starred: true),
        _Entry(
          title: 'مشويات الكرز',
          starred: true,
          lines: [
            _Line('حي العارض، شارع الأمير خالد بن بندر بن عبدالعزيز'),
            _Line('المصدر: maps.yango.com', green: true),
          ],
        ),
        _Entry(title: 'فلافل مار', starred: true),
        _Entry(title: 'مضغوط رمال الشمال', starred: true),
        _Entry(title: 'مكرونة الطيبين', starred: true),
        _Entry(title: 'بوبايز', starred: true),
        _Entry(title: 'مايسترو بيتزا', starred: true),
        _Entry(title: 'برجر واقف', starred: true),
        _Entry(title: 'حكاية الشواية', starred: true),
      ],
      footer: 'تحقق من الفرع والموقع قبل الزيارة. القوائم ليست حصرًا شاملًا.',
    );
  }
}

/// iPhone frame node 80-1632. شمال الرياض → حطين.
class HittinRestaurantsScreen extends StatelessWidget {
  const HittinRestaurantsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _NeighborhoodList(
      neighborhood: 'حطين',
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingHittinCafes),
      onTrucks: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingHittinTrucks),
      countLine: '39 مطعمًا • مراجعة المصادر: 28 نوفمبر 2026',
      entries: const [
        _Entry(
          title: 'شوكة',
          lines: [
            _Line('حي حطين، طريق الملك خالد'),
            _Line('المصدر: maps.yango.com', green: true),
          ],
        ),
        _Entry(title: 'يالو (لبنانية معاصرة)', starred: true),
        _Entry(title: 'سلطان ستيك هاوس', starred: true),
        _Entry(title: 'مادلين', starred: true),
        _Entry(title: 'سيركيو بيتزا (Cerchio)', starred: true),
        _Entry(title: 'ويستد وود (Westd Wood)', starred: true),
        _Entry(title: 'اوهايو (Ohayou)', starred: true),
        _Entry(title: 'فيشن (Fashun)', starred: true),
        _Entry(title: 'ذا أورنج تيبل (The Orange Table)', starred: true),
        _Entry(title: 'مطعم إيراني حطين', starred: true),
        _Entry(title: 'ريجل برجر', starred: true),
        _Entry(title: 'ميز ذا هاوس', starred: true),
        _Entry(title: 'روباتا', starred: true),
        _Entry(title: 'جولد سوشي كلوب', starred: true),
        _Entry(title: 'كي آي', starred: true),
        _Entry(title: 'شيك شاك', starred: true),
        _Entry(title: 'سيقو', starred: true),
        _Entry(title: 'سراي', starred: true),
        _Entry(title: 'تكساس دي برازيل', starred: true),
        _Entry(title: 'آجيو', starred: true),
        _Entry(title: 'شيبرياني', starred: true, lines: [_Line('طريق الأمير تركي الأول')]),
        _Entry(title: 'أفاك', starred: true, lines: [_Line('طريق الأمير محمد بن سعد بن عبدالعزيز')]),
        _Entry(title: 'مونكي هاوس', starred: true, lines: [_Line('طريق الأمير تركي الأول')]),
        _Entry(title: 'سكشن بي', starred: true, lines: [_Line('طريق الأمير تركي الأول')]),
        _Entry(title: 'يلو', starred: true, lines: [_Line('طريق الأمير تركي الأول')]),
        _Entry(title: 'الحرافيش', starred: true, lines: [_Line('طريق الأمير تركي الأول')]),
        _Entry(title: 'الخروف الكويتي', starred: true, lines: [_Line('طريق الأمير تركي الأول')]),
        _Entry(title: 'درب الزلق', starred: true, lines: [_Line('طريق الأمير تركي الأول')]),
        _Entry(title: 'كوبر', starred: true, lines: [_Line('طريق الأمير تركي الأول')]),
        _Entry(title: 'ميت هوفن', starred: true, lines: [_Line('طريق الأمير تركي الأول')]),
        _Entry(title: 'تاو', starred: true, lines: [_Line('طريق الأمير تركي الأول')]),
        _Entry(title: 'شاورمر', starred: true, lines: [_Line('طريق الأمير تركي الأول')]),
        _Entry(title: 'أوريجانو بيتزاريا', starred: true, lines: [_Line('طريق الأمير تركي الأول، حطين بلازا')]),
        _Entry(title: 'توكي', starred: true, lines: [_Line('طريق الأمير تركي الأول')]),
        _Entry(title: 'دومينوز بيتزا', starred: true, lines: [_Line('طريق الأمير تركي الأول')]),
        _Entry(title: 'كانفس', starred: true, lines: [_Line('طريق الأمير محمد بن سعد بن عبدالعزيز')]),
        _Entry(title: 'هاي جوينت', starred: true, lines: [_Line('بوليفارد رياض سيتي')]),
        _Entry(title: 'انتروكوت', starred: true, lines: [_Line('لومير مول')]),
        _Entry(title: 'ليالي المحروسة', starred: true, lines: [_Line('طريق الأمير تركي الأول')]),
      ],
      footer: 'الأسماء من قائمتك؛ لا تمثل تأكيدًا للفروع أو كونها سلاسل.',
    );
  }
}

/// iPhone frame node 80-1671. شمال الرياض → الصحافة.
class SahafaRestaurantsScreen extends StatelessWidget {
  const SahafaRestaurantsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _NeighborhoodList(
      neighborhood: 'الصحافة',
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingSahafaCafes),
      onTrucks: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingSahafaTrucks),
      countLine: '12 مطعمًا • مراجعة المصادر: 15 نوفمبر 2026',
      disclaimer: 'عناوين منشورة؛ ليست تأكيدًا للتشغيل الحالي.',
      entries: const [
        _Entry(
          title: 'أنوار اللؤلؤة - فرع الصحافة',
          lines: [
            _Line('حي الصحافة، طريق الملك فهد'),
            _Line('المصدر: anwarlulurestaurant.com', green: true),
          ],
        ),
        _Entry(
          title: 'مطاعم المكي - فرع الصحافة',
          lines: [
            _Line('حي الصحافة، طريق الملك فهد'),
            _Line('المصدر: almakki.sa', green: true),
          ],
        ),
        _Entry(
          title: 'ذا كارنيفور - فرع الصحافة',
          lines: [
            _Line('حي الصحافة، طريق الإمام سعود بن فيصل'),
            _Line('المصدر: thecarnivorerestaurant.com', green: true),
          ],
        ),
        _Entry(
          title: 'ماكدونالدز - الملك فهد',
          starred: true,
          lines: [
            _Line('شارع الملك فهد، حي الصحافة، الرياض،'),
            _Line('RASA7399'),
            _Line('المصدر: maps.yango.com', green: true),
          ],
        ),
        _Entry(title: 'ذا بوتشر شوب آند جريل', starred: true),
        _Entry(title: 'بيتزا أرنيلا', starred: true),
        _Entry(title: 'نيو شنغهاي', starred: true),
        _Entry(title: 'أويامي سوشي', starred: true),
        _Entry(title: 'جونز ذا جروسر', starred: true),
        _Entry(title: 'ديب فرايز', starred: true),
        _Entry(title: 'هيلثي نوك', starred: true),
        _Entry(title: 'أبلفت - سوليتير مول', starred: true),
      ],
      footer: 'تحقق من الفرع والموقع قبل الزيارة. القوائم ليست حصرًا شاملًا.',
    );
  }
}

/// iPhone frame node 80-1749. شمال الرياض → الغدير.
class GhadeerRestaurantsScreen extends StatelessWidget {
  const GhadeerRestaurantsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _NeighborhoodList(
      neighborhood: 'الغدير',
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingGhadeerCafes),
      onTrucks: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingGhadeerTrucks),
      countLine: '9 مطعمًا • مراجعة المصادر: 15 نوفمبر 2026',
      disclaimer: 'عناوين منشورة؛ ليست تأكيدًا للتشغيل الحالي.',
      entries: const [
        _Entry(
          title: 'كنتاكي - الغدير',
          starred: true,
          lines: [
            _Line('Al Ghadeer, Riyadh, RAGA8414'),
            _Line('المصدر: maps.yango.com', green: true),
          ],
        ),
        _Entry(title: 'بيتوني', starred: true),
        _Entry(
          title: 'شيرو',
          lines: [
            _Line('حي الغدير'),
            _Line('المصدر: shiro.com.sa', green: true),
          ],
        ),
        _Entry(title: 'هلا برجر', starred: true),
        _Entry(title: 'ورمشا', starred: true),
        _Entry(title: 'رندي', starred: true),
        _Entry(title: 'بيبي بنز', starred: true),
        _Entry(title: 'ليفانتين', starred: true),
        _Entry(title: 'فطور وقته', starred: true),
      ],
      footer: 'تحقق من الفرع والموقع قبل الزيارة. القوائم ليست حصرًا شاملًا.',
    );
  }
}

/// iPhone frame node 80-1593. شمال الرياض → القيروان.
class QairawanRestaurantsScreen extends StatelessWidget {
  const QairawanRestaurantsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _NeighborhoodList(
      neighborhood: 'القيروان',
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingQairawanCafes),
      onTrucks: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingQairawanTrucks),
      countLine: '13 مطعمًا • مراجعة المصادر: 15 نوفمبر 2026',
      disclaimer: 'عناوين منشورة؛ ليست تأكيدًا للتشغيل الحالي.',
      entries: const [
        _Entry(
          title: 'شكن',
          lines: [
            _Line('حي القيروان، شارع أحمد بن شبانة'),
            _Line('المصدر: maps.yango.com', green: true),
          ],
        ),
        _Entry(
          title: 'Finoo - فينو',
          lines: [
            _Line('حي القيروان، شارع الشيخ عبدالله بن جبرين'),
            _Line('المصدر: maps.yango.com', green: true),
          ],
        ),
        _Entry(
          title: 'ماكدونالدز - الشيخ عبدالله بن جبرين',
          starred: true,
          lines: [
            _Line('شارع الشيخ عبدالله بن جبرين، حي القيروان، الرياض'),
            _Line('المصدر: maps.yango.com', green: true),
          ],
        ),
        _Entry(title: 'برجر كنج', starred: true),
        _Entry(title: 'آش قازان الأورزكي', starred: true),
        _Entry(title: 'زلطة', starred: true),
        _Entry(title: 'إماستو', starred: true),
        _Entry(title: 'برغرايزر', starred: true),
        _Entry(title: 'مايسترو بيتزا', starred: true),
        _Entry(title: 'فرن الضيعة', starred: true),
        _Entry(title: 'كيتامي سوشي ونودلز', starred: true),
        _Entry(title: 'شاورما مسكنة', starred: true),
        _Entry(title: 'مندي مجيد', starred: true),
      ],
      footer: 'تحقق من الفرع والموقع قبل الزيارة. القوائم ليست حصرًا شاملًا.',
    );
  }
}

/// iPhone frame node 80-1710. شمال الرياض → العقيق.
class AqiqRestaurantsScreen extends StatelessWidget {
  const AqiqRestaurantsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _NeighborhoodList(
      neighborhood: 'العقيق',
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingAqiqCafes),
      onTrucks: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingAqiqTrucks),
      countLine: '22 مطعمًا • مراجعة المصادر: 15 نوفمبر 2026',
      entries: const [
        _Entry(title: 'بيتزا لكي', starred: true),
        _Entry(title: 'سازا هاوس', starred: true),
        _Entry(title: 'كودو', starred: true),
        _Entry(title: 'فتيلة اللبناني', starred: true),
        _Entry(title: 'بانعمة', starred: true),
        _Entry(title: 'بروستد القنديل الذهبي', starred: true),
        _Entry(title: 'ركن الوليمة', starred: true),
        _Entry(title: 'باستاريا العقيق', starred: true),
        _Entry(title: 'فلفلة العقيق', starred: true),
        _Entry(
          title: 'الرومانسية العقيق',
          starred: true,
          lines: [
            _Line('حي العقيق، طريق الملك فهد الفرعي'),
            _Line('المصدر: alromansiah.com', green: true),
          ],
        ),
        _Entry(title: 'تشيز كيك فاكتوري', starred: true),
        _Entry(title: 'برسكت', starred: true),
        _Entry(title: 'روليز ستيك هاوس', starred: true),
        _Entry(title: 'سوشي لايبراري - الرياض بارك', starred: true),
        _Entry(title: 'آشيان هب', starred: true),
        _Entry(title: 'سولت', starred: true),
        _Entry(title: 'رامن', starred: true),
        _Entry(title: 'زلطة', starred: true),
        _Entry(title: 'برجر بوتيك', starred: true),
        _Entry(title: 'كوباكابانا', starred: true),
      ],
      pending: const ['منش'],
      footer: 'الأسماء من قائمتك؛ لا تمثل تأكيدًا للفروع أو كونها سلاسل.',
    );
  }
}

/// iPhone frame node 81-1801. شمال الرياض → الربيع.
class RabieRestaurantsScreen extends StatelessWidget {
  const RabieRestaurantsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _NeighborhoodList(
      neighborhood: 'الربيع',
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingRabieCafes),
      onTrucks: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingRabieTrucks),
      countLine: '9 مطعمًا • مراجعة المصادر: 15 نوفمبر 2026',
      disclaimer: 'عناوين منشورة؛ ليست تأكيدًا للتشغيل الحالي.',
      entries: const [
        _Entry(
          title: 'ماكدونالدز - الأمير محمد بن سلمان',
          starred: true,
          lines: [
            _Line('شارع الأمير محمد بن سلمان بن عبدالعزيز، الربيع، الرياض،'),
            _Line('RARB2914'),
            _Line('المصدر: maps.yango.com', green: true),
          ],
        ),
        _Entry(title: 'شاروخان العالمي', starred: true),
        _Entry(title: 'بتمون', starred: true),
        _Entry(title: 'سوشي آرت', starred: true),
        _Entry(title: 'FLOD Healthy Food', starred: true),
        _Entry(
          title: 'شرمبشاك',
          starred: true,
          lines: [
            _Line('حي الربيع، مجمع ون سكوير، طريق الملك عبدالعزيز'),
            _Line('المصدر: aljazeeramaps.com', green: true),
          ],
        ),
        _Entry(title: 'بيلبيرد', starred: true),
        _Entry(title: 'ركن حنيذي', starred: true),
        _Entry(title: 'أوبريشن فلافل', starred: true),
      ],
      footer: 'تحقق من الفرع والموقع قبل الزيارة. القوائم ليست حصرًا شاملًا.',
    );
  }
}

class _Line {
  const _Line(this.text, {this.green = false});

  final String text;
  final bool green;
}

class _Entry {
  const _Entry({required this.title, this.lines = const [], this.starred = false, this.outlineStar = false});

  final String title;
  final List<_Line> lines;
  final bool starred;
  final bool outlineStar;
}

void _leaveList(BuildContext context, String? boardRoute) {
  if (Navigator.of(context).canPop()) {
    Navigator.pop(context);
    return;
  }
  if (boardRoute != null) Navigator.pushReplacementNamed(context, boardRoute);
}

class _NeighborhoodList extends StatelessWidget {
  const _NeighborhoodList({
    required this.neighborhood,
    required this.countLine,
    required this.entries,
    this.sectionTitle = 'المطاعم',
    this.direction = 'شمال الرياض',
    this.boardRoute,
    this.disclaimer,
    this.pending = const [],
    this.footer,
    this.onRestaurants,
    this.onCafes,
    this.onTrucks,
  });

  final String neighborhood;
  final String direction;
  final String? boardRoute;
  final String countLine;
  final String sectionTitle;
  final String? disclaimer;
  final List<_Entry> entries;
  final List<String> pending;
  final String? footer;
  final VoidCallback? onRestaurants;
  final VoidCallback? onCafes;
  final VoidCallback? onTrucks;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            height: double.infinity,
            child: Stack(
              children: [
                Column(
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 20, 16, 0),
                  child: Text(
                    'الانتظار',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const HomeReturnChip(),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(neighborhood, textAlign: TextAlign.right, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                            Text(direction, textAlign: TextAlign.right, style: const TextStyle(fontSize: 16)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _TextBack(onTap: () => _leaveList(context, boardRoute)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _CategoryPill(number: '3', label: 'فود\nتركس', onTap: onTrucks),
                      _CategoryPill(number: '2', label: 'مقاهي', onTap: onCafes),
                      _CategoryPill(number: '1', label: 'مطاعم', onTap: onRestaurants),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(sectionTitle, style: const TextStyle(color: kFlowGreen, fontSize: 18, fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(height: 6),
                      Text(countLine, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(0xFF6B6B6B))),
                      if (disclaimer != null) ...[
                        const SizedBox(height: 4),
                        Text(disclaimer!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Color(0xFF8A8A8A), height: 1.35)),
                      ],
                      const SizedBox(height: 4),
                      const Text(
                        'إضافات موثقة: 22 نوفمبر 2026',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: kFlowGreen),
                      ),
                      const SizedBox(height: 10),
                      for (final entry in entries)
                        _EntryCard(
                          entry: entry,
                          category: sectionTitle == 'المقاهي' ? 'مقاهي' : 'مطاعم',
                          district: direction,
                          neighborhood: neighborhood,
                        ),
                      if (pending.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text('يحتاج تأكيد', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFB0893E))),
                        const SizedBox(height: 6),
                        const Text(
                          'أسماء من قائمتك لم تُدرج كمطاعم أو مقاهٍ: تصنيف غير واضح، أو نشاط خارج النطاق.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11, color: Color(0xFF8A8A8A), height: 1.4),
                        ),
                        const SizedBox(height: 10),
                        for (final name in pending) ...[
                          _NoteCard(label: name),
                          const SizedBox(height: 8),
                        ],
                      ],
                      if (footer != null) ...[
                        const SizedBox(height: 8),
                        Text(footer!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Color(0xFF8A8A8A))),
                      ],
                    ],
                  ),
                ),
              ],
            ),
                const Positioned(top: 6, right: 8, child: ReportDot()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry, this.category = 'مطاعم', this.district = '', this.neighborhood = ''});

  final _Entry entry;
  final String category;
  final String district;
  final String neighborhood;

  @override
  Widget build(BuildContext context) {
    if (entry.lines.isEmpty) {
      return _StarRow(label: entry.title, category: category, district: district, neighborhood: neighborhood);
    }
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: const Color(0xFFF3F7F3), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => _openListedPlace(context, category: category, district: district, neighborhood: neighborhood, name: entry.title),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(entry.title, textAlign: TextAlign.right, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  for (final line in entry.lines)
                    Text(
                      line.text,
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: 12, height: 1.4, color: line.green ? kFlowGreen : const Color(0xFF6B6B6B)),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          _FavoriteStar(place: FavoritePlace(category: category, district: district, neighborhood: neighborhood, placeName: entry.title)),
        ],
      ),
    );
  }
}

class _FavoriteStar extends StatelessWidget {
  const _FavoriteStar({required this.place});

  final FavoritePlace place;

  @override
  Widget build(BuildContext context) => PlaceStar(place: place);
}

class _TextBack extends StatelessWidget {
  const _TextBack({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _GrayChevron(),
          SizedBox(width: 4),
          Text('رجوع', style: TextStyle(fontSize: 14)),
        ],
      ),
    );
  }
}

class _GrayChevron extends StatelessWidget {
  const _GrayChevron();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: const BoxDecoration(color: Color(0xFFD0D0D0), shape: BoxShape.circle),
      child: const Directionality(
        textDirection: TextDirection.ltr,
        child: Icon(Icons.chevron_left, size: 20),
      ),
    );
  }
}

class _WideGreen extends StatelessWidget {
  const _WideGreen({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: kFlowGreen,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            width: 275,
            height: 46,
            child: Center(
              child: Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SmallChip extends StatelessWidget {
  const _SmallChip({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kFlowGreen,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
        ),
      ),
    );
  }
}

class _PagePill extends StatelessWidget {
  const _PagePill({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 42,
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: kFlowGreen, borderRadius: BorderRadius.circular(14)),
        child: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class _NeighborhoodColumn extends StatelessWidget {
  const _NeighborhoodColumn({required this.names, this.onTap});

  final List<String> names;
  final ValueChanged<String>? onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final name in names) ...[
          Material(
            color: kFlowGreen,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: onTap == null ? null : () => onTap!(name),
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                width: double.infinity,
                height: 40,
                child: Center(
                  child: Text(
                    name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({required this.number, required this.label, this.onTap});

  final String number;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 108,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: kFlowGreen, borderRadius: BorderRadius.circular(18)),
        child: Text(
          '$number  $label',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700, height: 1.05),
        ),
      ),
    );
  }
}

class _FeaturedPlace extends StatelessWidget {
  const _FeaturedPlace({required this.title, required this.lines, this.category = 'مطاعم', this.district = '', this.neighborhood = ''});

  final String title;
  final List<String> lines;
  final String category;
  final String district;
  final String neighborhood;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: const Color(0xFFF3F7F3), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => _openListedPlace(context, category: category, district: district, neighborhood: neighborhood, name: title),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(title, textAlign: TextAlign.right, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  for (final line in lines)
                    Text(line, textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, color: kFlowGreen, height: 1.4)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          _FavoriteStar(place: FavoritePlace(category: category, district: district, neighborhood: neighborhood, placeName: title)),
        ],
      ),
    );
  }
}

class _StarRow extends StatelessWidget {
  const _StarRow({required this.label, this.category = 'مطاعم', this.district = '', this.neighborhood = ''});

  final String label;
  final String category;
  final String district;
  final String neighborhood;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: const Color(0xFFF7F7F7), borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => _openListedPlace(context, category: category, district: district, neighborhood: neighborhood, name: label),
              child: Text(label, textAlign: TextAlign.right, style: const TextStyle(fontSize: 13)),
            ),
          ),
          const SizedBox(width: 8),
          _FavoriteStar(place: FavoritePlace(category: category, district: district, neighborhood: neighborhood, placeName: label)),
        ],
      ),
    );
  }
}

void _openListedPlace(
  BuildContext context, {
  required String category,
  required String district,
  required String neighborhood,
  required String name,
}) {
  openWait(
    context,
    WaitPlace(category: category, district: district, neighborhood: neighborhood, placeName: name),
  );
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(color: const Color(0xFFF6F1E4), borderRadius: BorderRadius.circular(10)),
      child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
    );
  }
}
