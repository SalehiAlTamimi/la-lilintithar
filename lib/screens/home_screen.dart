import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/ad_store.dart';
import '../data/admin_log.dart';
import '../data/auth_service.dart';
import '../data/favorite_store.dart';
import '../data/trend_board.dart';
import '../data/wallpaper_store.dart';
import '../routes.dart';
import '../ui/flow_scaffold.dart';
import '../ui/strike_board.dart';

/// iPhone 16 & 17 Pro - 2. دخول on the login frame navigates here.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: _HomeFrame(),
    );
  }
}

class _HomeFrame extends StatefulWidget {
  const _HomeFrame();

  @override
  State<_HomeFrame> createState() => _HomeFrameState();
}

class _HomeFrameState extends State<_HomeFrame> {
  @override
  void initState() {
    super.initState();
    WallpaperStore.instance.addListener(_onWallpaper);
    WallpaperStore.instance.ensureLoaded();
  }

  @override
  void dispose() {
    WallpaperStore.instance.removeListener(_onWallpaper);
    super.dispose();
  }

  void _onWallpaper() {
    if (mounted) setState(() {});
  }

  Future<void> _wallpaperAction() async {
    final remove = WallpaperStore.instance.bytes != null;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextButton(
              onPressed: () => Navigator.pop(context, 'pick'),
              child: const Text('اختيار صورة', textAlign: TextAlign.center),
            ),
            if (remove)
              TextButton(
                onPressed: () => Navigator.pop(context, 'clear'),
                child: const Text('إزالة الخلفية', textAlign: TextAlign.center),
              ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'clear') {
      await WallpaperStore.instance.clear();
      return;
    }
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 900, imageQuality: 50);
    if (file == null || !mounted) return;
    await WallpaperStore.instance.save(await file.readAsBytes());
  }

  @override
  Widget build(BuildContext context) {
    final bytes = WallpaperStore.instance.bytes;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (bytes != null)
          Positioned.fill(
            child: Image.memory(bytes, fit: BoxFit.cover, alignment: Alignment.center, gaplessPlayback: true),
          ),
        SafeArea(
          child: Center(
            child: SizedBox(
              width: 402,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    const Text(
                      'مرحبا بك',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'وش تبي تشوف اليوم؟',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 12),
                    _HomeBar(
                      label: 'جديد الرياض',
                      onTap: () => Navigator.pushNamed(context, AppRoutes.newRiyadh),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'جديد المطاعم والمقاهي وجديد منتجات المتاجر',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, height: 1.3),
                    ),
                    const SizedBox(height: 10),
                    _HomeBar(
                      label: 'تحديثات الانتظار',
                      onTap: () => Navigator.pushNamed(context, AppRoutes.waitingUpdates),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'مطاعم , مقاهي , بنوك , حلاق , غسيل سيارات وغيرها',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, height: 1.3),
                    ),
                    const SizedBox(height: 8),
                    const Expanded(child: StrikeLeaderboard()),
                    if (AdStore.isAdmin)
                      TextButton(
                        onPressed: () => Navigator.pushNamed(context, AppRoutes.adminLogs),
                        child: const Text('سجل الإدارة', style: TextStyle(color: Colors.black, fontSize: 14)),
                      ),
                    TextButton(
                      onPressed: () => Navigator.pushNamed(context, AppRoutes.account),
                      child: const Text('الحساب', style: TextStyle(color: Colors.black, fontSize: 16)),
                    ),
                    TextButton(
                      onPressed: _wallpaperAction,
                      child: const Text('الخلفية', style: TextStyle(color: Colors.black, fontSize: 16)),
                    ),
                    InkWell(
                      onTap: () => Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (route) => false),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('رجوع', style: TextStyle(fontSize: 16)),
                            SizedBox(width: 8),
                            _BackMark(),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// جديد الرياض. The three words slide in from the right, one after another.
class NewRiyadhScreen extends StatelessWidget {
  const NewRiyadhScreen({super.key});

  @override
  Widget build(BuildContext context) => const NewRiyadhCategoriesScreen();
}

class NewRiyadhOpenedScreen extends StatelessWidget {
  const NewRiyadhOpenedScreen({super.key});

  @override
  Widget build(BuildContext context) => const NewRiyadhCategoriesScreen();
}

/// iPhone 16 & 17 Pro - 503. مطاعم navigates to frame 36.
class NewRiyadhCategoriesScreen extends StatefulWidget {
  const NewRiyadhCategoriesScreen({super.key});

  @override
  State<NewRiyadhCategoriesScreen> createState() => _NewRiyadhCategoriesScreenState();
}

class _NewRiyadhCategoriesScreenState extends State<NewRiyadhCategoriesScreen> with TickerProviderStateMixin {
  static const _slide = Duration(milliseconds: 480);

  late final List<AnimationController> _motions;
  var _shown = 0;

  @override
  void initState() {
    super.initState();
    _motions = List.generate(3, (_) => AnimationController(vsync: this, duration: _slide));
    _play();
  }

  Future<void> _play() async {
    for (var step = 0; step < _motions.length; step++) {
      if (!mounted) return;
      setState(() => _shown = step + 1);
      await _motions[step].forward();
    }
  }

  @override
  void dispose() {
    for (final motion in _motions) {
      motion.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ClipRect(
            child: SizedBox(
              width: 402,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: Column(
                  children: [
                    const Text(
                      'جديد الرياض',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: _HeaderBack(
                        key: const Key('riyadh-categories-back'),
                        onTap: () => popToHome(context),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _Pill(
                            label: 'عروض محدودة اليوم',
                            onTap: () => Navigator.pushNamed(context, AppRoutes.limitedOffer),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Pill(
                            label: 'جديد المنتجات الغذائية',
                            onTap: () => Navigator.pushNamed(context, AppRoutes.exampleProduct),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _Pill(
                            label: 'افتتاح جديد',
                            onTap: () => Navigator.pushNamed(context, AppRoutes.newOpening),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Pill(
                            label: 'براند',
                            onTap: () => Navigator.pushNamed(context, AppRoutes.newBrand),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _Pill(
                            label: 'الخصومات',
                            onTap: () => Navigator.pushNamed(context, AppRoutes.discountOffers),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Pill(
                            label: 'جديد العطورات',
                            color: const Color(0xFFF5A31A),
                            onTap: () => Navigator.pushNamed(context, AppRoutes.examplePerfume),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _Pill(
                      label: 'ترند المستخدمين هذا الأسبوع',
                      onTap: () => Navigator.pushNamed(context, AppRoutes.weeklyTrend),
                    ),
                    const Spacer(),
                    _IncomingWord(
                      label: 'مطاعم',
                      visible: _shown >= 1,
                      motion: _motions[0],
                      onTap: () => Navigator.pushNamed(context, AppRoutes.exampleRestaurant),
                    ),
                    const SizedBox(height: 36),
                    _IncomingWord(
                      label: 'مقاهي',
                      visible: _shown >= 2,
                      motion: _motions[1],
                      onTap: () => Navigator.pushNamed(context, AppRoutes.exampleCafe),
                    ),
                    const SizedBox(height: 36),
                    _IncomingWord(
                      label: 'فود تركس',
                      visible: _shown >= 3,
                      motion: _motions[2],
                      onTap: () => Navigator.pushNamed(context, AppRoutes.goodTurkAlManal),
                    ),
                    const SizedBox(height: 36),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// iPhone 16 & 17 Pro - 36. رجوع navigates to frame 1060.
class ExampleRestaurantScreen extends StatelessWidget {
  const ExampleRestaurantScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AdBoard(
      slot: 'restaurants',
      title: 'مطاعم',
      onBack: () => Navigator.pop(context),
    );
  }
}

/// iPhone 16 & 17 Pro - 1060. رجوع has no prototype connection.
class GoodTurkAlManalScreen extends StatelessWidget {
  const GoodTurkAlManalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AdBoard(
      slot: 'food-trucks',
      title: 'فود تركس',
      onBack: () => Navigator.pop(context),
    );
  }
}

/// iPhone 16 & 17 Pro - 1061. مقاهي on frame 503 navigates here.
/// رجوع navigates back to frame 503.
class ExampleCafeScreen extends StatelessWidget {
  const ExampleCafeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AdBoard(
      slot: 'cafes',
      title: 'مقاهي',
      onBack: () => Navigator.pop(context),
    );
  }
}

/// iPhone 16 & 17 Pro - 1063. عروض محدودة اليوم navigates here.
class LimitedOfferScreen extends StatelessWidget {
  const LimitedOfferScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AdBoard(
      slot: 'limited-offer',
      title: 'عروض محدودة اليوم',
      onBack: () => Navigator.pop(context),
    );
  }
}

/// iPhone 16 & 17 Pro - 504. الخصومات on frame 503 navigates here.
/// رجوع navigates back to frame 503.
class DiscountOffersScreen extends StatelessWidget {
  const DiscountOffersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 36, 28, 24),
              child: Column(
                children: [
                  const Text(
                    'عروض\nالخصومات',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, height: 1.25),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: _HeaderBack(onTap: () => Navigator.pop(context)),
                  ),
                  const SizedBox(height: 28),
                  _DiscountButton(
                    label: 'المطاعم',
                    onTap: () => Navigator.pushNamed(context, AppRoutes.restaurantDiscount),
                  ),
                  const SizedBox(height: 16),
                  _DiscountButton(
                    label: 'المقاهي',
                    onTap: () => Navigator.pushNamed(context, AppRoutes.cafeDiscount),
                  ),
                  const SizedBox(height: 16),
                  _DiscountButton(
                    label: 'الفود تركس',
                    onTap: () => Navigator.pushNamed(context, AppRoutes.foodTruckDiscount),
                  ),
                  const SizedBox(height: 16),
                  _DiscountButton(
                    label: 'عطورات',
                    color: const Color(0xFFF5A31A),
                    onTap: () => Navigator.pushNamed(context, AppRoutes.perfumeDiscount),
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

/// iPhone 16 & 17 Pro - 1059.
class RestaurantDiscountScreen extends StatelessWidget {
  const RestaurantDiscountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AdBoard(
      slot: 'restaurant-discount',
      title: 'المطاعم',
      onBack: () => Navigator.pop(context),
    );
  }
}

/// iPhone 16 & 17 Pro - 1068.
class CafeDiscountScreen extends StatelessWidget {
  const CafeDiscountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AdBoard(
      slot: 'cafe-discount',
      title: 'المقاهي',
      onBack: () => Navigator.pop(context),
    );
  }
}

/// iPhone 16 & 17 Pro - 1069.
class FoodTruckDiscountScreen extends StatelessWidget {
  const FoodTruckDiscountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AdBoard(
      slot: 'truck-discount',
      title: 'الفود تركس',
      onBack: () => Navigator.pop(context),
    );
  }
}

/// iPhone 16 & 17 Pro - 1062. جديد العطورات on frame 503 navigates here.
/// رجوع returns to frame 503.
class ExamplePerfumeScreen extends StatelessWidget {
  const ExamplePerfumeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AdBoard(
      slot: 'perfume',
      title: 'جديد العطورات',
      onBack: () => Navigator.pop(context),
    );
  }
}

/// iPhone 16 & 17 Pro - 1066. ترند المستخدمين هذا الأسبوع on frame 503 navigates here.
/// رجوع returns to frame 503.
class WeeklyTrendScreen extends StatefulWidget {
  const WeeklyTrendScreen({super.key});

  @override
  State<WeeklyTrendScreen> createState() => _WeeklyTrendScreenState();
}

class _WeeklyTrendScreenState extends State<WeeklyTrendScreen> {
  List<String> _top = const [];
  var _ready = false;

  @override
  void initState() {
    super.initState();
    TrendBoard.topThree().then((names) {
      if (!mounted) return;
      setState(() {
        _top = names;
        _ready = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final week = TrendBoard.weekNumber(DateTime.now());
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 36, 28, 24),
              child: Column(
                children: [
                  const Text(
                    'جديد الرياض',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: _HeaderBack(onTap: () => Navigator.pop(context)),
                  ),
                  const SizedBox(height: 8),
                  Text('الأسبوع $week', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
                  const Spacer(),
                  if (!_ready)
                    const SizedBox.shrink()
                  else if (_top.isEmpty)
                    const Text(
                      'لا مفضلات مسجلة من الحسابات هذا الأسبوع.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, height: 1.5),
                    )
                  else ...[
                    _CrownedName(_top.first),
                    if (_top.length > 1) ...[
                      const SizedBox(height: 28),
                      _TrendName(_top[1], size: 28, weight: FontWeight.w700),
                    ],
                    if (_top.length > 2) ...[
                      const SizedBox(height: 18),
                      _TrendName(_top[2], size: 22, weight: FontWeight.w600),
                    ],
                  ],
                  const Spacer(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TrendName extends StatelessWidget {
  const _TrendName(this.raw, {required this.size, required this.weight});

  final String raw;
  final double size;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) {
    final place = FavoritePlace.decode(raw);
    final title = place.placeName.trim().isEmpty ? raw : place.placeName.trim();
    final where = [place.category, place.district, place.neighborhood].where((part) => part.trim().isNotEmpty).join(' · ');
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          textDirection: RegExp(r'[\u0600-\u06FF]').hasMatch(title) ? TextDirection.rtl : TextDirection.ltr,
          style: TextStyle(fontSize: size, fontWeight: weight, height: 1.25),
        ),
        if (where.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            where,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF8A8A8A), height: 1.35),
          ),
        ],
      ],
    );
  }
}

class _CrownedName extends StatelessWidget {
  const _CrownedName(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: 180,
          height: 78,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              for (final strip in _strips)
                Positioned(
                  left: strip.$1,
                  top: strip.$2,
                  child: Transform.rotate(
                    angle: strip.$3,
                    child: Container(width: 7, height: 20, color: strip.$4),
                  ),
                ),
              CustomPaint(size: const Size(54, 36), painter: _CrownPainter()),
            ],
          ),
        ),
        _TrendName(name, size: 36, weight: FontWeight.w800),
      ],
    );
  }
}

const _strips = <(double, double, double, Color)>[
  (18, 8, -0.8, Color(0xFFE53935)),
  (36, 0, -0.3, Color(0xFFF5A31A)),
  (78, 2, 0.4, Color(0xFF2FCB4E)),
  (112, 6, 0.9, Color(0xFF2F7FE0)),
  (138, 16, 1.2, Color(0xFF8E24AA)),
  (8, 28, -1.1, Color(0xFFEC407A)),
];

class _CrownPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFE6B325);
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.48)
      ..lineTo(size.width * 0.22, size.height * 0.72)
      ..lineTo(size.width * 0.36, size.height * 0.12)
      ..lineTo(size.width * 0.5, size.height * 0.58)
      ..lineTo(size.width * 0.66, size.height * 0.08)
      ..lineTo(size.width * 0.8, size.height * 0.7)
      ..lineTo(size.width, size.height * 0.42)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// iPhone 16 & 17 Pro - 1070. جديد المنتجات الغذائية on frame 503 navigates here.
/// رجوع returns to frame 503.
class ExampleProductScreen extends StatelessWidget {
  const ExampleProductScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AdBoard(
      slot: 'products',
      title: 'جديد المنتجات الغذائية',
      onBack: () => Navigator.pop(context),
    );
  }
}

/// iPhone 16 & 17 Pro - 1064. افتتاح جديد on frame 503 navigates here.
/// رجوع returns to frame 503.
class NewOpeningScreen extends StatelessWidget {
  const NewOpeningScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AdBoard(
      slot: 'opening',
      title: 'افتتاح جديد',
      onBack: () => Navigator.pop(context),
    );
  }
}

/// iPhone 16 & 17 Pro - 1065. براند on frame 503 navigates here.
/// رجوع returns to frame 503.
class NewBrandScreen extends StatelessWidget {
  const NewBrandScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AdBoard(
      slot: 'brand',
      title: 'براند',
      onBack: () => Navigator.pop(context),
    );
  }
}

/// iPhone 16 & 17 Pro - 1067.
class PerfumeDiscountScreen extends StatelessWidget {
  const PerfumeDiscountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _AdBoard(
      slot: 'perfume-discount',
      title: 'عطورات',
      onBack: () => Navigator.pop(context),
    );
  }
}

class _DiscountButton extends StatelessWidget {
  const _DiscountButton({required this.label, required this.onTap, this.color = kFlowGreen});

  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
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
    );
  }
}

