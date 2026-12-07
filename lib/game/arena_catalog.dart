enum CardKind { fighter, turret, spawner, spell }

enum CardAbility {
  lunge,
  pierce,
  knockback,
  slow,
  taunt,
  splash,
  slam,
  root,
  firstStrike,
  auraHaste,
  doubleHit,
  burn,
  warDrum,
  guard,
  dissonance,
  longRange,
  moon,
  star,
  bowSlow,
  cannonSplash,
  spawnSwallow,
  spawnPaper,
  heal,
}

class ArenaCard {
  const ArenaCard({
    required this.id,
    required this.nameAr,
    required this.story,
    required this.abilityName,
    required this.abilityText,
    required this.targetsAr,
    required this.kind,
    required this.ability,
    required this.ki,
    required this.hp,
    required this.damage,
    required this.speed,
    required this.range,
    required this.hit,
    this.price = 0,
    this.exclusive = false,
    this.heal = 0,
    this.radius = 0,
  });

  final String id;
  final String nameAr;
  final String story;
  final String abilityName;
  final String abilityText;
  final String targetsAr;
  final CardKind kind;
  final CardAbility ability;
  final int ki;
  final int hp;
  final int damage;
  final double speed;
  final double range;
  final double hit;
  final int price;
  final bool exclusive;
  final int heal;
  final double radius;

  String get asset => 'assets/arena/$id.png';
  bool get inShop => price > 0;
}

const double arenaKiMax = 10;
const double arenaKiPerSec = 1 / 1.4;
const double arenaStartKi = 5;
const double arenaMatchSeconds = 180;
const double arenaKingHp = 2400;
const double arenaRingHp = 1400;
const double arenaHealRadius = 9;
const int arenaHealAmount = 260;
/// Income and prices live here. A win is the main income. The daily gift is
/// half a win. The cheapest shop card costs four wins; the strongest costs eight.
/// Exclusives are not sold.
const int arenaWinCoins = 80;
const int arenaDailyCoins = 40;
const int arenaStartCoins = 80;
const int arenaDeckSize = 10;

class ArenaBannerArt {
  const ArenaBannerArt({required this.id, required this.nameAr, required this.asset});

  final String id;
  final String nameAr;
  final String asset;
}

const arenaBannerArts = <ArenaBannerArt>[
  ArenaBannerArt(id: 'pastel_sky', nameAr: 'سماء هادئة', asset: 'assets/arena/banners/01_pastel_sky.jpg'),
  ArenaBannerArt(id: 'starry_night', nameAr: 'ليل نجوم', asset: 'assets/arena/banners/02_starry_night.jpg'),
  ArenaBannerArt(id: 'najdi_pattern', nameAr: 'نقش نجدي', asset: 'assets/arena/banners/03_najdi_pattern.jpg'),
  ArenaBannerArt(id: 'sakura_petals', nameAr: 'بتلات ساكورا', asset: 'assets/arena/banners/04_sakura_petals.jpg'),
  ArenaBannerArt(id: 'minimal_moon', nameAr: 'هلال خفيف', asset: 'assets/arena/banners/05_minimal_moon.jpg'),
  ArenaBannerArt(id: 'ink_mountains', nameAr: 'جبال الحبر', asset: 'assets/arena/banners/06_ink_mountains.jpg'),
  ArenaBannerArt(id: 'neon_grid', nameAr: 'شبكة نور', asset: 'assets/arena/banners/07_neon_grid.jpg'),
  ArenaBannerArt(id: 'desert_dusk', nameAr: 'كثبان الغروب', asset: 'assets/arena/banners/08_desert_dusk.jpg'),
  ArenaBannerArt(id: 'palace_night', nameAr: 'ليل القصر', asset: 'assets/arena/banners/09_palace_night.jpg'),
  ArenaBannerArt(id: 'dawn_horizon', nameAr: 'أفق الفجر', asset: 'assets/arena/banners/10_dawn_horizon.jpg'),
];

ArenaBannerArt? arenaBannerArtById(String id) {
  for (final art in arenaBannerArts) {
    if (art.id == id) return art;
  }
  return null;
}

const arenaMottos = <String>[
  'ساحة بلا جسر',
  'الكي أسرع من الندم',
  'السور يسبق الملك',
  'حجر ثم تاج',
  'لا نهر بيننا',
  'صمت الوشاح',
  'نار هادئة',
  'خطوتان قبل السيف',
];

const arenaStarterDeck = <String>[
  'haru',
  'rino',
  'mira',
  'sora',
  'shin',
  'kaito',
  'hana',
  'bow',
  'nest',
  'dew',
];

