part of 'waiting_branch_screens.dart';

_Entry _cafe(String title, {List<String> lines = const [], bool star = true}) {
  return _Entry(
    title: title,
    outlineStar: star,
    lines: [
      for (final line in lines) _Line(line, green: line.startsWith('المصدر:')),
    ],
  );
}

class _CafePage extends StatelessWidget {
  const _CafePage({
    required this.neighborhood,
    required this.countLine,
    required this.restaurantRoute,
    required this.truckRoute,
    required this.entries,
    this.direction = 'شمال الرياض',
    this.boardRoute,
  });

  final String neighborhood;
  final String countLine;
  final String restaurantRoute;
  final String truckRoute;
  final List<_Entry> entries;
  final String direction;
  final String? boardRoute;

  @override
  Widget build(BuildContext context) {
    return _NeighborhoodList(
      neighborhood: neighborhood,
      direction: direction,
      boardRoute: boardRoute,
      sectionTitle: 'المقاهي',
      countLine: countLine,
      disclaimer: 'عناوين منشورة؛ ليست تأكيدًا للتشغيل الحالي.',
      onRestaurants: () => Navigator.pushReplacementNamed(context, restaurantRoute),
      onTrucks: () => Navigator.pushReplacementNamed(context, truckRoute),
      entries: entries,
    );
  }
}

class MalqaCafesScreen extends StatelessWidget {
  const MalqaCafesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _CafePage(
      neighborhood: 'الملقا',
      countLine: '39 مقهى • مراجعة المصادر: 28 نوفمبر 2026',
      restaurantRoute: AppRoutes.waitingMalqa,
      truckRoute: AppRoutes.waitingMalqaTrucks,
      entries: [
        _cafe('لاونج رد الزيارة', star: false, lines: [
          'حي الملقا، طريق الأمير محمد بن سعد بن عبدالعزيز',
          'المصدر: maps.yango.com',
        ]),
        _cafe('مقهى نقشات', star: false, lines: [
          'حي الملقا، وادي وج',
          'المصدر: maps.yango.com',
        ]),
        _cafe('ستاربكس - الإمام سعود بن فيصل', lines: [
          'Al Imam Saud Bin Faysal Road, Al Malqa, Riyadh',
          'المصدر: maps.yango.com',
        ]),
        _cafe('إنجويد'),
        _cafe('بيسمنترز'),
        _cafe('لاس كافيه'),
        _cafe('كيكسترز'),
        _cafe('محمصة جرن'),
        _cafe('أوكاوا'),
        _cafe('ديلي هابت'),
        _cafe('زميم'),
        _cafe('حصيل'),
        _cafe('كوفيكا'),
        _cafe('محمصة لومن'),
        _cafe('وكامي'),
        _cafe('نمق', lines: ['طريق أنس بن مالك']),
        _cafe('هانوفرين', lines: ['طريق أنس بن مالك']),
        _cafe('كيو لاونج', lines: ['طريق أنس بن مالك']),
        _cafe('عنوان القهوة', lines: ['طريق أنس بن مالك']),
        _cafe('كيان', lines: ['طريق أنس بن مالك']),
        _cafe('دوكة', lines: ['طريق أنس بن مالك']),
        _cafe('دانكن', lines: ['طريق أنس بن مالك']),
        _cafe('بيرو', lines: ['طريق أنس بن مالك']),
        _cafe('ناد', lines: ['طريق الأمير محمد بن سعد بن عبدالعزيز']),
        _cafe('دوز', lines: ['طريق أنس بن مالك']),
        _cafe('القهوة المقطرة', lines: ['طريق الملك سلمان']),
        _cafe('8oz', lines: ['طريق أنس بن مالك']),
        _cafe('شوقر هايف', lines: ['طريق أنس بن مالك']),
        _cafe('لوكيشن', lines: ['طريق أنس بن مالك']),
        _cafe('لوست', lines: ['طريق أنس بن مالك']),
        _cafe('حبرو', lines: ['طريق أنس بن مالك']),
        _cafe('ديفرنت', lines: ['طريق أنس بن مالك']),
        _cafe('اميليا', lines: ['طريق أنس بن مالك']),
        _cafe('كامبانيا دي كافيه', lines: ['طريق الملك سلمان']),
        _cafe('روستاريتا', lines: ['طريق أنس بن مالك']),
        _cafe('زنك', lines: ['طريق الأمير محمد بن سعد بن عبدالعزيز']),
        _cafe('روزا مغربي', lines: ['طريق الأمير محمد بن سعد بن عبدالعزيز']),
        _cafe('ثري كوفي', lines: ['طريق الملك سلمان']),
        _cafe('20g', lines: ['طريق الإمام سعود بن فيصل']),
      ],
    );
  }
}

