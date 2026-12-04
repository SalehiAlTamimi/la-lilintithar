part of 'waiting_branch_screens.dart';

class _TruckGroup {
  const _TruckGroup(this.heading, this.note, this.entries);

  final String heading;
  final String note;
  final List<_Entry> entries;
}

_Entry _truck(String title, List<String> lines) {
  return _Entry(
    title: title,
    outlineStar: true,
    lines: [
      for (final line in lines) _Line(line, green: line.startsWith('المصدر:')),
    ],
  );
}

List<_Entry> _withIndexedTrucks(
  String neighborhood,
  List<_Entry> registered,
  List<_Entry> previous,
  List<_Entry> seasonal,
  List<_Entry> gatherings,
) {
  final seen = {
    for (final entry in [...registered, ...previous, ...seasonal, ...gatherings]) entry.title,
  };
  final extra = <_Entry>[];
  for (final truck in fastestTrucks) {
    for (final area in truck.areas) {
      if (area.neighborhood != neighborhood || !seen.add(truck.name)) continue;
      final where = area.note.trim().isEmpty ? neighborhood : area.note.trim();
      extra.add(_truck(truck.name, [where]));
    }
  }
  return [...registered, ...extra];
}

class _FoodTruckPage extends StatelessWidget {
  const _FoodTruckPage({
    required this.neighborhood,
    required this.registeredCount,
    required this.previousCount,
    required this.seasonalCount,
    required this.gatheringCount,
    required this.onRestaurants,
    this.onCafes,
    this.direction = 'شمال الرياض',
    this.boardRoute,
    this.registered = const [],
    this.previous = const [],
    // ignore: unused_element_parameter
    this.seasonal = const [],
    this.gatherings = const [],
    this.emptyBody,
  });

  final String neighborhood;
  final String registeredCount;
  final String previousCount;
  final String seasonalCount;
  final String gatheringCount;
  final VoidCallback onRestaurants;
  final VoidCallback? onCafes;
  final String direction;
  final String? boardRoute;
  final List<_Entry> registered;
  final List<_Entry> previous;
  final List<_Entry> seasonal;
  final List<_Entry> gatherings;
  final List<String>? emptyBody;

  @override
  Widget build(BuildContext context) {
    final listed = _withIndexedTrucks(neighborhood, registered, previous, seasonal, gatherings);
    final groups = <_TruckGroup>[
      if (listed.isNotEmpty) _TruckGroup('عربات مسجلة', 'الموقع الحالي غير مؤكد', listed),
      if (previous.isNotEmpty) _TruckGroup('سجلات سابقة', 'يلزم التحقق', previous),
      if (seasonal.isNotEmpty) _TruckGroup('مشاركات موسمية سابقة', 'مهرجان ٢٠٢٣', seasonal),
      if (gatherings.isNotEmpty) _TruckGroup('مواقع تجمع العربات', 'ليست عربات فردية', gatherings),
    ];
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
                  child: Text('الانتظار', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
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
                      const _CategoryPill(number: '3', label: 'فود\nتركس'),
                      _CategoryPill(number: '2', label: 'مقاهي', onTap: onCafes),
                      _CategoryPill(number: '1', label: 'مطاعم', onTap: onRestaurants),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    children: [
                const Align(
                  alignment: Alignment.centerRight,
                  child: Text('الفود ترك', style: TextStyle(color: kFlowGreen, fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 6),
                Text(
                  'مسجلة: ${listed.length} | سابقة: ${previous.length} | موسمية: ${seasonal.length} | تجمعات: ${gatherings.length}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF6B6B6B)),
                ),
                const SizedBox(height: 2),
                const Text(
                  'المؤكدة الآن: 0 | 15 نوفمبر 2026',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Color(0xFF6B6B6B)),
                ),
                const SizedBox(height: 4),
                const Text(
                  'مواقع مسجلة وليست تأكيدًا لوجود العربات الآن.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Color(0xFF8A8A8A), height: 1.35),
                ),
                const SizedBox(height: 8),
                if (groups.isEmpty && emptyBody != null)
                  for (final line in emptyBody!)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(line, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(0xFF6B6B6B), height: 1.4)),
                    )
                else if (groups.isEmpty)
                  const Text(
                    'عربات مسجلة — الموقع الحالي غير مؤكد',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: kFlowGreen, fontWeight: FontWeight.w600),
                  ),
                const SizedBox(height: 10),
                for (final group in groups) ...[
                  Text(group.heading, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  Text(group.note, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Color(0xFF8A8A8A))),
                  const SizedBox(height: 8),
                  for (final entry in group.entries)
                    _EntryCard(entry: entry, category: 'فود تركس', district: direction, neighborhood: neighborhood),
                  const SizedBox(height: 8),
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

class YasminFoodTrucksScreen extends StatelessWidget {
  const YasminFoodTrucksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _FoodTruckPage(
      neighborhood: 'الياسمين',
      registeredCount: '2',
      previousCount: '0',
      seasonalCount: '0',
      gatheringCount: '1',
      onRestaurants: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingYasmin),
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingYasminCafes),
      registered: [
        _truck('سيارة ايسكريم فروزن برين', [
          'الياسمين؛ النقطة المسجلة: 24.830710, 46.647193',
          'ملف خرائط غير مؤرخ؛ موضع مسجل، وليس تأكيدًا لوجود السيارة الآن.',
          'المصدر: listah.io',
        ]),
        _truck('فود ترك N.ERF', [
          'أنس بن مالك؛ RAYA4178، الياسمين',
          'إدراج 2026؛ الحي بمطابقة العنوان 4178 مع خريطة المبنى، لا بتحقق ميداني. دبوس النشاط متعارض؛ الوجود الحالي غير مؤكد.',
          'المصدر: restaurantguru.com',
          'المصدر: maps.yango.com',
        ]),
      ],
      gatherings: [
        _truck('حديقة حي الياسمين', [
          'حي الياسمين؛ لا موضع وقوف دقيق منشور',
          'رواية مالك بتاريخ 19 مارس 2020 تذكر وقوف عربة حلويات قبل إغلاق مشروعه؛ اسم العربة غير منشور. موقع سابق فقط.',
          'المصدر: rattibha.com',
        ]),
      ],
    );
  }
}

