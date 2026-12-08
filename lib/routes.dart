class AppRoutes {
  static const arena = '/arena';
  static const horror = '/horror';
  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const company = '/company';
  static const home = '/home';
  static const account = '/account';
  static const myUpdates = '/account/updates';
  static const privacy = '/account/privacy';
  static const deleteAccount = '/account/delete';
  static const wait = '/wait';
  static const waitUpdate = '/wait/update';
  static const adminLogs = '/admin/logs';
  static const waiting = '/waiting';
  static const restaurants = '/restaurants';
  static const restaurant = '/restaurants/place';
  static const cafes = '/cafes';
  static const cafe = '/cafes/place';
  static const banks = '/banks';
  static const bank = '/banks/place';
  static const barbers = '/barbers';
  static const barberArea = '/barbers/area';
  static const report = '/report';
  static const carWashes = '/car-washes';
  static const fastest = '/fastest';
  static const fastestPlace = '/fastest/place';
  static const fastestHub = '/fastest-branch';
  static const fastestRestaurantIntro = '/fastest-branch/restaurants/intro';
  static const fastestCafeIntro = '/fastest-branch/cafes/intro';
  static const fastestRestaurantSearch = '/fastest-branch/restaurants';
  static const fastestCafeSearch = '/fastest-branch/cafes';
  static const fastestTrucks = '/fastest-branch/trucks';
  static const fastestTruckSearch = '/fastest-branch/trucks/search';

  static String fastestName(String kind, String name) => '/fastest-branch/$kind/name/${Uri.encodeComponent(name)}';
  static const newRiyadh = '/new-riyadh';
  static const newRiyadhOpened = '/new-riyadh/opened';
  static const newRiyadhCategories = '/new-riyadh/categories';
  static const exampleRestaurant = '/new-riyadh/example-restaurant';
  static const goodTurkAlManal = '/new-riyadh/good-turk';
  static const exampleCafe = '/new-riyadh/example-cafe';
  static const limitedOffer = '/new-riyadh/limited-offer';
  static const discountOffers = '/new-riyadh/discount-offers';
  static const restaurantDiscount = '/new-riyadh/discount-restaurant';
  static const cafeDiscount = '/new-riyadh/discount-cafe';
  static const foodTruckDiscount = '/new-riyadh/discount-food-truck';
  static const perfumeDiscount = '/new-riyadh/discount-perfume';
  static const newOpening = '/new-riyadh/new-opening';
  static const newBrand = '/new-riyadh/new-brand';
  static const exampleProduct = '/new-riyadh/example-product';
  static const examplePerfume = '/new-riyadh/example-perfume';
  static const weeklyTrend = '/new-riyadh/weekly-trend';
  static const washBoard = '/waiting-updates/washes';
  static const barberHub = '/waiting-updates/barbers';
  static const bankHub = '/waiting-updates/banks';
  static const telecom = '/waiting-updates/telecom';
  static const civic = '/waiting-updates/civic';

  static String telecomCompany(String name) => '/waiting-updates/telecom/${Uri.encodeComponent(name)}';

  static String civicService(String name) => '/waiting-updates/civic/${Uri.encodeComponent(name)}';

  static String washBoardPage(int page) => page <= 0 ? washBoard : '/waiting-updates/washes/page/$page';

  static String washPlace(String label, [int page = 0]) {
    final base = '/waiting-updates/washes/place/${Uri.encodeComponent(label)}';
    return page <= 0 ? base : '$base/page/$page';
  }

  static String barberPlace(String name) => '/waiting-updates/barbers/place/${Uri.encodeComponent(name)}';

  static String bankPlace(String name, [int page = 0]) {
    final base = '/waiting-updates/banks/place/${Uri.encodeComponent(name)}';
    return page <= 0 ? base : '$base/page/$page';
  }

  static const signIn = '/sign-in';
  static const verifyEmail = '/verify-email';

  static const waitingUpdates = '/waiting-updates';
  static const waitingAreas = '/waiting-updates/areas';
  static const waitingNorth = '/waiting-updates/north';
  static const waitingWest = '/waiting-updates/west';
  static const waitingCentral = '/waiting-updates/central';
  static const waitingEast = '/waiting-updates/east';
  static const waitingSouth = '/waiting-updates/south';

  static String areaBoard(String slug) {
    return switch (slug) {
      'west' => waitingWest,
      'east' => waitingEast,
      'south' => waitingSouth,
      'central' => waitingCentral,
      _ => waitingNorth,
    };
  }

  static String areaPlace(String slug, String neighborhood, [String? kind]) {
    final place = Uri.encodeComponent(neighborhood);
    final base = '/waiting-updates/$slug/$place';
    return kind == null ? base : '$base/$kind';
  }
  static const waitingYasmin = '/waiting-updates/yasmin';
  static const waitingYasminCafes = '/waiting-updates/yasmin/cafes';
  static const waitingYasminTrucks = '/waiting-updates/yasmin/trucks';
  static const waitingMalqaCafes = '/waiting-updates/malqa/cafes';
  static const waitingNarjisCafes = '/waiting-updates/narjis/cafes';
  static const waitingAridCafes = '/waiting-updates/arid/cafes';
  static const waitingHittinCafes = '/waiting-updates/hittin/cafes';
  static const waitingSahafaCafes = '/waiting-updates/sahafa/cafes';
  static const waitingGhadeerCafes = '/waiting-updates/ghadeer/cafes';
  static const waitingQairawanCafes = '/waiting-updates/qairawan/cafes';
  static const waitingAqiqCafes = '/waiting-updates/aqiq/cafes';
  static const waitingRabieCafes = '/waiting-updates/rabie/cafes';
  static const waitingMalqaTrucks = '/waiting-updates/malqa/trucks';
  static const waitingNarjisTrucks = '/waiting-updates/narjis/trucks';
  static const waitingAridTrucks = '/waiting-updates/arid/trucks';
  static const waitingHittinTrucks = '/waiting-updates/hittin/trucks';
  static const waitingSahafaTrucks = '/waiting-updates/sahafa/trucks';
  static const waitingGhadeerTrucks = '/waiting-updates/ghadeer/trucks';
  static const waitingQairawanTrucks = '/waiting-updates/qairawan/trucks';
  static const waitingAqiqTrucks = '/waiting-updates/aqiq/trucks';
  static const waitingRabieTrucks = '/waiting-updates/rabie/trucks';
  static const waitingMalqa = '/waiting-updates/malqa';
  static const waitingNarjis = '/waiting-updates/narjis';
  static const waitingArid = '/waiting-updates/arid';
  static const waitingHittin = '/waiting-updates/hittin';
  static const waitingSahafa = '/waiting-updates/sahafa';
  static const waitingGhadeer = '/waiting-updates/ghadeer';
  static const waitingQairawan = '/waiting-updates/qairawan';
  static const waitingAqiq = '/waiting-updates/aqiq';
  static const waitingRabie = '/waiting-updates/rabie';
}