class _AdBoard extends StatelessWidget {
  const _AdBoard({required this.slot, required this.title, this.onBack});

  final String slot;
  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 36, 28, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'جديد الرياض',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    height: 36,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                        ),
                        _HeaderBack(onTap: onBack),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: StreamBuilder<List<LiveAd>>(
                      stream: AdStore.watch(slot),
                      builder: (context, snapshot) {
                        final ads = snapshot.data ?? const <LiveAd>[];
                        return ListView(
                          children: [
                            if (ads.isEmpty)
                              const Text(
                                adEmptyLine,
                                textAlign: TextAlign.right,
                                style: TextStyle(fontSize: 16, height: 1.5),
                              )
                            else
                              for (final ad in ads) ...[
                                ClipRect(
                                  child: SizedBox(
                                    height: 72,
                                    width: double.infinity,
                                    child: Image.memory(ad.bytes, fit: BoxFit.cover),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Text(adAge(ad.createdAt, DateTime.now()), style: const TextStyle(fontSize: 14)),
                                ),
                                const SizedBox(height: 22),
                              ],
                            if (AdStore.isAdmin) ...[
                              const SizedBox(height: 8),
                              _AdminUpload(slot: slot),
                            ],
                          ],
                        );
                      },
                    ),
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

class _AdminUpload extends StatefulWidget {
  const _AdminUpload({required this.slot});

  final String slot;

  @override
  State<_AdminUpload> createState() => _AdminUploadState();
}

class _AdminUploadState extends State<_AdminUpload> {
  String? _note;
  bool _busy = false;

  Future<void> _pick() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 55);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _busy = true;
      _note = null;
    });
    final error = await AdStore.publish(widget.slot, bytes);
    if (error == null) await AdminLog.add(AuthService.user?.email ?? '', 'رفع إعلان');
    if (!mounted) return;
    setState(() {
      _busy = false;
      _note = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextButton(
          onPressed: _busy ? null : _pick,
          child: Text(_busy ? 'جاري الرفع' : 'رفع صورة الإعلان', style: const TextStyle(color: Colors.black, fontSize: 14)),
        ),
        if (_note != null)
          Text(_note!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(0xFF8E1515))),
      ],
    );
  }
}