class MalqaFoodTrucksScreen extends StatelessWidget {
  const MalqaFoodTrucksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _FoodTruckPage(
      neighborhood: 'الملقا',
      registeredCount: '2',
      previousCount: '2',
      seasonalCount: '0',
      gatheringCount: '1',
      onRestaurants: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingMalqa),
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingMalqaCafes),
      registered: [
        _truck('BROTHERS FRIES', [
          'طريق الإمام سعود بن فيصل، الملقا',
          'دليل محدث في يوليو 2025 ومراجعات تصف العربة؛ التشغيل الحالي غير مؤكد.',
          'المصدر: wanderlog.com',
        ]),
        _truck('سيارة ايسكريم فليفرز', [
          'طريق الأمير محمد بن سعد، الملقا',
          'ملف خرائط غير مؤرخ؛ الموقع الحالي غير مؤكد. سجل ظهرة لبن 2022 سابق فقط، ولا يُفترض فرعان متزامنان.',
          'المصدر: maps.yango.com',
        ]),
      ],
      previous: [
        _truck('ألوان الشاي / Tea Colors', [
          'طريق الأمير محمد بن سعد بن عبدالعزيز، الملقا',
          'رصد 10 نوفمبر 2021؛ المراجعات تصف تركًا صغيرًا. سجل سابق وليس تأكيدًا لوجوده الآن.',
          'المصدر: cafesriyadh.com',
        ]),
        _truck('فود ترك طبخ عائلي', [
          'شارع أنس بن مالك، الملقا',
          'اسم إدراج وصفي؛ مفهرس كمغلق نهائيًا. سجل سابق فقط؛ لا تشغيل مؤكد.',
          'المصدر: maps.yango.com',
        ]),
      ],
      gatherings: [
        _truck('عربات طعام شارع الخير', [
          'الملقا، الرياض 13522',
          'تجمع وارد في دليل أرشيفي غير مؤرخ؛ ليس عربة فردية، ولا قائمة تشغيل حالية.',
          'المصدر: www.mideastarchives.biz',
        ]),
      ],
    );
  }
}

class NarjisFoodTrucksScreen extends StatelessWidget {
  const NarjisFoodTrucksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _FoodTruckPage(
      neighborhood: 'النرجس',
      registeredCount: '3',
      previousCount: '0',
      seasonalCount: '0',
      gatheringCount: '2',
      onRestaurants: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingNarjis),
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingNarjisCafes),
      registered: [
        _truck('شارع طريف، النرجس', [
          'ملف خريطة غير مؤرخ يذكر العربة والحي صراحة؛ الوجود الحالي غير مؤكد.',
          'المصدر: yandex.com',
        ]),
        _truck('شارع سعود بن عبدالله جلوي، النرجس', [
          'ملف خرائط غير مؤرخ؛ ساعات العمل والوجود الحالي غير مؤكدين.',
          'المصدر: maps.yango.com',
        ]),
        _truck('فود ترك عريكة', [
          'شارع سعود بن عبدالله جلوي، النرجس',
          'اسم إدراج وصفي، لا علامة مستقلة مؤكدة؛ الموقع الحالي غير مؤكد.',
          'المصدر: maps.yango.com',
        ]),
      ],
      gatherings: [
        _truck('طريق فيصل بن بندر، النرجس', [
          'تجمع في دليل أرشيفي غير مؤرخ؛ لا أسماء مشغلين أو تشغيل حالي مؤكد.',
          'المصدر: www.mideastarchives.biz',
        ]),
        _truck('تك في ترك', [
          'حديقة الملتقى، النرجس',
          'إعلان أمانة الرياض في نوفمبر 2023؛ فعالية سابقة وليست تجمعًا دائمًا مؤكدًا.',
          'المصدر: ae.linkedin.com',
        ]),
      ],
    );
  }
}

