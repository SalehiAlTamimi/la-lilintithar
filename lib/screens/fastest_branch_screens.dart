import 'package:material_ui/material_ui.dart';

import '../data/fastest_branch_data.dart';
import '../data/fastest_trucks.dart';
import '../data/favorite_store.dart';
import '../data/wait_place.dart';
import '../routes.dart';
import '../ui/place_star.dart';

const _cream = Color(0xFFF4F0E6);
const _ink = Color(0xFF17343A);

FastestEntry? fastestByName(String kind, String name) {
  final list = switch (kind) {
    'cafes' => fastestCafes,
    'trucks' => fastestTrucks,
    _ => fastestRestaurants,
  };
  for (final entry in list) {
    if (entry.name == name) return entry;
  }
  return null;
}

class FastestHubScreen extends StatelessWidget {
  const FastestHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
              children: [
                const Text('أسرع فرع', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: _ink)),
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerRight, child: _BackChip(onTap: () => Navigator.pop(context))),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                  decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(18)),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('وجهتك بالاسم، مو بالحي', textAlign: TextAlign.right, style: TextStyle(color: Color(0xFFD5E4E6), fontSize: 12)),
                      SizedBox(height: 8),
                      Text('اسم واحد،\nأحياء كثيرة.', textAlign: TextAlign.right, style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700, height: 1.25)),
                      SizedBox(height: 8),
                      Text(
                        'اختر المطعم أو المقهى، وشوف الأحياء اللي ذُكر فيها داخل التطبيق.',
                        textAlign: TextAlign.right,
                        style: TextStyle(color: Color(0xFFD5E4E6), fontSize: 13, height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Align(
                  alignment: Alignment.centerRight,
                  child: Text('وش ودّك تبحث عنه؟', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink)),
                ),
                const SizedBox(height: 10),
                _ChoiceCard(
                  number: '01',
                  title: 'المطاعم',
                  subtitle: '١٢٩ اسمًا مذكورًا في أكثر من حي',
                  onTap: () => Navigator.pushNamed(context, AppRoutes.fastestRestaurantIntro),
                ),
                const SizedBox(height: 8),
                _ChoiceCard(
                  number: '02',
                  title: 'المقاهي',
                  subtitle: '٩٣ اسمًا مذكورًا في أكثر من حي',
                  onTap: () => Navigator.pushNamed(context, AppRoutes.fastestCafeIntro),
                ),
                const SizedBox(height: 8),
                _ChoiceCard(
                  title: 'الفود تركس - المسار الحالي',
                  onTap: () => Navigator.pushNamed(context, AppRoutes.fastestTrucks),
                ),
                const SizedBox(height: 12),
                const Text(
                  'المقارنة بحسب ورود الأسماء في القوائم،\nوليست ترتيبًا للأقرب أو تأكيدًا للتشغيل الحالي.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Color(0xFF6E7A7C), height: 1.4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class FastestIntroScreen extends StatelessWidget {
  const FastestIntroScreen({super.key, required this.kind});

  final String kind;

  @override
  Widget build(BuildContext context) {
    final cafes = kind == 'cafes';
    final trucks = kind == 'trucks';
    final count = fastestTrucks.length;
    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
              children: [
                const Text('أسرع فرع', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: _ink)),
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerRight, child: _BackChip(onTap: () => Navigator.pop(context))),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                  decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(18)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(trucks ? 'دليل الفود تركس' : cafes ? 'دليل المقاهي' : 'دليل المطاعم', style: const TextStyle(color: Color(0xFFD5E4E6), fontSize: 13)),
                      const SizedBox(height: 8),
                      const Text('وين تلقاه؟', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Text(
                        trucks ? '$count اسمًا، وتحت كل اسم الشارع أو الحديقة المذكورة.' : cafes ? '٩٣ اسمًا ذُكر في أكثر من حي داخل التطبيق.' : '١٢٩ اسمًا ذُكر في أكثر من حي داخل التطبيق.',
                        textAlign: TextAlign.right,
                        style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4),
                      ),
                      const SizedBox(height: 8),
                      const Text('ابحث بالاسم بدل الحي', textAlign: TextAlign.right, style: TextStyle(color: Color(0xFFD5E4E6), fontSize: 13)),
                      const SizedBox(height: 6),
                      Text(
                        trucks
                            ? 'اضغط بحث، ثم مرّر قائمة الأسماء واضغط اسم العربة لتظهر لك أحيائها والشارع أو الحديقة.'
                            : cafes
                            ? 'اضغط بحث، ثم مرّر قائمة الأسماء واضغط اسم المقهى المقصود لتظهر لك كل أحيائه المذكورة.'
                            : 'اضغط بحث، ثم مرّر قائمة الأسماء واضغط اسم المطعم المقصود لتظهر لك كل أحيائه المذكورة.',
                        textAlign: TextAlign.right,
                        style: const TextStyle(color: Color(0xFFD5E4E6), fontSize: 13, height: 1.45),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _DarkButton(
                  label: trucks ? 'بحث في الفود تركس' : cafes ? 'بحث في المقاهي' : 'بحث في المطاعم',
                  onTap: () => Navigator.pushNamed(
                    context,
                    trucks ? AppRoutes.fastestTruckSearch : cafes ? AppRoutes.fastestCafeSearch : AppRoutes.fastestRestaurantSearch,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  trucks ? 'كل اسم تحته الشارع أو الحديقة المذكورة في قوائم الفود ترك.' : 'فقط الأسماء المذكورة في حيّين أو أكثر.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF6E7A7C)),
                ),
                const SizedBox(height: 4),
                const Text('تقدر ترجع وتختار اسمًا ثانيًا في أي وقت.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Color(0xFF6E7A7C))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class FastestSearchScreen extends StatelessWidget {
  const FastestSearchScreen({super.key, required this.kind});

  final String kind;

  @override
  Widget build(BuildContext context) {
    final cafes = kind == 'cafes';
    final trucks = kind == 'trucks';
    final entries = trucks ? fastestTrucks : cafes ? fastestCafes : fastestRestaurants;
    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: Column(
              children: [
                const SizedBox(height: 20),
                Text(trucks ? 'بحث الفود تركس' : cafes ? 'بحث المقاهي' : 'بحث المطاعم', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: _ink)),
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerRight, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: _BackChip(onTap: () => Navigator.pop(context)))),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text('اختر الاسم لعرض الأحياء المذكور فيها داخل التطبيق.', textAlign: TextAlign.right, style: TextStyle(fontSize: 13, color: _ink)),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text('بحسب ورود الاسم في القوائم', textAlign: TextAlign.right, style: TextStyle(fontSize: 12, color: Color(0xFF6E7A7C))),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    itemCount: entries.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      return Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => Navigator.pushNamed(context, AppRoutes.fastestName(kind, entry.name)),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(entry.name, textAlign: TextAlign.right, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink)),
                                const SizedBox(height: 2),
                                Text(entry.blurb, textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, color: Color(0xFF6E7A7C))),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class FastestNameScreen extends StatelessWidget {
  const FastestNameScreen({super.key, required this.kind, required this.name});

  final String kind;
  final String name;

  @override
  Widget build(BuildContext context) {
    final entry = fastestByName(kind, name);
    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                    children: [
                      const Text('أسرع فرع', textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: _ink)),
                      const SizedBox(height: 6),
                      Text(kind == 'trucks' ? 'دليل الفود تركس' : kind == 'cafes' ? 'دليل المقاهي' : 'دليل المطاعم', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Color(0xFF6E7A7C))),
                      const SizedBox(height: 10),
                      Text(name, textAlign: TextAlign.right, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: _ink)),
                      const SizedBox(height: 4),
                      Text(entry?.detail ?? '', textAlign: TextAlign.right, style: const TextStyle(fontSize: 14, color: _ink)),
                      const SizedBox(height: 8),
                      const Text('اسم واحد، وكل أحيائه في مكان واحد.', textAlign: TextAlign.right, style: TextStyle(fontSize: 13, color: _ink)),
                      const SizedBox(height: 10),
                      const Text('الأحياء المذكور فيها', textAlign: TextAlign.right, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink)),
                      const Text('هذه الأحياء من قوائم التطبيق، وليست مرتبة حسب المسافة.', textAlign: TextAlign.right, style: TextStyle(fontSize: 12, color: Color(0xFF6E7A7C), height: 1.4)),
                      const SizedBox(height: 10),
                      if (entry == null || entry.areas.isEmpty)
                        const Text('لا توجد أحياء منسوخة لهذا الاسم.', textAlign: TextAlign.right, style: TextStyle(fontSize: 13))
                      else
                        for (final area in entry.areas)
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                            child: Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () => openWait(
                                      context,
                                      WaitPlace(
                                        category: kind == 'trucks' ? 'فود تركس' : kind == 'cafes' ? 'مقاهي' : 'مطاعم',
                                        district: area.direction,
                                        neighborhood: area.neighborhood,
                                        placeName: name,
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                Text(area.neighborhood, textAlign: TextAlign.right, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink)),
                                if (area.note.isNotEmpty)
                                  Text(area.note, textAlign: TextAlign.right, style: const TextStyle(fontSize: 13, color: Color(0xFF6E7A7C))),
                                if (area.direction.isNotEmpty)
                                  Text(area.direction, textAlign: TextAlign.right, style: const TextStyle(fontSize: 13, color: Color(0xFF6E7A7C))),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                PlaceStar(
                                  place: FavoritePlace(
                                    category: kind == 'trucks' ? 'فود تركس' : kind == 'cafes' ? 'مقاهي' : 'مطاعم',
                                    district: area.direction,
                                    neighborhood: area.neighborhood,
                                    placeName: name,
                                  ),
                                ),
                              ],
                            ),
                          ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: _DarkButton(label: 'العودة للبحث', onTap: () => Navigator.pop(context)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BackChip extends StatelessWidget {
  const _BackChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text('رجوع', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _ink)),
        ),
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({required this.title, this.subtitle, this.number, this.onTap});

  final String title;
  final String? subtitle;
  final String? number;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              if (number != null)
                Text(number!, style: const TextStyle(fontSize: 13, color: Color(0xFF8A9496), fontWeight: FontWeight.w700)),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink)),
                  if (subtitle != null)
                    Text(subtitle!, style: const TextStyle(fontSize: 12, color: Color(0xFF6E7A7C))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DarkButton extends StatelessWidget {
  const _DarkButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _ink,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 48,
          child: Center(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700))),
        ),
      ),
    );
  }
}
