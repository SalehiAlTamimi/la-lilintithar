import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/maps_link.dart';
import '../data/wait_place.dart';
import '../data/wait_store.dart';
import '../routes.dart';
import '../data/strike_store.dart';
import '../ui/flow_scaffold.dart';
import '../ui/strike_mark.dart';

const _hudhud = 'https://apps.apple.com/sa/app/hudhud-accurate-ksa-maps/id6477774492';

const _ranges = <String>[
  '0-5 دقائق',
  '5-15 دقيقة',
  '15-30 دقيقة',
  '+30 دقيقة',
];

class WaitDetailsScreen extends StatelessWidget {
  const WaitDetailsScreen({super.key, required this.place});

  final WaitPlace place;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: Column(
              children: [
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(place.title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: StreamBuilder<WaitReport?>(
                    stream: WaitStore.watch(place),
                    builder: (context, snapshot) {
                      final report = snapshot.data;
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 24, 28, 24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text('وقت الانتظار', style: TextStyle(fontSize: 16)),
                                  const SizedBox(height: 8),
                                  _WaitValue(report: report),
                                  const SizedBox(height: 18),
                                  const Text('آخر تحديث', style: TextStyle(fontSize: 16)),
                                  const SizedBox(height: 8),
                                  _LastUpdater(report: report),
                                  const SizedBox(height: 8),
                                  Text(
                                    report == null ? '—' : waitAgo(report.updatedAt, DateTime.now()),
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: report != null && waitIsStale(report.updatedAt, DateTime.now()) ? const Color(0xFF9A9A9A) : Colors.black,
                                    ),
                                  ),
                                  if (report != null && waitIsStale(report.updatedAt, DateTime.now())) ...[
                                    const SizedBox(height: 6),
                                    const Text(waitStaleLabel, style: TextStyle(fontSize: 13, color: Color(0xFF9A9A9A))),
                                  ],
                                  const SizedBox(height: 22),
                                  _Pill(
                                    label: 'تحديث الانتظار',
                                    color: kFlowGreen,
                                    onTap: () => Navigator.pushNamed(context, AppRoutes.waitUpdate, arguments: place),
                                  ),
                                  const SizedBox(height: 14),
                                  _Pill(
                                    label: 'افتح في الخرائط',
                                    color: const Color(0xFF1A73E8),
                                    onTap: () => _openMaps(place),
                                  ),
                                  const SizedBox(height: 14),
                                  _Pill(
                                    label: 'حمل هدهد ماب!~',
                                    color: const Color(0xFF3D8BFF),
                                    note: '(آمن من مخالفات السرعة)',
                                    onTap: () => launchUrl(Uri.parse(_hudhud), mode: LaunchMode.externalApplication),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const _GreenBack(),
                        ],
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

class WaitUpdateScreen extends StatefulWidget {
  const WaitUpdateScreen({super.key, required this.place});

  final WaitPlace place;

  @override
  State<WaitUpdateScreen> createState() => _WaitUpdateScreenState();
}

class _WaitUpdateScreenState extends State<WaitUpdateScreen> {
  String? _choice;
  String? _notice;
  Timer? _noticeTimer;
  var _busy = false;

  @override
  void dispose() {
    _noticeTimer?.cancel();
    super.dispose();
  }

  void _flash(String message) {
    _noticeTimer?.cancel();
    setState(() => _notice = message);
    _noticeTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() => _notice = null);
    });
  }

  Future<void> _send() async {
    final choice = _choice;
    if (choice == null || _busy) return;
    setState(() => _busy = true);
    final error = await WaitStore.submit(widget.place, choice);
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      _flash(error);
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SizedBox(
            width: 402,
            child: Stack(
              children: [
                Column(
                  children: [
                    const SizedBox(height: 28),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(widget.place.title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 36, 28, 24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text('كم الانتظار الآن؟', style: TextStyle(fontSize: 16)),
                                  const SizedBox(height: 16),
                                  for (final range in _ranges)
                                    InkWell(
                                      onTap: () => setState(() => _choice = range),
                                      child: Padding(
                                        padding: const EdgeInsets.only(bottom: 14),
                                        child: Text(
                                          range,
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: _choice == range ? FontWeight.w700 : FontWeight.w400,
                                            color: _choice == range ? kFlowGreen : Colors.black,
                                          ),
                                        ),
                                      ),
                                    ),
                                  const SizedBox(height: 12),
                                  _Pill(
                                    label: _busy ? '...' : 'إرسال',
                                    color: const Color(0xFF3D8BFF),
                                    onTap: _send,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const _GreenBack(),
                        ],
                      ),
                    ),
                  ],
                ),
                if (_notice != null)
                  Positioned(
                    left: 88,
                    right: 24,
                    top: 150,
                    child: Material(
                      color: const Color(0xFF222222),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        child: Text(_notice!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 14)),
                      ),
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

Future<void> _openMaps(WaitPlace place) async {
  final uri = mapsSearchUri(
    platform: defaultTargetPlatform,
    placeName: place.placeName,
    neighborhood: place.neighborhood,
  );
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
}

class _WaitValue extends StatelessWidget {
  const _WaitValue({required this.report});

  final WaitReport? report;

  @override
  Widget build(BuildContext context) {
    final stale = report != null && waitIsStale(report!.updatedAt, DateTime.now());
    return Opacity(
      opacity: stale ? 0.55 : 1,
      child: Text(
        report?.waitLabel ?? '—',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: stale ? const Color(0xFF9A9A9A) : Colors.black,
        ),
      ),
    );
  }
}

class _LastUpdater extends StatelessWidget {
  const _LastUpdater({required this.report});

  final WaitReport? report;

  @override
  Widget build(BuildContext context) {
    final report = this.report;
    if (report == null) return const Text('—', style: TextStyle(fontSize: 16));
    return StreamBuilder<int>(
      stream: StrikeStore.watchUser(report.uid),
      builder: (context, snapshot) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(report.username, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 6),
            StrikeMark(count: snapshot.data ?? 0),
          ],
        );
      },
    );
  }
}

class _GreenBack extends StatelessWidget {
  const _GreenBack();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kFlowGreen,
      child: InkWell(
        onTap: () => Navigator.pop(context),
        child: const SizedBox(
          width: 86,
          child: Center(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Icon(Icons.chevron_left, color: Colors.black, size: 72),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color, required this.onTap, this.note});

  final String label;
  final Color color;
  final VoidCallback onTap;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Material(
          color: color,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
        if (note != null) ...[
          const SizedBox(height: 4),
          Text(note!, style: const TextStyle(fontSize: 11, color: Color(0xFF666666))),
        ],
      ],
    );
  }
}