class NarjisCafesScreen extends StatelessWidget {
  const NarjisCafesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _CafePage(
      neighborhood: 'النرجس',
      countLine: '30 مقهى • مراجعة المصادر: 28 نوفمبر 2026',
      restaurantRoute: AppRoutes.waitingNarjis,
      truckRoute: AppRoutes.waitingNarjisTrucks,
      entries: [
        _cafe('جذور مقهى', star: false, lines: [
          'حي النرجس، شارع أبي بكر الصديق',
          'المصدر: maps.yango.com',
        ]),
        _cafe('فابريكا دي كافيه', star: false, lines: [
          'حي النرجس، شارع منصور بن القاضي',
          'المصدر: maps.yango.com',
        ]),
        _cafe('كافي ٢٤'),
        _cafe('شاي أسيل'),
        _cafe('لايقر'),
        _cafe('دولسي دي كازا لاونج'),
        _cafe('كافيه مون لايت'),
        _cafe('كافيه ذا لاست كب'),
        _cafe('كافيه نمير'),
        _cafe('تشمني كافيه'),
        _cafe('قهوة بوح', lines: ['طريق عثمان بن عفان']),
        _cafe('بائع الشاي', lines: ['طريق عثمان بن عفان']),
        _cafe('الكنغر الذهبي', lines: ['طريق أبي بكر الصديق']),
        _cafe('بلاك جيد', lines: ['طريق أنس بن مالك']),
        _cafe('كريت', lines: ['طريق عثمان بن عفان']),
        _cafe('جغمه', lines: ['طريق أبي بكر الصديق']),
        _cafe('كويارد'),
        _cafe('وثبة', lines: ['شارع أنس بن مالك']),
        _cafe('سلال القهوة', lines: ['طريق أنس بن مالك']),
        _cafe('ديميتاس', lines: ['طريق أنس بن مالك']),
      ],
    );
  }
}

class AridCafesScreen extends StatelessWidget {
  const AridCafesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _CafePage(
      neighborhood: 'العارض',
      countLine: '14 مقهى • مراجعة المصادر: 15 نوفمبر 2026',
      restaurantRoute: AppRoutes.waitingArid,
      truckRoute: AppRoutes.waitingAridTrucks,
      entries: [
        _cafe('عنوان القهوة', star: false, lines: [
          'حي العارض، شارع أبي بكر الصديق',
          'المصدر: maps.yango.com',
        ]),
        _cafe('تي لاب', star: false, lines: [
          'حي العارض، شارع القاسم بن يوسف السبتي',
          'المصدر: maps.yango.com',
        ]),
        _cafe('بارنز - الملك عبدالعزيز 1165', lines: [
          'King Abdulaziz, Al Arid, Riyadh',
          'المصدر: barns.com.sa',
        ]),
        _cafe('درايف كوفي - العارض 2، فرع 63', lines: [
          'VJX9+JCC, Al Aarid, Riyadh 13342',
          'المصدر: linktr.ee',
        ]),
        _cafe('موطن زمان'),
        _cafe('إيكرز'),
        _cafe('كيونك'),
        _cafe('نوفيك'),
        _cafe('ديوانية العرب'),
        _cafe('بن معروف'),
        _cafe('كيوف'),
        _cafe('أوتسيت'),
        _cafe('حذق'),
      ],
    );
  }
}

