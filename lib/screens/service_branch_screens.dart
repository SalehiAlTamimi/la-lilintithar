import 'package:material_ui/material_ui.dart';

import '../data/catalog.dart';
import '../data/favorite_store.dart';
import '../data/service_branch_data.dart';
import '../data/snapshot_lists.dart';
import '../data/wait_place.dart';
import '../routes.dart';
import '../ui/flow_scaffold.dart';
import '../ui/place_star.dart';

class _WashPage {
  const _WashPage({required this.right, required this.left, this.wide = const []});

  final List<String> right;
  final List<String> left;
  final List<String> wide;
}

const _washPages = <_WashPage>[
  _WashPage(
    right: ['الخليج', 'العارض', 'الملقا', 'العقيق'],
    left: ['الشفا+المروة', 'عكاظ+ديراب', 'الياسمين+الصحافة', 'السويدي+الزهرة', 'الدار البيضاء'],
    wide: ['المصيف/المروج/الملك فهد/المرسلات', 'الربيع+النفل+الغدير+الوادي+الفلاح'],
  ),
  _WashPage(
    right: ['السعادة', 'العليا', 'الملك فيصل', 'اليرموك', 'ظهرة لبن'],
    left: ['الحمراء', 'النهضة', 'الشهداء', 'العوالي+طويق', 'عرقة'],
    wide: ['المحمدية/الرحمانية/المعذر الشمالي/أم الحمام'],
  ),
  _WashPage(
    right: ['النرجس', 'العريجاء', 'الورود', 'النسيم', 'الفيحاء', 'المعيزلة'],
    left: ['الروضة', 'السليمانية', 'المونسية', 'قرطبة', 'الرمال', 'القادسية'],
  ),
  _WashPage(
    right: ['الازدهار+المغرزات', 'التعاون', 'الريان', 'الربوة', 'القدس'],
    left: ['الأندلس', 'النزهة', 'السلام+المنار', 'حطين+الفيصلية', 'الجزيرة'],
  ),
];

/// One Figma board frame. The four phones are pages 1–4.
class WashBoardScreen extends StatelessWidget {
  const WashBoardScreen({super.key, required this.page});

  final int page;

  @override
  Widget build(BuildContext context) {
    final index = page.clamp(0, _washPages.length - 1);
    final board = _washPages[index];
    return _ServiceBoard(
      subtitle: 'مغاسل',
      page: index,
      pageCount: _washPages.length,
      onPage: (next) => Navigator.pushReplacementNamed(context, AppRoutes.washBoardPage(next)),
      right: board.right,
      left: board.left,
      wide: board.wide,
      onOpen: (label) => Navigator.pushNamed(context, AppRoutes.washPlace(label)),
    );
  }
}

class WashListScreen extends StatelessWidget {
  const WashListScreen({super.key, required this.label, this.page = 0});

  final String label;
  final int page;

  @override
  Widget build(BuildContext context) {
    final pages = snapshotWashPages[label] ?? const [SnapshotColumns([])];
    final index = page.clamp(0, pages.length - 1);
    return _ServiceList(
      heading: 'مغاسل',
      subtitle: label,
      note: 'ما ظهر على هدهد مابس',
      lines: pages[index].right,
      leftLines: pages[index].left,
      page: index,
      pageCount: pages.length,
      onPage: pages.length < 2 ? null : (next) => Navigator.pushReplacementNamed(context, AppRoutes.washPlace(label, next)),
      onPlace: (line) => openWait(context, WaitPlace(category: 'مغاسل السيارات', district: '', neighborhood: label, placeName: line)),
      placeOf: (line) => FavoritePlace(category: 'مغاسل السيارات', district: '', neighborhood: label, placeName: line),
    );
  }
}

class BarberHubScreen extends StatelessWidget {
  const BarberHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final names = barberLists.keys.toList();
    return _ServiceBoard(
      subtitle: 'حلاق',
      page: 0,
      pageCount: 1,
      right: [for (var i = 0; i < names.length; i += 2) names[i]],
      left: [for (var i = 1; i < names.length; i += 2) names[i]],
      onOpen: (name) => Navigator.pushNamed(context, AppRoutes.barberPlace(name)),
    );
  }
}

List<String> _once(List<String> lines, Set<String> seen) {
  final out = <String>[];
  for (final line in lines) {
    if (line.endsWith(':')) {
      out.add(line);
      continue;
    }
    if (seen.add(line)) out.add(line);
  }
  return out;
}

