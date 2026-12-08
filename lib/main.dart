import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'data/auth_service.dart';
import 'data/catalog.dart';
import 'data/favorite_store.dart';
import 'data/local_alerts.dart';
import 'data/wait_place.dart';
import 'data/wallpaper_store.dart';
import 'data/widget_nav.dart';
import 'data/widget_sync.dart';
import 'firebase_options.dart';
import 'routes.dart';
import 'screens/account_screens.dart';
import 'screens/admin_logs_screen.dart';
import 'screens/auth_screens.dart';
import 'screens/fastest_branch_screens.dart';
import 'screens/service_branch_screens.dart';
import 'screens/car_wash_screen.dart';
import 'screens/home_screen.dart';
import 'screens/places_screens.dart';
import 'screens/wait_screen.dart';
import 'screens/waiting_branch_screens.dart';
import 'game/arena_screen.dart';
import 'horror/horror_screen.dart';
import 'screens/waiting_screen.dart';
import 'ui/wallpaper_frame.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (DefaultFirebaseOptions.configured) {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  }
  FavoriteStore.instance.ensureLoaded();
  WallpaperStore.instance.ensureLoaded();
  await WidgetSync.start();
  await LocalNotes.start();
  runApp(const WaitingApp());
}

class WaitingApp extends StatelessWidget {
  const WaitingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: WidgetNav.navigatorKey,
      title: 'لا للإنتظار',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2FCB4E)),
        fontFamily: 'Segoe UI',
      ),
      initialRoute: AppRoutes.splash,
      onGenerateRoute: _onGenerateRoute,
    );
  }
}

MaterialPageRoute<void> _screen(RouteSettings settings, Widget page) {
  return MaterialPageRoute<void>(
    settings: settings,
    builder: (_) => _guard(settings.name ?? '', page),
  );
}

Widget _guard(String name, Widget page) {
  if (!AuthService.ready) return page;
  final open = name == AppRoutes.splash ||
      name == AppRoutes.login ||
      name == AppRoutes.register ||
      name == AppRoutes.company ||
      name == AppRoutes.signIn ||
      name == AppRoutes.verifyEmail ||
      name.startsWith('/intro/');
  final shown = open || AuthService.canEnter
      ? page
      : AuthService.user != null
          ? const VerifyEmailScreen()
          : const LoginScreen();
  if (!identical(shown, page) || !_wallpaperRoute(name)) return shown;
  return WallpaperBackdrop(child: shown);
}

bool _wallpaperRoute(String name) {
  if (name.isEmpty || name == AppRoutes.home || name == AppRoutes.splash) return false;
  if (name == AppRoutes.login || name == AppRoutes.register || name == AppRoutes.company || name == AppRoutes.signIn || name == AppRoutes.verifyEmail) return false;
  if (name.startsWith('/intro/') || name.startsWith('/fastest') || name.startsWith(AppRoutes.telecom) || name == AppRoutes.arena || name == AppRoutes.horror) return false;
  return true;
}

