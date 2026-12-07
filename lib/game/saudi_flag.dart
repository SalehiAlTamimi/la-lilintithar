import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// The Saudi flag, from the public-domain national vector: green field,
/// white Shahada, white sword. One continuous cloth ripples on a pole.
/// It stays upright, is never mirrored, and is never torn into strips.
class WavingSaudiFlag extends StatefulWidget {
  const WavingSaudiFlag({super.key});

  @override
  State<WavingSaudiFlag> createState() => _WavingSaudiFlagState();
}

class _WavingSaudiFlagState extends State<WavingSaudiFlag> with SingleTickerProviderStateMixin {
  late final AnimationController _wind = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))..repeat();
  ui.Image? _cloth;
  ui.ImageShader? _shader;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final info = await vg.loadPicture(const SvgAssetLoader('assets/arena/saudi_flag.svg'), null);
    final image = await info.picture.toImage(900, 600);
    info.picture.dispose();
    final shader = ui.ImageShader(image, ui.TileMode.clamp, ui.TileMode.clamp, Matrix4.identity().storage);
    if (!mounted) {
      image.dispose();
      return;
    }
    setState(() {
      _cloth = image;
      _shader = shader;
    });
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
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Column(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(color: Color(0xFFE8C56B), shape: BoxShape.circle),
                  child: SizedBox(width: 10, height: 10),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [Color(0xFF8C6424), Color(0xFFE8C56B), Color(0xFF5C4014)]),
                  ),
                  child: SizedBox(width: 4, height: 132),
                ),
              ],
            ),
          ),
          const SizedBox(width: 1),
          SizedBox(
            width: 198,
            height: 148,
            child: cloth == null || _shader == null
                ? const SizedBox.shrink()
                : AnimatedBuilder(
                    animation: _wind,
                    builder: (context, _) => CustomPaint(painter: _FlagCloth(image: cloth, shader: _shader!, t: _wind.value), size: const Size(198, 148)),
                  ),
          ),
        ],
      ),
    );
  }
}

class _FlagCloth extends CustomPainter {
  const _FlagCloth({required this.image, required this.shader, required this.t});

  final ui.Image image;
  final ui.ImageShader shader;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const cols = 24;
    const rows = 8;
    const pad = 8.0;
    final clothW = size.width;
    final clothH = size.height - pad * 2;
    final imgW = image.width.toDouble();
    final imgH = image.height.toDouble();
    final positions = <Offset>[];
    final textures = <Offset>[];
    for (var y = 0; y <= rows; y++) {
      for (var x = 0; x <= cols; x++) {
        final u = x / cols;
        final v = y / rows;
        final along = u * u;
        final dy = math.sin((u * 1.15 + t) * math.pi * 2) * 6 * along;
        final dx = math.sin((u * 2 + t) * math.pi * 2) * 1.2 * along;
        positions.add(Offset(u * clothW + dx, pad + v * clothH + dy));
        textures.add(Offset(u * imgW, v * imgH));
      }
    }
    final indices = <int>[];
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final i = y * (cols + 1) + x;
        indices
          ..add(i)
          ..add(i + 1)
          ..add(i + cols + 1)
          ..add(i + 1)
          ..add(i + cols + 2)
          ..add(i + cols + 1);
      }
    }
    final vertices = ui.Vertices(
      ui.VertexMode.triangles,
      positions,
      textureCoordinates: textures,
      indices: indices,
    );
    final paint = Paint()
      ..shader = shader
      ..filterQuality = ui.FilterQuality.medium
      ..isAntiAlias = true;
    canvas.drawVertices(vertices, ui.BlendMode.srcOver, paint);
    vertices.dispose();
  }

  @override
  bool shouldRepaint(covariant _FlagCloth oldDelegate) => oldDelegate.t != t || oldDelegate.shader != shader;
}
