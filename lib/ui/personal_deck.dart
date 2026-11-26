import 'package:material_ui/material_ui.dart';

import '../data/favorite_store.dart';
import '../data/wait_place.dart';
import '../data/week_plan_store.dart';
import 'name_look.dart';
import 'place_star.dart';

/// Favorite card in front, week notebook behind it. Tap the card behind to bring it forward.
class PersonalDeck extends StatefulWidget {
  const PersonalDeck({super.key});

  @override
  State<PersonalDeck> createState() => _PersonalDeckState();
}

class _PersonalDeckState extends State<PersonalDeck> {
  var _week = false;

  @override
  void initState() {
    super.initState();
    FavoriteStore.instance.ensureLoaded();
    WeekPlanStore.instance.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    final favorite = _sheet(week: false, child: const _FavoriteCard());
    final week = _sheet(week: true, child: const _WeekCard());
    return Stack(children: _week ? [favorite, week] : [week, favorite]);
  }

  Widget _sheet({required bool week, required Widget child}) {
    final front = _week == week;
    return AnimatedPositioned(
      key: ValueKey(week),
      duration: const Duration(milliseconds: 460),
      curve: Curves.easeInOutCubic,
      top: front ? 0 : 14,
      bottom: front ? 34 : 0,
      left: front ? 0 : 22,
      right: front ? 14 : 0,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: front ? 0 : -0.22),
        duration: const Duration(milliseconds: 460),
        curve: Curves.easeInOutCubic,
        builder: (context, angle, sheet) {
          return Transform(
            alignment: Alignment.topCenter,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.002)
              ..rotateX(angle),
            child: sheet,
          );
        },
        child: GestureDetector(
          onTap: front ? (week ? _openPlanner : null) : () => setState(() => _week = week),
          child: child,
        ),
      ),
    );
  }

  Future<void> _openPlanner() async {
    await showDialog<void>(
      context: context,
      builder: (context) => const _WeekPlanner(),
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: FavoriteStore.instance,
      builder: (context, _) {
        final places = FavoriteStore.instance.places;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFD9D9D9)),
            boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 14, offset: Offset(0, 8))],
          ),
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topRight,
                      child: SizedBox(
                        width: constraints.maxWidth,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (final place in places)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: InkWell(
                                          onTap: () => openWait(context, place.wait),
                                          child: Text(
                                            place.neighborhood.isEmpty ? place.placeName : '${place.placeName} · ${place.neighborhood}',
                                            textAlign: TextAlign.right,
                                            style: placeNameStyle(place.placeName, size: 13),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      PlaceStar(place: place),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const ColoredBox(color: Color(0xFFD9D9D9), child: SizedBox(height: 18, width: double.infinity)),
            ],
          ),
        );
      },
    );
  }
}

class _WeekCard extends StatelessWidget {
  const _WeekCard();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: WeekPlanStore.instance,
      builder: (context, _) {
        return DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFFFF6E4),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: const Color(0xFF8D6E63)),
            boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 16, offset: Offset(0, 10))],
          ),
          child: Row(
            children: [
              const SizedBox(width: 8),
              Container(width: 2, color: const Color(0xFFD32F2F)),
              const SizedBox(width: 6),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      for (final day in weekDays) Expanded(child: _DayBand(day: day)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DayBand extends StatelessWidget {
  const _DayBand({required this.day});

  final String day;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 52,
          child: Text(day, textAlign: TextAlign.right, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF4E342E))),
        ),
        Expanded(
          child: Column(
            children: [
              Expanded(child: _Plot(day: day, slot: 'day', emoji: '☀️')),
              Expanded(child: _Plot(day: day, slot: 'night', emoji: '🌙')),
            ],
          ),
        ),
      ],
    );
  }
}

class _Plot extends StatelessWidget {
  const _Plot({required this.day, required this.slot, required this.emoji});

  final String day;
  final String slot;
  final String emoji;

  @override
  Widget build(BuildContext context) {
    final place = WeekPlanStore.instance.read(day, slot);
    final night = slot == 'night';
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 11)),
        const SizedBox(width: 4),
        Expanded(
          child: DecoratedBox(
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFD32F2F), width: 1.1))),
            child: Align(
              alignment: night ? Alignment.centerLeft : Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.only(left: night ? 10 : 0, right: night ? 0 : 4),
                child: Text(
                  place?.placeName ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: place == null ? const TextStyle(fontSize: 11) : placeNameStyle(place.placeName, size: 11),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WeekPlanner extends StatefulWidget {
  const _WeekPlanner();

  @override
  State<_WeekPlanner> createState() => _WeekPlannerState();
}

class _WeekPlannerState extends State<_WeekPlanner> {
  String? _day;
  String? _slot;

  @override
  Widget build(BuildContext context) {
    final favorites = FavoriteStore.instance.places;
    return AlertDialog(
      content: SizedBox(
        width: 280,
        child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_day == null) ...[
              const Text('اختر اليوم', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final day in weekDays)
                TextButton(onPressed: () => setState(() => _day = day), child: Text(day)),
            ] else if (_slot == null) ...[
              Text(_day!, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              TextButton(onPressed: () => setState(() => _slot = 'day'), child: Text('الصباح ☀️  ${_label(_day!, 'day')}')),
              TextButton(onPressed: () => setState(() => _slot = 'night'), child: Text('الليل 🌙  ${_label(_day!, 'night')}')),
              TextButton(onPressed: () => setState(() => _day = null), child: const Text('رجوع')),
            ] else ...[
              Text('$_day · ${_slot == 'day' ? 'الصباح' : 'الليل'}', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              if (favorites.isEmpty)
                const Text('أضف اسمًا بالنجمة أولاً', textAlign: TextAlign.center)
              else
                for (final place in favorites)
                  TextButton(
                    onPressed: () => _pick(place),
                    child: Text(place.neighborhood.isEmpty ? place.placeName : '${place.placeName} · ${place.neighborhood}', textAlign: TextAlign.center),
                  ),
              if (WeekPlanStore.instance.read(_day!, _slot!) != null)
                TextButton(
                  onPressed: () async {
                    await WeekPlanStore.instance.clear(_day!, _slot!);
                    if (!context.mounted) return;
                    Navigator.pop(context);
                  },
                  child: const Text('إفراغ هذا المكان'),
                ),
              TextButton(onPressed: () => setState(() => _slot = null), child: const Text('رجوع')),
            ],
          ],
        ),
        ),
      ),
    );
  }

  String _label(String day, String slot) => WeekPlanStore.instance.read(day, slot)?.placeName ?? '';

  Future<void> _pick(FavoritePlace place) async {
    final refusal = await WeekPlanStore.instance.assign(_day!, _slot!, place);
    if (!mounted) return;
    if (refusal != null) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(refusal, textAlign: TextAlign.center),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('حسنًا'))],
        ),
      );
      return;
    }
    Navigator.pop(context);
  }
}