class AridFoodTrucksScreen extends StatelessWidget {
  const AridFoodTrucksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _FoodTruckPage(
      neighborhood: 'العارض',
      registeredCount: '3',
      previousCount: '0',
      seasonalCount: '0',
      gatheringCount: '0',
      onRestaurants: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingArid),
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingAridCafes),
      registered: [
        _truck('فرايز', [
          'حي العارض؛ لم يحدد المصدر شارعًا',
          'مايو 2026: مصدر يذكر عربة بموقع العارض؛ الوجود الحالي غير مؤكد.',
          'المصدر: www.thisisriyadh.com',
        ]),
        _truck('شاي سليم - فود ترك', [
          'طريق الملك عبدالعزيز، العارض',
          'ملف خرائط غير مؤرخ؛ الوجود الحالي وساعات التشغيل غير مؤكدين.',
          'المصدر: maps.yango.com',
        ]),
        _truck('دومي / Domi', [
          'حي العارض؛ لا دبوس دقيق موثوق',
          'حساب المشروع يسمي فود ترك حي العارض. عنوان أمريكا المضمن خاطئ ومرفوض؛ الحي فقط مسجل، والوجود الحالي غير مؤكد.',
          'المصدر: linktr.ee',
        ]),
      ],
    );
  }
}

class QairawanFoodTrucksScreen extends StatelessWidget {
  const QairawanFoodTrucksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _FoodTruckPage(
      neighborhood: 'القيروان',
      registeredCount: '1',
      previousCount: '0',
      seasonalCount: '0',
      gatheringCount: '1',
      onRestaurants: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingQairawan),
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingQairawanCafes),
      registered: [
        _truck('سموكر / SMOKER', [
          'القيروان، شمال الرياض؛ لا شارع محدد',
          'زيارة منشورة 13 نوفمبر 2025 تصف فود ترك لحوم مدخنة؛ الموقع الحالي غير مؤكد.',
          'المصدر: kalamashii.com',
        ]),
      ],
      gatherings: [
        _truck('تجمع فود تركات الشمال', [
          'حي القيروان؛ لا شارع مؤكد',
          'دليل الحي يسمي التجمع ويعرض صورة مجمع عربات؛ القائمة الحالية غير معروفة.',
          'المصدر: sa.aqar.fm',
        ]),
      ],
    );
  }
}

class HittinFoodTrucksScreen extends StatelessWidget {
  const HittinFoodTrucksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _FoodTruckPage(
      neighborhood: 'حطين',
      registeredCount: '3',
      previousCount: '1',
      seasonalCount: '17',
      gatheringCount: '1',
      onRestaurants: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingHittin),
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingHittinCafes),
      registered: [
        _truck('سياره ايسكريم بدر حطين', [
          'حطين؛ النقطة المسجلة: 24.760574, 46.621251',
          'ملف خرائط غير مؤرخ؛ الوجود الحالي غير مؤكد.',
          'المصدر: listah.io',
        ]),
        _truck('شارع المحلة، حطين', [
          'اسم ملف خرائط غير مؤرخ؛ الوجود الحالي غير مؤكد.',
          'المصدر: maps.yango.com',
        ]),
        _truck('Al Khaldiyeh Hittin', [
          '، بحسب نص المصدر؛ لا دبوس دقيق',
          'نوفمبر 2024: وصف عربة بمطبخ وتنور؛ صياغة الموقع منشورة كما هي. الوجود الحالي غير مؤكد.',
          'المصدر: www.thisisriyadh.com',
        ]),
      ],
      previous: [
        _truck('هوم برجر / Home Burger', [
          'حطين، الرياض 13514',
          'أبريل 2021؛ المراجعات تصفه فود تراك. سجل سابق لا تأكيد تشغيل حالي.',
          'المصدر: cafesriyadh.com',
        ]),
      ],
      gatherings: [
        _truck('مهرجان الرياض للفود ترك / Food Trucks Park', [
          'حي حطين',
          'موقع موسمي 2023 فقط؛ المشاركات أدناه ليست فروعًا حالية. المصادر تختلف بين 21 و26 ديسمبر لبداية الفعالية.',
          'المصدر: whatsonsaudiarabia.com',
          'المصدر: www.arabnews.pk',
        ]),
      ],
    );
  }
}