class HittinCafesScreen extends StatelessWidget {
  const HittinCafesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _CafePage(
      neighborhood: 'حطين',
      countLine: '28 مقهى • مراجعة المصادر: 28 نوفمبر 2026',
      restaurantRoute: AppRoutes.waitingHittin,
      truckRoute: AppRoutes.waitingHittinTrucks,
      entries: [
        _cafe('نوك كافيه ومحمصة', star: false, lines: [
          'حي حطين، طريق الملك خالد',
          'المصدر: maps.yango.com',
        ]),
        _cafe('ستاربكس', lines: [
          'King Khalid Road, Hiteen District, Riyadh; RRHA7807',
          'المصدر: maps.yango.com',
        ]),
        _cafe('ستاربكس - البوليفارد، حطين', lines: [
          'The Boulevard Riyadh, Hiteen District, Riyadh',
          'دخول الجمهور غير مؤكد؛ لا رقم شارع منشور.',
          'المصدر: maps.yango.com',
        ]),
        _cafe('كافيه ليلو'),
        _cafe('تيم هورتنز'),
        _cafe('أرتشي'),
        _cafe('كلتورا'),
        _cafe('أوبنيون'),
        _cafe('أولين'),
        _cafe('دابو'),
        _cafe('ديار بيكري'),
        _cafe('قهوة قمرية'),
        _cafe('كوين آن'),
        _cafe('بيت التحميص', lines: ['طريق الأمير محمد بن سلمان']),
        _cafe('لين وليان', lines: ['طريق الأمير محمد بن سلمان']),
        _cafe('الجياد', lines: ['طريق الأمير محمد بن سلمان']),
        _cafe('بساط', lines: ['طريق الأمير محمد بن سلمان']),
        _cafe('المسافر', lines: ['طريق الأمير محمد بن سلمان']),
        _cafe('ون كيه', lines: ['شارع اللؤلؤة']),
        _cafe('كوفي بلانيت', lines: ['شارع اللؤلؤة']),
        _cafe('د. كيف', lines: ['طريق الأمير تركي الأول، حطين بلازا']),
        _cafe('جذور البن', lines: ['طريق الأمير محمد بن سلمان']),
        _cafe('لاكور', lines: ['طريق الأمير تركي الأول']),
        _cafe('شغف', lines: ['شارع المحلة']),
        _cafe('كوتزل', lines: ['شارع الأمير فيصل بن عبدالله']),
        _cafe('لي دور', lines: ['طريق الأمير تركي الأول']),
        _cafe('بيك كافيه', lines: ['طريق الأمير محمد بن سلمان']),
        _cafe('كويارد', lines: ['شارع الأمير فيصل بن عبدالله، مجمع صدق']),
      ],
    );
  }
}

class SahafaCafesScreen extends StatelessWidget {
  const SahafaCafesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _CafePage(
      neighborhood: 'الصحافة',
      countLine: '10 مقهى • مراجعة المصادر: 15 نوفمبر 2026',
      restaurantRoute: AppRoutes.waitingSahafa,
      truckRoute: AppRoutes.waitingSahafaTrucks,
      entries: [
        _cafe('بارنز - الصحافة 1004', lines: [
          'Imam Saud Bin Faisal Road, Petroli Station, Al Sahafa, Riyadh',
          'المصدر: barns.com.sa',
        ]),
        _cafe('درايف كوفي - الصحافة، فرع 16', lines: [
          'الأمير سلمان بن محمد بن سعود، الصحافة، الرياض 7415',
          'الرقم الإضافي 3777؛ 13321',
          'المصدر: linktr.ee',
        ]),
        _cafe('تيم هورتنز', lines: [
          'حي الصحافة، مستشفى السعودي الألماني',
          'المصدر: timhortonsgcc.com',
        ]),
        _cafe('Y97 Specialty Coffee'),
        _cafe('تيم للقهوة المختصة'),
        _cafe('جيرة'),
        _cafe('حكوة', lines: [
          'حي الصحافة، شارع القاسم بن محمد',
          'المصدر: maps.yango.com',
        ]),
        _cafe('قهوة أرا'),
        _cafe('ريكس'),
        _cafe('غمار'),
      ],
    );
  }
}

class GhadeerCafesScreen extends StatelessWidget {
  const GhadeerCafesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _CafePage(
      neighborhood: 'الغدير',
      countLine: '10 مقهى • مراجعة المصادر: 15 نوفمبر 2026',
      restaurantRoute: AppRoutes.waitingGhadeer,
      truckRoute: AppRoutes.waitingGhadeerTrucks,
      entries: [
        _cafe('مولتن - Molten', star: false, lines: [
          'حي الغدير',
          'المصدر: ask-layla.com',
        ]),
        _cafe('ستاربكس - سوق الجزيرة، الغدير', lines: [
          'Jazeera Market, Al Ghadeer, Riyadh',
          'المصدر: locations.starbucks.sa',
        ]),
        _cafe('درايف كوفي - الغدير، فرع 47', lines: [
          'QMC2+PW, Al Ghadir, Riyadh 13311',
          'المصدر: linktr.ee',
        ]),
        _cafe('ULICA Specialty Coffee'),
        _cafe('برسك'),
        _cafe('غندورة'),
        _cafe('كلاود ناينتي لاونج'),
        _cafe('سليك'),
        _cafe('سبيريت كافيه'),
        _cafe('كلتورا'),
      ],
    );
  }
}