class _HeaderBack extends StatelessWidget {
  const _HeaderBack({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: const Padding(
        padding: EdgeInsets.all(4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _FilledBackMark(),
            SizedBox(width: 8),
            Text('رجوع', style: TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }
}

class _HomeBar extends StatelessWidget {
  const _HomeBar({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: kFlowGreen,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: 240,
            height: 50,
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

class _Pill extends StatelessWidget {
  const _Pill({required this.label, this.color = kFlowGreen, this.onTap});

  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          height: 46,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600, height: 1.15),
          ),
        ),
      ),
    );
  }
}

class _IncomingWord extends StatelessWidget {
  const _IncomingWord({
    required this.label,
    required this.visible,
    required this.motion,
    required this.onTap,
  });

  final String label;
  final bool visible;
  final Animation<double> motion;
  final VoidCallback onTap;

  static const _style = TextStyle(fontSize: 32, fontWeight: FontWeight.w500);

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox(height: 40);
    return SizedBox(
      height: 40,
      child: AnimatedBuilder(
        animation: motion,
        builder: (context, child) {
          final t = Curves.easeOut.transform(motion.value);
          return Transform.translate(offset: Offset((1 - t) * 320, 0), child: child);
        },
        child: InkWell(
          onTap: onTap,
          child: Center(child: Text(label, style: _style)),
        ),
      ),
    );
  }
}

class _FilledBackMark extends StatelessWidget {
  const _FilledBackMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFD0D0D0),
      ),
      child: const Directionality(
        textDirection: TextDirection.ltr,
        child: Icon(Icons.chevron_left, size: 20, color: Colors.black),
      ),
    );
  }
}

class _BackMark extends StatelessWidget {
  const _BackMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black, width: 1.4),
      ),
      child: const Directionality(
        textDirection: TextDirection.ltr,
        child: Icon(Icons.chevron_left, size: 20, color: Colors.black),
      ),
    );
  }
}
