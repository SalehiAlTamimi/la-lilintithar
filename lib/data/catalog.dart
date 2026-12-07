class NamedPlace {
  const NamedPlace(this.name, this.areas, {this.note});

  final String name;
  final List<String> areas;
  final String? note;
}

const restaurants = <NamedPlace>[
  NamedPlace('البيك', ['العليا', 'النرجس', 'الملقا'], note: 'مذكور في 3 أحياء داخل التطبيق'),
  NamedPlace('ديرتي', ['حطين', 'الصحافة', 'الياسمين'], note: 'مذكور في 3 أحياء داخل التطبيق'),
  NamedPlace('ذا كارنيفور', ['العارض', 'النرجس'], note: 'مذكور في حيّين'),
  NamedPlace('شاورما مهلهل', ['الملز', 'العليا', 'النرجس'], note: 'مذكور في 3 أحياء داخل التطبيق'),
];

const cafes = <NamedPlace>[
  NamedPlace('عالم المقاهي', ['النرجس', 'الياسمين', 'الملقا'], note: 'مذكور في 3 أحياء داخل التطبيق'),
  NamedPlace('شاي سليم - فود ترك', ['العارض'], note: 'مذكور في حي واحد داخل القوائم'),
  NamedPlace('باريستا كوفي فود ترك', ['حطين', 'الصحافة'], note: 'مذكور في حيّين'),
];

const banks = <NamedPlace>[
  NamedPlace('البنك الأهلي السعودي', ['المونسية', 'قرطبة', 'العربية']),
  NamedPlace('بنك ميم', ['قرطبة (طريق الأمير عبدالرحمن بن مساعد بن حجاج)']),
  NamedPlace('مصرف الراجحي', ['قرطبة (شارع سعد بن زيد)', 'النرجس']),
  NamedPlace('بنك الرياض', ['العربية (طريق الفريق)']),
  NamedPlace('البنك العربي الوطني', ['الملز', 'العليا']),
  NamedPlace('مصرف الإنماء', ['الياسمين', 'حطين']),
  NamedPlace('البنك الفرنسي', ['السليمانية']),
  NamedPlace('بنك البلاد', ['النرجس', 'الملقا']),
  NamedPlace('بنك الإمارات دبي الوطني', ['العارض']),
];

const barberAreas = <String, List<String>>{
  'النرجس': ['حلاق مفهوم الجمال', 'حلاق أسعد اللحظات'],
  'المونسية': ['حلاق مفهوم الجمال'],
  'اليرموك': ['حلاق أسعد اللحظات'],
  'ظهرة لبن': ['حلاق مفهوم الجمال'],
};

const fastestBranches = <NamedPlace>[
  NamedPlace('ويستر', ['شمال الرياض', 'النرجس']),
  NamedPlace('ونديز', ['شمال الرياض', 'الياسمين']),
  NamedPlace('واد المحيط', ['شرق الرياض', 'قرطبة']),
  NamedPlace('هرفي', ['وسط الرياض', 'الملز']),
  NamedPlace('هامبرغيني', ['غرب الرياض', 'العريجاء']),
  NamedPlace('هارديز', ['شمال الرياض', 'حطين']),
  NamedPlace('ماكدونالدز', ['العليا', 'النرجس', 'الملقا']),
  NamedPlace('كنتاكي', ['شرق الرياض', 'اليرموك']),
  NamedPlace('كودو', ['وسط الرياض', 'السليمانية']),
  NamedPlace('ماما نورة', ['شمال الرياض', 'الصحافة']),
];

const riyadhDirections = [
  'شمال الرياض',
  'غرب الرياض',
  'شرق الرياض',
  'جنوب الرياض',
  'وسط الرياض',
];

/// Other-services chip on تحديثات الانتظار. Branches are the five directions.
const civicCategory = 'صيدليات وخدمات حكومية';

const civicServices = <String>[
  'النهدي',
  'الدواء',
  'الجوازات',
  'المرور',
  'الأحوال المدنية',
];

const telecomCompanies = ['STC', 'Mobile', 'Zein'];

const telecomNeighborhoods = <String>[
  'العليا',
  'السليمانية',
  'الملقا',
  'حطين',
  'العقيق',
  'الياسمين',
  'النرجس',
  'الصحافة',
  'قرطبة',
  'الروضة',
  'غرناطة',
  'النسيم',
  'الربوة',
  'الشفا',
  'السويدي',
  'العريجاء',
  'طويق',
  'الرمال',
  'المونسية',
  'النهضة',
];

/// Labels on the bank hub. A newline is only for the pill; the route drops it.
const bankHubLabels = <String>[
  'مصرف الراجحي',
  'البنك الأهلي\nالسعودي',
  'مصرف الإنماء',
  'بنك الرياض',
  'البنك العربي\nالوطني',
  'بنك البلاد',
  'بنك الأول',
  'البنك الفرنسي',
  'بنك الإمارات\nدبي الوطني',
  'بنك ميم',
  'بنك الكويت',
];

/// Snapshot key for a bank hub label. [name] is the route name, without newlines.
String bankStorageKey(String name) {
  return switch (name) {
    'بنك الكويت' => 'بنك الكويت الوطني',
    'البنك الفرنسي' => 'البنك السعودي الفرنسي',
    _ => name,
  };
}