class BarberListScreen extends StatelessWidget {
  const BarberListScreen({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final columns = snapshotBarbers[name] ?? const SnapshotColumns([]);
    final seen = <String>{};
    return _ServiceList(
      heading: 'حلاق',
      subtitle: 'فروع $name حسب قوقل مابس',
      lines: _once(columns.right, seen),
      leftLines: _once(columns.left, seen),
      onPlace: (line) => openWait(context, WaitPlace(category: 'حلاقين', district: '', neighborhood: name, placeName: line)),
      placeOf: (line) => FavoritePlace(category: 'حلاقين', district: '', neighborhood: name, placeName: line),
    );
  }
}

/// Bank hub from the last snapshot: compact gray pills, dark-red رجاءً اختر
/// with no box, الانتظار large from mid-screen downward, small red بلاغ, green back.
class BankHubScreen extends StatelessWidget {
  const BankHubScreen({super.key});

  static const _hubRed = Color(0xFFB01C1C);
  static const _pillGray = Color(0xFFD6D6D6);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            height: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final height = constraints.maxHeight;
                return Stack(
                  children: [
                    Positioned(
                      left: 0,
                      top: height * 0.47,
                      child: const RotatedBox(
                        quarterTurns: 3,
                        child: Text(
                          'الانتظار',
                          style: TextStyle(fontSize: 72, fontWeight: FontWeight.w900, height: 0.95, color: Colors.black),
                        ),
                      ),
                    ),
                    const Positioned(
                      top: 42,
                      right: 0,
                      child: RotatedBox(
                        quarterTurns: 3,
                        child: Text(
                          'رجاءً اختر',
                          style: TextStyle(color: _hubRed, fontSize: 84, fontWeight: FontWeight.w800, height: 1),
                        ),
                      ),
                    ),
                    const Positioned(top: 8, right: 8, child: _HubReportDot()),
                    Positioned(
                      top: 88,
                      left: 0,
                      right: 0,
                      child: Column(
                        children: [
                          for (final label in bankHubLabels)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Material(
                                color: _pillGray,
                                borderRadius: BorderRadius.circular(20),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () => Navigator.pushNamed(context, AppRoutes.bankPlace(label.replaceAll('\n', ' '))),
                                  child: SizedBox(
                                    width: 108,
                                    height: 40,
                                    child: Center(
                                      child: Text(
                                        label,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontSize: 11, height: 1.15, fontWeight: FontWeight.w500, color: Colors.black),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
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
                            width: 72,
                            height: 64,
                            child: Directionality(
                              textDirection: TextDirection.ltr,
                              child: Icon(Icons.chevron_left, color: Colors.black, size: 34),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _HubReportDot extends StatelessWidget {
  const _HubReportDot();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BankHubScreen._hubRed,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => Navigator.pushNamed(context, AppRoutes.report),
        child: const SizedBox(
          width: 30,
          height: 30,
          child: Center(child: Text('بلاغ', style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w700))),
        ),
      ),
    );
  }
}

class TelecomHubScreen extends StatelessWidget {
  const TelecomHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'خدمات الإتصال',
                          textAlign: TextAlign.right,
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 12),
                      _TelecomBack(onTap: () => Navigator.pop(context)),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      const Icon(Icons.wifi, size: 42, color: Colors.black),
                      Expanded(
                        child: Column(
                          children: [
                            for (final company in telecomCompanies) ...[
                              Material(
                                color: const Color(0xFFD6D6D6),
                                borderRadius: BorderRadius.circular(20),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () => Navigator.pushNamed(context, AppRoutes.telecomCompany(company)),
                                  child: SizedBox(
                                    width: 148,
                                    height: 44,
                                    child: Center(
                                      child: Text(
                                        company,
                                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],
                          ],
                        ),
                      ),
                      const Icon(Icons.sports_esports, size: 42, color: Colors.black),
                    ],
                  ),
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

class TelecomNeighborhoodsScreen extends StatelessWidget {
  const TelecomNeighborhoodsScreen({super.key, required this.company});

  final String company;

  Color get _background {
    return switch (company) {
      'Mobile' => const Color(0xFF1A4578),
      'Zein' => const Color(0xFFC6E86A),
      _ => const Color(0xFFE4D4F7),
    };
  }

  bool get _onDark => company == 'Mobile';

  @override
  Widget build(BuildContext context) {
    final ink = _onDark ? Colors.white : Colors.black;
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(28, 28, 28, 28),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: _TelecomBack(onTap: () => Navigator.pop(context), color: ink),
                ),
                const SizedBox(height: 18),
                Text(
                  'الإنتظار',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 48, fontWeight: FontWeight.w800, height: 1, color: ink),
                ),
                const SizedBox(height: 8),
                Text(
                  company,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: ink),
                ),
                const SizedBox(height: 28),
                for (final neighborhood in telecomNeighborhoods)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => openWait(
                              context,
                              WaitPlace(category: 'خدمات الإتصال', district: '', neighborhood: neighborhood, placeName: company),
                            ),
                            child: Text(
                              neighborhood,
                              textAlign: TextAlign.right,
                              style: TextStyle(fontSize: 16, height: 1.3, color: ink),
                            ),
                          ),
                        ),
                        PlaceStar(
                          place: FavoritePlace(category: 'خدمات الإتصال', district: '', neighborhood: neighborhood, placeName: company),
                        ),
                      ],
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

class _TelecomBack extends StatelessWidget {
  const _TelecomBack({required this.onTap, this.color = Colors.black});

  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(color: Color(0xFFD0D0D0), shape: BoxShape.circle),
            child: const Directionality(
              textDirection: TextDirection.ltr,
              child: Icon(Icons.chevron_left, size: 20, color: Colors.black),
            ),
          ),
          const SizedBox(width: 4),
          Text('رجوع', style: TextStyle(fontSize: 14, color: color)),
        ],
      ),
    );
  }
}

