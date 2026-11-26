import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/catalog.dart';
import '../data/favorite_store.dart';
import '../data/wait_place.dart';
import '../routes.dart';
import '../ui/flow_scaffold.dart';
import '../ui/place_star.dart';

class RestaurantsScreen extends StatelessWidget {
  const RestaurantsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _NameSearchScreen(
      title: 'بحث في المطاعم',
      intro: '١٢٥ اسمًا ذُكر في أكثر من حي داخل التطبيق.\nوجهتك بالاسم، مو بالحي',
      hint: 'ابحث بالاسم بدل الحي',
      places: restaurants,
      detailRoute: AppRoutes.restaurant,
    );
  }
}

class CafesScreen extends StatelessWidget {
  const CafesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _NameSearchScreen(
      title: 'بحث في المقاهي',
      intro: '٩٢ اسمًا ذُكر في أكثر من حي داخل التطبيق.\nاضغط بحث، ثم مرّر قائمة الأسماء واضغط اسم المقهى المقصود.',
      hint: 'ابحث بالاسم بدل الحي',
      places: cafes,
      detailRoute: AppRoutes.cafe,
    );
  }
}

class _NameSearchScreen extends StatefulWidget {
  const _NameSearchScreen({
    required this.title,
    required this.intro,
    required this.hint,
    required this.places,
    required this.detailRoute,
  });

  final String title;
  final String intro;
  final String hint;
  final List<NamedPlace> places;
  final String detailRoute;

  @override
  State<_NameSearchScreen> createState() => _NameSearchScreenState();
}

class _NameSearchScreenState extends State<_NameSearchScreen> {
  final _query = TextEditingController();
  String _text = '';

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = widget.places
        .where((place) => _text.isEmpty || place.name.contains(_text))
        .toList();
    return FlowScaffold(
      onBack: () => Navigator.pop(context),
      children: [
        FlowTitle(widget.title, size: 26),
        const SizedBox(height: 10),
        FlowBody(widget.intro),
        const SizedBox(height: 8),
        const FlowBody(
          'فقط الأسماء المذكورة في حيّين أو أكثر.\nتقدر ترجع وتختار اسمًا ثانيًا في أي وقت.',
        ),
        const SizedBox(height: 16),
        FlowField(controller: _query, hint: widget.hint),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => setState(() => _text = _query.text.trim()),
            child: const Text('بحث', style: TextStyle(color: Colors.black)),
          ),
        ),
        for (final place in shown)
          FlowTile(
            title: place.name,
            subtitle: place.note,
            onTap: () => Navigator.pushNamed(context, widget.detailRoute, arguments: place),
          ),
      ],
    );
  }
}

class PlaceAreasScreen extends StatelessWidget {
  const PlaceAreasScreen({super.key, required this.place, required this.heading, required this.category});

  final NamedPlace place;
  final String heading;
  final String category;

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      onBack: () => Navigator.pop(context),
      children: [
        FlowTitle(place.name, size: 26),
        const SizedBox(height: 8),
        FlowBody(heading),
        const SizedBox(height: 8),
        const FlowBody(
          'هذه الأحياء من قوائم التطبيق، وليست مرتبة حسب المسافة.\nالمقارنة بحسب ورود الأسماء في القوائم، وليست ترتيبًا للأقرب أو تأكيدًا للتشغيل الحالي.',
        ),
        const SizedBox(height: 16),
        const FlowBody('وين تلقاه؟', align: TextAlign.right),
        const SizedBox(height: 8),
        if (place.note != null) FlowBody(place.note!, align: TextAlign.right),
        const SizedBox(height: 12),
        for (final area in place.areas)
          Row(
            children: [
              Expanded(
                child: FlowTile(
                  title: area,
                  onTap: () => openWait(
                    context,
                    WaitPlace(category: category, district: '', neighborhood: area, placeName: place.name),
                  ),
                ),
              ),
              PlaceStar(place: FavoritePlace(category: category, district: '', neighborhood: area, placeName: place.name)),
            ],
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('العودة للبحث', style: TextStyle(color: Colors.black)),
        ),
      ],
    );
  }
}

