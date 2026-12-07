import 'package:material_ui/material_ui.dart';

import '../data/favorite_store.dart';
import '../data/local_alerts.dart';
import '../data/wait_place.dart';
import '../data/wait_store.dart';
import '../data/week_plan_store.dart';
import '../data/widget_sync.dart';
import 'flow_scaffold.dart';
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
      listenable: Listenable.merge([FavoriteStore.instance, ShortWaitAlerts.instance, WidgetSync.revision]),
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
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                  children: [
                    for (final place in places)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => openWait(context, place.wait),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      place.neighborhood.isEmpty ? place.placeName : '${place.placeName} · ${place.neighborhood}',
                                      textAlign: TextAlign.right,
                                      style: placeNameStyle(place.placeName, size: 13),
                                    ),
                                    const SizedBox(height: 2),
                                    _WaitReadout(report: WidgetSync.reportFor(place.key)),
                                  ],
                                ),
                              ),
                            ),
                            _ShortToggle(place: place),
                            PlaceStar(place: place),
                          ],
                        ),
                      ),
                  ],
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

class _WaitReadout extends StatelessWidget {
  const _WaitReadout({required this.report});

  final WaitReport? report;

  @override
  Widget build(BuildContext context) {
    if (report == null || report!.waitLabel.isEmpty) {
      return const Text('لا يوجد تحديث', textAlign: TextAlign.right, style: TextStyle(fontSize: 11, color: Color(0xFF8A8A8A)));
    }
    final now = DateTime.now();
    final stale = waitIsStale(report!.updatedAt, now);
    final color = stale ? const Color(0xFF9A9A9A) : const Color(0xFF1E8F38);
    return Opacity(
      opacity: stale ? 0.7 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${report!.waitLabel} · ${waitAgo(report!.updatedAt, now)}',
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600),
          ),
          if (stale) const Text(waitStaleLabel, textAlign: TextAlign.right, style: TextStyle(fontSize: 10, color: Color(0xFF9A9A9A))),
        ],
      ),
    );
  }
}

class _ShortToggle extends StatelessWidget {
  const _ShortToggle({required this.place});

  final FavoritePlace place;

  @override
  Widget build(BuildContext context) {
    final on = ShortWaitAlerts.instance.armed(place);
    return IconButton(
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
      tooltip: 'نبّهني إذا قصر الانتظار',
      onPressed: () async {
        final report = WidgetSync.reportFor(place.key);
        final error = await ShortWaitAlerts.instance.toggle(place, currentLabel: report?.waitLabel);
        if (!context.mounted || error == null) return;
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            content: Text(error, textAlign: TextAlign.center),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('حسنًا'))],
          ),
        );
      },
      icon: Icon(on ? Icons.notifications_active : Icons.notifications_none, size: 16, color: on ? kFlowGreen : const Color(0xFF9A9A9A)),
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
  String? _note;

  @override
  void initState() {
    super.initState();
    PlanReminder.instance.load();
  }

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
            ListenableBuilder(
              listenable: PlanReminder.instance,
              builder: (context, _) {
                return SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تذكير الخطة', textAlign: TextAlign.right),
                  subtitle: const Text('الصباح 8:00 والليل 7:00 بتوقيت الرياض', textAlign: TextAlign.right),
                  value: PlanReminder.instance.enabled,
                  onChanged: (value) async {
                    final error = await PlanReminder.instance.setEnabled(value);
                    if (!mounted) return;
                    setState(() => _note = error);
                  },
                );
              },
            ),
            if (_note != null)
              Text(_note!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(0xFF8E1515))),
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