Route<dynamic> _onGenerateRoute(RouteSettings settings) {
  final name = settings.name ?? '';
  final areaPlace = RegExp(r'^/waiting-updates/(north|west|east|south|central)/([^/]+)(?:/(cafes|trucks))?$').firstMatch(name);
  if (areaPlace != null) {
    final slug = areaPlace.group(1)!;
    final neighborhood = Uri.decodeComponent(areaPlace.group(2)!);
    final kind = areaPlace.group(3) ?? 'restaurants';
    return _screen(settings, AreaCategoryScreen(areaSlug: slug, neighborhood: neighborhood, kind: kind));
  }
  final telecomCompany = RegExp(r'^/waiting-updates/telecom/(.+)$').firstMatch(name);
  if (telecomCompany != null) {
    return _screen(settings, TelecomNeighborhoodsScreen(company: Uri.decodeComponent(telecomCompany.group(1)!)));
  }
  final civicService = RegExp(r'^/waiting-updates/civic/(.+)$').firstMatch(name);
  if (civicService != null) {
    return _screen(settings, CivicDirectionsScreen(name: Uri.decodeComponent(civicService.group(1)!)));
  }
  final washPlacePage = RegExp(r'^/waiting-updates/washes/place/(.+)/page/(\d+)$').firstMatch(name);
  if (washPlacePage != null) {
    return _screen(
      settings,
      WashListScreen(
        label: Uri.decodeComponent(washPlacePage.group(1)!),
        page: int.parse(washPlacePage.group(2)!),
      ),
    );
  }
  final washPlace = RegExp(r'^/waiting-updates/washes/place/(.+)$').firstMatch(name);
  if (washPlace != null) {
    return _screen(settings, WashListScreen(label: Uri.decodeComponent(washPlace.group(1)!)));
  }
  final washPage = RegExp(r'^/waiting-updates/washes/page/(\d+)$').firstMatch(name);
  if (washPage != null) {
    return _screen(settings, WashBoardScreen(page: int.parse(washPage.group(1)!)));
  }
  final barberPlace = RegExp(r'^/waiting-updates/barbers/place/(.+)$').firstMatch(name);
  if (barberPlace != null) {
    return _screen(settings, BarberListScreen(name: Uri.decodeComponent(barberPlace.group(1)!)));
  }
  final bankPlace = RegExp(r'^/waiting-updates/banks/place/(.+?)(?:/page/(\d+))?$').firstMatch(name);
  if (bankPlace != null) {
    return _screen(
      settings,
      BankListScreen(
        name: Uri.decodeComponent(bankPlace.group(1)!),
        page: int.parse(bankPlace.group(2) ?? '0'),
      ),
    );
  }
  final fastestName = RegExp(r'^/fastest-branch/(restaurants|cafes|trucks)/name/(.+)$').firstMatch(name);
  if (fastestName != null) {
    return _screen(settings, FastestNameScreen(kind: fastestName.group(1)!, name: Uri.decodeComponent(fastestName.group(2)!)));
  }
  if (name.startsWith('/intro/')) {
    final step = int.tryParse(name.substring('/intro/'.length)) ?? 0;
    return _screen(settings, LogoIntroScreen(step: step.clamp(0, LogoIntroScreen.taglines.length - 1)));
  }
  final page = switch (name) {
    AppRoutes.arena => const ArenaScreen(),
    AppRoutes.horror => const HorrorScreen(),
    AppRoutes.splash => const SplashScreen(),
    AppRoutes.login => const LoginScreen(),
    AppRoutes.register => const RegisterScreen(),
    AppRoutes.company => const CompanyScreen(),
    AppRoutes.home => const HomeScreen(),
    AppRoutes.account => const AccountScreen(),
    AppRoutes.myUpdates => const MyUpdatesScreen(),
    AppRoutes.privacy => const PrivacyPolicyScreen(),
    AppRoutes.deleteAccount => const DeleteAccountScreen(),
    AppRoutes.wait => WaitDetailsScreen(place: settings.arguments! as WaitPlace),
    AppRoutes.waitUpdate => WaitUpdateScreen(place: settings.arguments! as WaitPlace),
    AppRoutes.adminLogs => const AdminLogsScreen(),
    AppRoutes.waiting => const WaitingScreen(),
    AppRoutes.restaurants => const RestaurantsScreen(),
    AppRoutes.restaurant => PlaceAreasScreen(
        place: settings.arguments! as NamedPlace,
        heading: 'اختر المطعم أو المقهى، وشوف الأحياء اللي ذُكر فيها داخل التطبيق.',
        category: 'مطاعم',
      ),
    AppRoutes.cafes => const CafesScreen(),
    AppRoutes.cafe => PlaceAreasScreen(
        place: settings.arguments! as NamedPlace,
        heading: 'اضغط اسم المقهى المقصود لتظهر لك كل أحيائه المذكورة.',
        category: 'مقاهي',
      ),
    AppRoutes.banks => const BanksScreen(),
    AppRoutes.bank => PlaceAreasScreen(
        place: settings.arguments! as NamedPlace,
        heading: 'رجاءً اختر',
        category: 'مصارف وبنوك',
      ),
    AppRoutes.barbers => const BarbersScreen(),
    AppRoutes.barberArea => BarberAreaScreen(area: settings.arguments! as String),
    AppRoutes.signIn => const SignInScreen(),
    AppRoutes.verifyEmail => const VerifyEmailScreen(),
    AppRoutes.report => const ReportScreen(),
    AppRoutes.carWashes => const CarWashScreen(),
    AppRoutes.fastest => const FastestBranchScreen(),
    AppRoutes.fastestHub => const FastestHubScreen(),
    AppRoutes.fastestRestaurantIntro => const FastestIntroScreen(kind: 'restaurants'),
    AppRoutes.fastestCafeIntro => const FastestIntroScreen(kind: 'cafes'),
    AppRoutes.fastestRestaurantSearch => const FastestSearchScreen(kind: 'restaurants'),
    AppRoutes.fastestCafeSearch => const FastestSearchScreen(kind: 'cafes'),
    AppRoutes.fastestTrucks => const FastestIntroScreen(kind: 'trucks'),
    AppRoutes.fastestTruckSearch => const FastestSearchScreen(kind: 'trucks'),
    AppRoutes.fastestPlace => PlaceAreasScreen(
        place: settings.arguments! as NamedPlace,
        heading: 'أسرع فرع',
        category: 'أسرع فرع',
      ),
    AppRoutes.newRiyadh => const NewRiyadhScreen(),
    AppRoutes.newRiyadhOpened => const NewRiyadhOpenedScreen(),
    AppRoutes.newRiyadhCategories => const NewRiyadhCategoriesScreen(),
    AppRoutes.exampleRestaurant => const ExampleRestaurantScreen(),
    AppRoutes.goodTurkAlManal => const GoodTurkAlManalScreen(),
    AppRoutes.exampleCafe => const ExampleCafeScreen(),
    AppRoutes.limitedOffer => const LimitedOfferScreen(),
    AppRoutes.discountOffers => const DiscountOffersScreen(),
    AppRoutes.restaurantDiscount => const RestaurantDiscountScreen(),
    AppRoutes.cafeDiscount => const CafeDiscountScreen(),
    AppRoutes.foodTruckDiscount => const FoodTruckDiscountScreen(),
    AppRoutes.perfumeDiscount => const PerfumeDiscountScreen(),
    AppRoutes.newOpening => const NewOpeningScreen(),
    AppRoutes.newBrand => const NewBrandScreen(),
    AppRoutes.exampleProduct => const ExampleProductScreen(),
    AppRoutes.examplePerfume => const ExamplePerfumeScreen(),
    AppRoutes.weeklyTrend => const WeeklyTrendScreen(),
    AppRoutes.waitingUpdates => const WaitingUpdatesScreen(),
    AppRoutes.washBoard => const WashBoardScreen(page: 0),
    AppRoutes.barberHub => const BarberHubScreen(),
    AppRoutes.bankHub => const BankHubScreen(),
    AppRoutes.telecom => const TelecomHubScreen(),
    AppRoutes.civic => const CivicHubScreen(),
    AppRoutes.waitingAreas => const WaitingAreasScreen(),
    AppRoutes.waitingNorth => const NorthRiyadhWaitingScreen(),
    AppRoutes.waitingWest => const WestRiyadhWaitingScreen(),
    AppRoutes.waitingCentral => const CentralRiyadhWaitingScreen(),
    AppRoutes.waitingEast => const EastRiyadhWaitingScreen(),
    AppRoutes.waitingSouth => const SouthRiyadhWaitingScreen(),
    AppRoutes.waitingYasmin => const YasminRestaurantsScreen(),
    AppRoutes.waitingYasminCafes => const YasminCafesScreen(),
    AppRoutes.waitingYasminTrucks => const YasminFoodTrucksScreen(),
    AppRoutes.waitingMalqaTrucks => const MalqaFoodTrucksScreen(),
    AppRoutes.waitingNarjisTrucks => const NarjisFoodTrucksScreen(),
    AppRoutes.waitingAridTrucks => const AridFoodTrucksScreen(),
    AppRoutes.waitingHittinTrucks => const HittinFoodTrucksScreen(),
    AppRoutes.waitingSahafaTrucks => const SahafaFoodTrucksScreen(),
    AppRoutes.waitingGhadeerTrucks => const GhadeerFoodTrucksScreen(),
    AppRoutes.waitingQairawanTrucks => const QairawanFoodTrucksScreen(),
    AppRoutes.waitingAqiqTrucks => const AqiqFoodTrucksScreen(),
    AppRoutes.waitingRabieTrucks => const RabieFoodTrucksScreen(),
    AppRoutes.waitingMalqa => const MalqaRestaurantsScreen(),
    AppRoutes.waitingMalqaCafes => const MalqaCafesScreen(),
    AppRoutes.waitingNarjisCafes => const NarjisCafesScreen(),
    AppRoutes.waitingAridCafes => const AridCafesScreen(),
    AppRoutes.waitingHittinCafes => const HittinCafesScreen(),
    AppRoutes.waitingSahafaCafes => const SahafaCafesScreen(),
    AppRoutes.waitingGhadeerCafes => const GhadeerCafesScreen(),
    AppRoutes.waitingQairawanCafes => const QairawanCafesScreen(),
    AppRoutes.waitingAqiqCafes => const AqiqCafesScreen(),
    AppRoutes.waitingRabieCafes => const RabieCafesScreen(),
    AppRoutes.waitingNarjis => const NarjisRestaurantsScreen(),
    AppRoutes.waitingArid => const AridRestaurantsScreen(),
    AppRoutes.waitingHittin => const HittinRestaurantsScreen(),
    AppRoutes.waitingSahafa => const SahafaRestaurantsScreen(),
    AppRoutes.waitingGhadeer => const GhadeerRestaurantsScreen(),
    AppRoutes.waitingQairawan => const QairawanRestaurantsScreen(),
    AppRoutes.waitingAqiq => const AqiqRestaurantsScreen(),
    AppRoutes.waitingRabie => const RabieRestaurantsScreen(),
    _ => const SplashScreen(),
  };
  return _screen(settings, page);
}