class SahafaFoodTrucksScreen extends StatelessWidget {
  const SahafaFoodTrucksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _FoodTruckPage(
      neighborhood: 'الصحافة',
      registeredCount: '1',
      previousCount: '0',
      seasonalCount: '0',
      gatheringCount: '1',
      onRestaurants: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingSahafa),
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingSahafaCafes),
      registered: [
        _truck('عربة ايسكريم سمايل', [
          'طريق الإمام سعود بن فيصل، الصحافة',
          'ملف خرائط غير مؤرخ؛ الوجود الحالي غير مؤكد.',
          'المصدر: maps.yango.com',
        ]),
      ],
      gatherings: [
        _truck('طريق الملك فهد، الصحافة وفق دليل المكان', [
          'تجمع تاريخي بمراجعات 2017؛ الدبابيس متعارضة، ولا تأكيد للموقع أو التشغيل الحالي. لم تُنسب عرباته إلى الحي.',
          'المصدر: www.cybo.com',
          'المصدر: www.tripadvisor.com',
        ]),
      ],
    );
  }
}

class AqiqFoodTrucksScreen extends StatelessWidget {
  const AqiqFoodTrucksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _FoodTruckPage(
      neighborhood: 'العقيق',
      registeredCount: '1',
      previousCount: '1',
      seasonalCount: '0',
      gatheringCount: '1',
      onRestaurants: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingAqiq),
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingAqiqCafes),
      registered: [
        _truck('فود ترك إندومي', [
          'شارع التحلية، العقيق، الرياض 13515',
          'اسم إدراج وصفي في دليل مستمد من الخرائط؛ غير مؤرخ، والوجود الحالي غير مؤكد.',
          'المصدر: www.fhrsh.com',
        ]),
      ],
      previous: [
        _truck('طريق الملك فهد؛ العقيق في اسم الإدراج', [
          'سجل Foursquare بمراجعة قديمة تقارب 9 سنوات؛ طريق حدودي، ولا تأكيد للموقع أو التشغيل الحالي.',
          'المصدر: restaurantguru.com',
        ]),
      ],
      gatherings: [
        _truck('طريق الملك فهد، منطقة جسر العقيق', [
          'تجمع سابق؛ مراجعات قديمة تذكر اختفاء العربات. حدود الحي والوجود الحالي غير مؤكدين.',
          'المصدر: restaurantguru.com',
        ]),
      ],
    );
  }
}

class GhadeerFoodTrucksScreen extends StatelessWidget {
  const GhadeerFoodTrucksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _FoodTruckPage(
      neighborhood: 'الغدير',
      registeredCount: '0',
      previousCount: '0',
      seasonalCount: '0',
      gatheringCount: '1',
      onRestaurants: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingGhadeer),
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingGhadeerCafes),
      emptyBody: const [
        'لا توجد عربات مضافة لهذا الحي بعد.',
        'قد توجد عربات غير مدرجة؛ تُستكمل القائمة عند توفر أسماء ومواقع.',
      ],
      gatherings: [
        _truck('الملّاس / Al-Mlas', [
          'سوق الدار',
          'الغدير، مقابل كافد',
          'صفحة المنظم المفهرسة تصف ساحة فود ترك، 25 سبتمبر دون سنة. موقع فعالية فقط؛ الوجود الحالي غير مؤكد.',
          'المصدر: www.dulani.gov.sa',
        ]),
      ],
    );
  }
}

class RabieFoodTrucksScreen extends StatelessWidget {
  const RabieFoodTrucksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _FoodTruckPage(
      neighborhood: 'الربيع',
      registeredCount: '2',
      previousCount: '0',
      seasonalCount: '0',
      gatheringCount: '0',
      onRestaurants: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingRabie),
      onCafes: () => Navigator.pushReplacementNamed(context, AppRoutes.waitingRabieCafes),
      registered: [
        _truck('كليجز / Klijas', [
          'طريق الأمير محمد بن سلمان بن عبدالعزيز، الربيع',
          'يناير 2025: تقرير يصور العربة؛ الوجود الحالي غير مؤكد. Clegg تهجئة أخرى لنفس الإدراج، لا عربة إضافية.',
          'المصدر: www.listmag.com',
          'المصدر: maps.yango.com',
        ]),
        _truck('شاي جذوة / Jithwa Tea', [
          'طريق الأمير محمد بن سلمان، الربيع؛ قرب كليجز',
          'يناير 2025: تقرير مع صور العربة؛ الموقع والتشغيل الحالي غير مؤكدين.',
          'المصدر: www.listmag.com',
        ]),
      ],
    );
  }
}
