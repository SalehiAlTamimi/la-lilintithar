import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// The Saudi flag, from the public-domain national vector: green field,
/// white Shahada, white sword. It stays upright on a pole and only ripples
/// as cloth. It is never mirrored, lowered onto the ground, or reused as an effect.
class WavingSaudiFlag extends StatefulWidget {
  const WavingSaudiFlag({super.key});

  @override
  State<WavingSaudiFlag> createState() => _WavingSaudiFlagState();
}

class _WavingSaudiFlagState extends State<WavingSaudiFlag> with SingleTickerProviderStateMixin {
  late final AnimationController _wind = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))..repeat();
  ui.Image? _cloth;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final info = await vg.loadPicture(const SvgAssetLoader('assets/arena/saudi_flag.svg'), null);
    final image = await info.picture.toImage(486, 324);
    info.picture.dispose();
    if (!mounted) {
      image.dispose();
      return;
    }
    setState(() => _cloth = image);
  }

  @override
  void dispose() {
    _wind.dispose();
    _cloth?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cloth = _cloth;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(width: 10, height: 10, decoration: const BoxDecoration(color: Color(0xFFE8C56B), shape: BoxShape.circle)),
              Container(
                width: 4,
                height: 108,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [Color(0xFF8C6424), Color(0xFFE8C56B), Color(0xFF5C4014)]),
                ),
              ),
            ],
          ),
          const SizedBox(width: 2),
          SizedBox(
            width: 162,
            height: 108,
            child: cloth == null
                ? const ColoredBox(color: Color(0xFF005430))
                : AnimatedBuilder(
                    animation: _wind,
                    builder: (context, _) => CustomPaint(painter: _FlagCloth(image: cloth, t: _wind.value)),
                  ),
          ),
        ],
      ),
    );
  }
}

class _FlagCloth extends CustomPainter {
  const _FlagCloth({required this.image, required this.t});

  final ui.Image image;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const strips = 16;
    final strip = size.width / strips;
    final srcStrip = image.width / strips;
    final paint = Paint()..filterQuality = FilterQuality.medium;
    for (var i = 0; i < strips; i++) {
      final dy = math.sin((i / strips + t) * math.pi * 2) * 5 * (i / strips);
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(i * srcStrip, 0, srcStrip + 1, image.height.toDouble()),
        Rect.fromLTWH(i * strip, dy, strip + 1, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FlagCloth oldDelegate) => oldDelegate.t != t || oldDelegate.image != image;
}