const arenaBotDeck = <String>[
  'haru',
  'daichi',
  'mira',
  'sora',
  'kaito',
  'yuna',
  'cannon',
  'nest',
  'kumo',
  'dew',
];

const arenaCards = <ArenaCard>[
  ArenaCard(
    id: 'rino',
    nameAr: 'رينو',
    story: 'تعلّم القطع في سوق مسقوف، لا في مدرسة سيف. أول اندفاع له يسبق تفكير من يقابله.',
    abilityName: 'اندفاع القطع',
    abilityText: 'أول هجوم يضرب بقوة أكبر من ضرباته التالية.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.lunge,
    ki: 4,
    hp: 620,
    damage: 96,
    speed: 8.2,
    range: 2.8,
    hit: 1,
  ),
  ArenaCard(
    id: 'mira',
    nameAr: 'ميرا',
    story: 'تربّي القوس فوق أسطح المخازن. سهمها يعبر الأول ثم يلمس من يقف خلفه.',
    abilityName: 'سهم ثاقب',
    abilityText: 'الإصابة تخترق الهدف وتؤذي خصماً قريباً خلفه.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.pierce,
    ki: 4,
    hp: 420,
    damage: 78,
    speed: 7,
    range: 9.5,
    hit: 1.05,
  ),
  ArenaCard(
    id: 'kaito',
    nameAr: 'كايتو',
    story: 'رمحه أطول من صبره. صدمة طرفه تُرجع الواقف خطوة إلى الوراء.',
    abilityName: 'صدمة الرمح',
    abilityText: 'كل إصابة تدفع الخصم بعيداً عن كايتو.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.knockback,
    ki: 5,
    hp: 740,
    damage: 100,
    speed: 7.2,
    range: 3.4,
    hit: 1.15,
  ),
  ArenaCard(
    id: 'yuna',
    nameAr: 'يونا',
    story: 'تخيط شريطاً على معطفها كلما أبطأت خطوة. أثرها أثقل على الأقدام من السيف.',
    abilityName: 'وشاح الإبطاء',
    abilityText: 'الإصابة تبطئ حركة الخصم لثوانٍ.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.slow,
    ki: 4,
    hp: 480,
    damage: 62,
    speed: 7.4,
    range: 8,
    hit: 1.1,
    price: 360,
  ),
  ArenaCard(
    id: 'haru',
    nameAr: 'هارو',
    story: 'درعه بحجم باب دكّان. من اقترب منه نسي الملك قليلاً والتفت إليه.',
    abilityName: 'جدار الجسد',
    abilityText: 'الخصوم القريبون يفضّلونه هدفاً على غيره.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.taunt,
    ki: 6,
    hp: 1380,
    damage: 72,
    speed: 5,
    range: 2.6,
    hit: 1.25,
  ),
  ArenaCard(
    id: 'sora',
    nameAr: 'سورا',
    story: 'تفتح كمّها فتتسع الضربة لمن حول الهدف. تحب الساحة لأنها بلا نهر.',
    abilityName: 'عاصفة صغيرة',
    abilityText: 'الضرر يصيب من يقف حول الهدف أيضاً.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.splash,
    ki: 5,
    hp: 460,
    damage: 70,
    speed: 6.8,
    range: 8.2,
    hit: 1.2,
  ),
  ArenaCard(
    id: 'daichi',
    nameAr: 'دايتشي',
    story: 'بنّاء هجر الجدار وصار يضرب الأرض. كل ثالثة ضربات تهزّ من يقف قريباً.',
    abilityName: 'ضربة الأرض',
    abilityText: 'كل ثالثة إصابات تنفجر حول الهدف.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.slam,
    ki: 6,
    hp: 980,
    damage: 130,
    speed: 5.4,
    range: 2.8,
    hit: 1.45,
    price: 640,
  ),
  ArenaCard(
    id: 'aoi',
    nameAr: 'أوي',
    story: 'لمستها باردة وقصيرة. القدم تثبت لحظة، ثم تعود إلى المشي.',
    abilityName: 'لمسة الصقيع',
    abilityText: 'الإصابة توقف حركة الخصم لحظة قصيرة.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.root,
    ki: 5,
    hp: 500,
    damage: 68,
    speed: 7.1,
    range: 7.6,
    hit: 1.15,
    price: 480,
  ),
  ArenaCard(
    id: 'shin',
    nameAr: 'شين',
    story: 'عدّاء الأسطح، لا يضع وشاح رأس مستعاراً من أحد. جرحه الأول أصدق من الذي بعده.',
    abilityName: 'الظل الأول',
    abilityText: 'سريع جداً، وأول هجوم أقوى من الباقي.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.firstStrike,
    ki: 3,
    hp: 340,
    damage: 80,
    speed: 12.5,
    range: 2.4,
    hit: 0.75,
  ),
  ArenaCard(
    id: 'hana',
    nameAr: 'هانا',
    story: 'قنديلها صغير، ومن يقف في نوره يضرب أسرع دون أن يرفع صوته.',
    abilityName: 'نور الحلفاء',
    abilityText: 'الحلفاء القريبون يهاجمون أسرع.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.auraHaste,
    ki: 4,
    hp: 520,
    damage: 48,
    speed: 7,
    range: 7.2,
    hit: 1.2,
  ),
  ArenaCard(
    id: 'ryo',
    nameAr: 'ريو',
    story: 'سيفان خفيفان ومعطف مغلق. لا يرى الضربة الواحدة كافية أبداً.',
    abilityName: 'ضربتان',
    abilityText: 'كل هجوم يتبعه ضرب أخف بعد لحظة.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.doubleHit,
    ki: 5,
    hp: 560,
    damage: 58,
    speed: 8.8,
    range: 2.6,
    hit: 0.85,
    price: 560,
  ),
  ArenaCard(
    id: 'nari',
    nameAr: 'ناري',
    story: 'معطفها يلامس الكاحل، والجمرة تبقى على من لمسته ثواني ثم تنطفئ.',
    abilityName: 'جمرة',
    abilityText: 'الإصابة تحرق الخصم تدريجياً لثوانٍ.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.burn,
    ki: 5,
    hp: 490,
    damage: 64,
    speed: 7.6,
    range: 7,
    hit: 1.15,
    price: 560,
  ),
  ArenaCard(
    id: 'toka',
    nameAr: 'توكا',
    story: 'طبله يميل الأرض لمن يمشي بجواره، فيسبقون خطوتهم دون أن يسألوا.',
    abilityName: 'إيقاع الزحف',
    abilityText: 'الحلفاء القريبون يتحركون أسرع.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.warDrum,
    ki: 4,
    hp: 640,
    damage: 55,
    speed: 6.6,
    range: 2.8,
    hit: 1.2,
    price: 400,
  ),
  ArenaCard(
    id: 'kumo',
    nameAr: 'كومو',
    story: 'مظلتها من ورق مزيّت. تحتها يخفّ المطر ويخفّ حدّ السيف معاً.',
    abilityName: 'مظلة الصد',
    abilityText: 'تتلقى ضرراً أقل من غيرها.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.guard,
    ki: 4,
    hp: 860,
    damage: 50,
    speed: 6.2,
    range: 2.6,
    hit: 1.15,
    price: 400,
  ),
  ArenaCard(
    id: 'ren',
    nameAr: 'رين',
    story: 'نايه يفسد إيقاع من يدخل دائرته. يبقى هادئاً حتى حين تخسر الساحة.',
    abilityName: 'نغمة الإرباك',
    abilityText: 'الخصوم القريبون يهاجمون أبطأ.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.dissonance,
    ki: 3,
    hp: 400,
    damage: 42,
    speed: 7.2,
    range: 8,
    hit: 1.25,
    price: 320,
  ),
  ArenaCard(
    id: 'mio',
    nameAr: 'ميو',
    story: 'طائرتها الورقية عالية، وسهمها يأتي من أبعد مما يتوقع الواقف في الساحة.',
    abilityName: 'خيط طويل',
    abilityText: 'مدى بعيد وضرر خفيف، تبقى خلف الصف.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.longRange,
    ki: 4,
    hp: 360,
    damage: 55,
    speed: 6.4,
    range: 13.5,
    hit: 1.3,
    price: 480,
  ),
  ArenaCard(
    id: 'yoru',
    nameAr: 'يورو',
    story: 'لا يُباع. يخرج من الصندوق الأحمر أحياناً. إذا سقط السور صار هلاله أثقل على الملك.',
    abilityName: 'هلال الصمت',
    abilityText: 'ضرره على الملك نفسه أعلى بعد انهيار السور.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.moon,
    ki: 7,
    hp: 760,
    damage: 115,
    speed: 8,
    range: 3,
    hit: 1.05,
    exclusive: true,
  ),
  ArenaCard(
    id: 'sena',
    nameAr: 'سينا',
    story: 'لا تُباع. قوسها الليلي يُسقط شظية صغيرة حول موضع الإصابة، كنجمة قصيرة العمر.',
    abilityName: 'نجمة ساقطة',
    abilityText: 'كل إصابة تؤذي من يقف حول الهدف.',
    targetsAr: 'وحدات ومبانٍ والملك',
    kind: CardKind.fighter,
    ability: CardAbility.star,
    ki: 7,
    hp: 430,
    damage: 100,
    speed: 6.6,
    range: 11,
    hit: 1.35,
    exclusive: true,
  ),
  ArenaCard(
    id: 'bow',
    nameAr: 'قوس الساحة',
    story: 'قوس مثبت على قاعدة حجر. يرمي من يقترب من الوحدات، فيلتفت الغاضبون إليه.',
    abilityName: 'سهم مثبت',
    abilityText: 'يطلق على الوحدات القريبة ويبطئها، ويجذب من يدنو منه.',
    targetsAr: 'وحدات قريبة، ويجذب العدوان',
    kind: CardKind.turret,
    ability: CardAbility.bowSlow,
    ki: 4,
    hp: 720,
    damage: 52,
    speed: 0,
    range: 10.5,
    hit: 0.9,
  ),
  ArenaCard(
    id: 'cannon',
    nameAr: 'مدفع الحصى',
    story: 'يطلق حصى الساحة في بقعة لا في نقطة. من يغضب منه يقترب فيصير هدفاً أوضح.',
    abilityName: 'حصى منتشر',
    abilityText: 'ضرر أعلى في مساحة صغيرة، ويجذب الوحدات القريبة.',
    targetsAr: 'وحدات قريبة، ويجذب العدوان',
    kind: CardKind.turret,
    ability: CardAbility.cannonSplash,
    ki: 5,
    hp: 860,
    damage: 90,
    speed: 0,
    range: 8.5,
    hit: 1.5,
    price: 640,
  ),
  ArenaCard(
    id: 'nest',
    nameAr: 'عش السنونو',
    story: 'طيور صغيرة تخرج تباعاً من العش وتسبق الخطو نحو الملك الآخر.',
    abilityName: 'سنونو متتابع',
    abilityText: 'يستدعي سنونو سريعاً هشاً بين فترة وأخرى.',
    targetsAr: 'مبنى يستدعي وحدات',
    kind: CardKind.spawner,
    ability: CardAbility.spawnSwallow,
    ki: 5,
    hp: 680,
    damage: 0,
    speed: 0,
    range: 0,
    hit: 2.6,
  ),
  ArenaCard(
    id: 'gate',
    nameAr: 'بوابة الورق',
    story: 'جنود مطويّون يخرجون من إطار خشبي. خطواتهم قصيرة وعددهم يزداد مع الوقت.',
    abilityName: 'جنود الورق',
    abilityText: 'يستدعي جنود ورق أبطأ وأصلب من السنونو.',
    targetsAr: 'مبنى يستدعي وحدات',
    kind: CardKind.spawner,
    ability: CardAbility.spawnPaper,
    ki: 5,
    hp: 760,
    damage: 0,
    speed: 0,
    range: 0,
    hit: 3.4,
    price: 560,
  ),
  ArenaCard(
    id: 'dew',
    nameAr: 'رذاذ الندى',
    story: 'دائرة تُسكب في نصفك فقط، النصف الأقرب إلى ملكك، ولا يجوز أن تخرج عنه.',
    abilityName: 'ندى النصف',
    abilityText: 'تشفي الحلفاء والملك داخل دائرة تبقى كلها في نصفك.',
    targetsAr: 'تعويذة، نصفك فقط',
    kind: CardKind.spell,
    ability: CardAbility.heal,
    ki: 3,
    hp: 0,
    damage: 0,
    speed: 0,
    range: 0,
    hit: 0,
    heal: arenaHealAmount,
    radius: arenaHealRadius,
  ),
];

final Map<String, ArenaCard> arenaById = {for (final card in arenaCards) card.id: card};

ArenaCard arenaCard(String id) => arenaById[id]!;

bool arenaNickOk(String value) => RegExp(r'^[A-Za-z0-9]{3,14}$').hasMatch(value);

int arenaDayKey(DateTime utc) => utc.year * 10000 + utc.month * 100 + utc.day;

String arenaDigits(num value, {int fraction = 0}) {
  final raw = fraction == 0 ? value.round().toString() : value.toStringAsFixed(fraction);
  const digits = '٠١٢٣٤٥٦٧٨٩';
  return raw.replaceAllMapped(RegExp(r'\d'), (m) => digits[int.parse(m[0]!)]);
}

Map<String, int> arenaStarterOwned() {
  return {for (final card in arenaCards) card.id: arenaStarterDeck.contains(card.id) ? 1 : 0};
}