class BankListScreen extends StatelessWidget {
  const BankListScreen({super.key, required this.name, this.page = 0});

  final String name;
  final int page;

  @override
  Widget build(BuildContext context) {
    final pages = snapshotBankPages[bankStorageKey(name)] ?? const [SnapshotColumns([])];
    final index = page.clamp(0, pages.length - 1);
    return _ServiceList(
      heading: 'بنوك',
      subtitle: name,
      lines: pages[index].right,
      leftLines: pages[index].left,
      page: index,
      pageCount: pages.length,
      onPage: pages.length < 2 ? null : (next) => Navigator.pushReplacementNamed(context, AppRoutes.bankPlace(name, next)),
      onPlace: (line) => openWait(context, WaitPlace(category: 'مصارف وبنوك', district: '', neighborhood: line, placeName: name)),
      placeOf: (line) => FavoritePlace(category: 'مصارف وبنوك', district: '', neighborhood: line, placeName: name),
    );
  }
}

class _ServiceBoard extends StatelessWidget {
  const _ServiceBoard({
    required this.subtitle,
    required this.page,
    required this.pageCount,
    required this.right,
    required this.left,
    required this.onOpen,
    this.wide = const [],
    this.onPage,
  });

  final String subtitle;
  final int page;
  final int pageCount;
  final List<String> right;
  final List<String> left;
  final List<String> wide;
  final ValueChanged<String> onOpen;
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
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 80),
                  children: [
                    const Text(
                      'الانتظار',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                    if (pageCount > 1) ...[
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < pageCount; i++) ...[
                            if (i > 0) const SizedBox(width: 18),
                            GestureDetector(
                              onTap: onPage == null ? null : () => onPage!(i),
                              child: Container(
                                width: 42,
                                height: 26,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: i == page ? const Color(0xFF1E8F38) : kFlowGreen,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _NameColumn(names: right, onOpen: onOpen)),
                        const SizedBox(width: 12),
                        Expanded(child: _NameColumn(names: left, onOpen: onOpen)),
                      ],
                    ),
                    for (final name in wide) ...[
                      const SizedBox(height: 10),
                      _NameButton(label: name, onTap: () => onOpen(name)),
                    ],
                  ],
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

class _NameColumn extends StatelessWidget {
  const _NameColumn({required this.names, required this.onOpen});

  final List<String> names;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final name in names) ...[
          _NameButton(label: name, onTap: () => onOpen(name)),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _NameButton extends StatelessWidget {
  const _NameButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kFlowGreen,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 40),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

class _ListLine extends StatelessWidget {
  const _ListLine(this.line, {this.onTap, this.place});

  final String line;
  final VoidCallback? onTap;
  final FavoritePlace? place;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTap,
              child: Text(
                line,
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.35, color: _lineColor(line)),
              ),
            ),
          ),
          if (place != null) PlaceStar(place: place!),
        ],
      ),
    );
  }
}

class _ServiceList extends StatelessWidget {
  const _ServiceList({
    required this.heading,
    required this.subtitle,
    required this.lines,
    this.leftLines = const [],
    this.note,
    this.page = 0,
    this.pageCount = 1,
    this.onPage,
    this.onPlace,
    this.placeOf,
  });

  final String heading;
  final String subtitle;
  final String? note;
  final List<String> lines;
  final List<String> leftLines;
  final int page;
  final int pageCount;
  final ValueChanged<int>? onPage;
  final ValueChanged<String>? onPlace;
  final FavoritePlace Function(String line)? placeOf;