class BanksScreen extends StatelessWidget {
  const BanksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      onBack: () => Navigator.pop(context),
      children: [
        const FlowTitle('بنوك'),
        const SizedBox(height: 8),
        const FlowBody('رجاءً اختر'),
        const SizedBox(height: 16),
        for (final bank in banks)
          FlowTile(
            title: bank.name,
            onTap: () => Navigator.pushNamed(context, AppRoutes.bank, arguments: bank),
          ),
      ],
    );
  }
}

class BarbersScreen extends StatelessWidget {
  const BarbersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      onBack: () => Navigator.pop(context),
      children: [
        const FlowTitle('حلاق'),
        const SizedBox(height: 8),
        const FlowBody('فروع النرجس حسب قوقل مابس'),
        const SizedBox(height: 16),
        for (final area in barberAreas.keys)
          FlowTile(
            title: 'فرع $area',
            onTap: () => Navigator.pushNamed(context, AppRoutes.barberArea, arguments: area),
          ),
        FlowTile(
          title: 'بلاغ',
          subtitle: 'وش رايق له اليوم؟',
          onTap: () => Navigator.pushNamed(context, AppRoutes.report),
        ),
      ],
    );
  }
}

class BarberAreaScreen extends StatelessWidget {
  const BarberAreaScreen({super.key, required this.area});

  final String area;

  @override
  Widget build(BuildContext context) {
    final names = barberAreas[area] ?? const <String>[];
    return FlowScaffold(
      onBack: () => Navigator.pop(context),
      children: [
        FlowTitle('فرع $area', size: 26),
        const SizedBox(height: 16),
        for (final name in names) FlowTile(title: name, onTap: () {}),
        FlowTile(
          title: 'بلاغ',
          onTap: () => Navigator.pushNamed(context, AppRoutes.report),
        ),
      ],
    );
  }
}

/// The orange بلاغ circle opens this frame. The address is the report channel.
class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key});

  static final _mail = Uri.parse('mailto:sa121212ha@gmail.com');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        '1 1\n0   0\n1 1\n1   1\n0 0\n1 1 1\n0 0\n10\n1 1\n0 0\n1',
                        style: TextStyle(fontSize: 13, height: 1.15, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        children: [
                          Container(
                            width: 168,
                            height: 168,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(color: Color(0xFFC62828), shape: BoxShape.circle),
                            padding: const EdgeInsets.all(16),
                            child: const Text(
                              'هل هناك\nمستخدم يتلاعب بالاوقات\nأم\nواجهت مشكلة\nتقنية\nرجاءً ابلغ عن ذلك!',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white, fontSize: 13, height: 1.35, fontWeight: FontWeight.w600),
                            ),
                          ),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Icon(Icons.add, color: Color(0xFF2F7FE0), size: 16),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                SelectableText(
                  'sa121212ha@gmail.com',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFFC62828)),
                  onTap: () => launchUrl(_mail),
                ),
                const SizedBox(height: 28),
                _ReportButton(
                  label: 'الرجوع للصفحة الرئيسة',
                  onTap: () => popToHome(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReportButton extends StatelessWidget {
  const _ReportButton({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kFlowGreen,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: 50,
          width: double.infinity,
          child: Center(
            child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
          ),
        ),
      ),
    );
  }
}

class FastestBranchScreen extends StatelessWidget {
  const FastestBranchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      onBack: () => Navigator.pop(context),
      children: [
        const FlowTitle('أسرع فرع'),
        const SizedBox(height: 8),
        const FlowBody('وجهتك بالاسم، مو بالحي\nاختر الاسم لعرض الأحياء المذكور فيها داخل التطبيق.'),
        const SizedBox(height: 16),
        for (final place in fastestBranches)
          FlowTile(
            title: place.name,
            subtitle: 'مطعم',
            onTap: () => Navigator.pushNamed(context, AppRoutes.fastestPlace, arguments: place),
          ),
      ],
    );
  }
}