class QairawanCafesScreen extends StatelessWidget {
  const QairawanCafesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _CafePage(
      neighborhood: 'القيروان',
      countLine: '12 مقهى • مراجعة المصادر: 15 نوفمبر 2026',
      restaurantRoute: AppRoutes.waitingQairawan,
      truckRoute: AppRoutes.waitingQairawanTrucks,
      entries: [
        _cafe('ستاربكس - طريق الملك سلمان، القيروان', lines: [
          'King Salman Road, Al Qairawan, Riyadh',
          'المصدر: locations.starbucks.sa',
        ]),
        _cafe('درايف كوفي - القيروان، فرع 35', lines: [
          'RHHG+W6J, Al Qirawan, Riyadh 13532',
          'المصدر: linktr.ee',
        ]),
        _cafe('أچاي'),
        _cafe('أشجار'),
        _cafe('سايبرس', lines: [
          'حي القيروان، شارع الشيخ عبدالله بن جبرين',
          'المصدر: cafesriyadh.com',
        ]),
        _cafe('فور'),
        _cafe('لابيت'),
        _cafe('كاف لاب'),
        _cafe('ناب'),
        _cafe('قهوة شمل'),
      ],
    );
  }
}

class AqiqCafesScreen extends StatelessWidget {
  const AqiqCafesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _CafePage(
      neighborhood: 'العقيق',
      countLine: '19 مقهى • مراجعة المصادر: 15 نوفمبر 2026',
      restaurantRoute: AppRoutes.waitingAqiq,
      truckRoute: AppRoutes.waitingAqiqTrucks,
      entries: [
        _cafe('سكلبتشر - Sculpture', star: false, lines: [
          'حي العقيق، شارع البحر المتوسط',
          'المصدر: maps.yango.com',
        ]),
        _cafe('شري كافيه - Coffee Shari', star: false, lines: [
          'حي العقيق، شارع البحر المتوسط',
          'المصدر: maps.yango.com',
        ]),
        _cafe('نورث كافيه'),
        _cafe('جوز كافيه'),
        _cafe('بيكولو كافيه'),
        _cafe('فوق كافيه'),
        _cafe('موطن زمان للقهوة العربية'),
        _cafe('قهوة رسم'),
        _cafe('كيو كافيه'),
        _cafe('لوجوت كافيه'),
        _cafe('تنفس لاونج'),
        _cafe('أشجار'),
        _cafe('تيم هورتنز'),
        _cafe('قهوة سكارف'),
        _cafe('آت كافيه'),
        _cafe('وجنة'),
        _cafe('وبر'),
        _cafe('ساج'),
        _cafe('خطوة جمل'),
      ],
    );
  }
}

class RabieCafesScreen extends StatelessWidget {
  const RabieCafesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _CafePage(
      neighborhood: 'الربيع',
      countLine: '10 مقهى • مراجعة المصادر: 15 نوفمبر 2026',
      restaurantRoute: AppRoutes.waitingRabie,
      truckRoute: AppRoutes.waitingRabieTrucks,
      entries: [
        _cafe('تيم هورتنز - علياء بلازا', star: false, lines: [
          'حي الربيع، علياء بلازا',
          'المصدر: timhortonsgcc.com',
        ]),
        _cafe('ستاربكس - عالية بلازا', lines: [
          'Inside Alia Plaza, Abi Bakr As Siddiq Road, Ar Rabi, Riyadh',
          'المصدر: daleeeel.com',
        ]),
        _cafe('محمصة ثري بين'),
        _cafe('آت'),
        _cafe('أورنيه', lines: [
          'حي الربيع، طريق الثمامة',
          'المصدر: aljazeeramaps.com',
        ]),
        _cafe('أشجار'),
        _cafe('كافا'),
        _cafe('وايت موستاش'),
        _cafe('وايلدفاير'),
        _cafe('بكوري'),
      ],
    );
  }
}