  bool _opens(String line) => onPlace != null && !_lineIsStreet(line) && !_lineIsNote(line);

  Widget _line(String line) {
    final opens = _opens(line);
    return _ListLine(line, onTap: opens ? () => onPlace!(line) : null, place: opens ? placeOf?.call(line) : null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SizedBox(
                width: 402,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(22, 36, 22, 88),
                  children: [
                    const Text(
                      'الانتظار',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.1),
                    ),
                    const SizedBox(height: 20),
                    Text(heading, textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.1)),
                    if (pageCount > 1) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < pageCount; i++) ...[
                            if (i > 0) const SizedBox(width: 12),
                            GestureDetector(
                              onTap: onPage == null ? null : () => onPage!(i),
                              child: Container(
                                width: 36,
                                height: 24,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: i == page ? const Color(0xFF1E8F38) : kFlowGreen,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                    if (note != null) ...[
                      const SizedBox(height: 10),
                      Text(note!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, height: 1.35, color: Color(0xFF8A8A8A))),
                    ],
                    const SizedBox(height: 4),
                    Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, height: 1.35, color: Color(0xFF6F6F6F))),
                    const SizedBox(height: 18),
                    if (leftLines.isEmpty)
                      for (final line in _visibleLines(lines)) _line(line)
                    else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: Column(children: [for (final line in _visibleLines(lines)) _line(line)])),
                          const SizedBox(width: 16),
                          Expanded(child: Column(children: [for (final line in _visibleLines(leftLines)) _line(line)])),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 402,
                child: Padding(
                  padding: EdgeInsets.only(top: 8, right: 50),
                  child: Align(alignment: Alignment.topRight, child: HomeReturnChip()),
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

const _streetGray = Color(0xFF8A8A8A);
const _noteRed = Color(0xFFA32626);

bool _lineIsStreet(String line) => line.endsWith(':');

bool _lineIsNote(String line) => line.startsWith('ملاحظة') || line.startsWith('بقضية') || line.startsWith('غسل التقليدي');

Color _lineColor(String line) {
  if (_lineIsNote(line)) return _noteRed;
  if (_lineIsStreet(line)) return _streetGray;
  return Colors.black;
}

/// The frames show the water note once, in red, then the shops continue.
List<String> _visibleLines(List<String> lines) {
  final out = <String>[];
  var inNote = false;
  var noteClosed = false;
  for (final line in lines) {
    if (line.startsWith('ملاحظة')) {
      if (inNote || noteClosed) continue;
      inNote = true;
      out.add(line);
      continue;
    }
    if (line.startsWith('بقضية') || line.startsWith('غسل التقليدي')) {
      if (!inNote) continue;
      out.add(line);
      if (line.startsWith('بقضية')) {
        inNote = false;
        noteClosed = true;
      }
      continue;
    }
    if (inNote) {
      inNote = false;
      noteClosed = true;
    }
    out.add(line);
  }
  return out;
}

class CivicHubScreen extends StatelessWidget {
  const CivicHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          civicCategory,
                          textAlign: TextAlign.right,
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 12),
                      _TelecomBack(onTap: () => Navigator.pop(context)),
                    ],
                  ),
                  const SizedBox(height: 28),
                  for (final name in civicServices) ...[
                    Material(
                      color: const Color(0xFFD6D6D6),
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => Navigator.pushNamed(context, AppRoutes.civicService(name)),
                        child: SizedBox(
                          width: 220,
                          height: 44,
                          child: Center(
                            child: Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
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

class CivicDirectionsScreen extends StatelessWidget {
  const CivicDirectionsScreen({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(28, 28, 28, 28),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: _TelecomBack(onTap: () => Navigator.pop(context)),
                ),
                const SizedBox(height: 18),
                const Text(
                  'الإنتظار',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 48, fontWeight: FontWeight.w800, height: 1),
                ),
                const SizedBox(height: 8),
                Text(name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                const Text(
                  'اختر الاتجاه',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Color(0xFF6B6B6B)),
                ),
                const SizedBox(height: 28),
                for (final direction in riyadhDirections)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => openWait(
                              context,
                              WaitPlace(category: civicCategory, district: '', neighborhood: direction, placeName: name),
                            ),
                            child: Text(direction, textAlign: TextAlign.right, style: const TextStyle(fontSize: 16, height: 1.3)),
                          ),
                        ),
                        PlaceStar(
                          place: FavoritePlace(category: civicCategory, district: '', neighborhood: direction, placeName: name),
                        ),
                      ],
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
