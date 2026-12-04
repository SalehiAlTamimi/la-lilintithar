import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Readable text that stays still, then tears for a short burst.
/// [strong] is the strike-number look: wider slices, more often.
class GlitchText extends StatefulWidget {
  const GlitchText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.textDirection,
    this.strong = false,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final bool strong;

  @override
  State<GlitchText> createState() => _GlitchTextState();
}

class _GlitchTextState extends State<GlitchText> with SingleTickerProviderStateMixin {
  late final AnimationController _burst;
  Timer? _timer;
  var _hot = false;
  var _seed = 0;

  @override
  void initState() {
    super.initState();
    _burst = AnimationController(vsync: this, duration: const Duration(milliseconds: 180))
      ..addListener(() {
        if (_hot) setState(() {});
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) setState(() => _hot = false);
      });
    _timer = Timer.periodic(Duration(milliseconds: widget.strong ? 980 : 2600), (_) => _kick());
  }

  void _kick() {
    if (!mounted || _hot) return;
    _seed = math.Random().nextInt(1 << 20);
    setState(() => _hot = true);
    _burst.forward(from: 0);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? DefaultTextStyle.of(context).style;
    final direction = widget.textDirection ?? Directionality.of(context);
    final align = widget.textAlign ?? TextAlign.start;
    return CustomPaint(
      foregroundPainter: _hot
          ? _GlitchPainter(
              text: widget.data,
              style: style,
              align: align,
              direction: direction,
              scaler: MediaQuery.textScalerOf(context),
              t: _burst.value,
              seed: _seed,
              strong: widget.strong,
            )
          : null,
      child: Text(widget.data, textAlign: align, textDirection: direction, style: style),
    );
  }
}

class _GlitchPainter extends CustomPainter {
  _GlitchPainter({
    required this.text,
    required this.style,
    required this.align,
    required this.direction,
    required this.scaler,
    required this.t,
    required this.seed,
    required this.strong,
  });

  final String text;
  final TextStyle style;
  final TextAlign align;
  final TextDirection direction;
  final TextScaler scaler;
  final double t;
  final int seed;
  final bool strong;

  double _unit(int salt) {
    final raw = math.sin((seed + salt) * 12.9898) * 43758.5453;
    return raw - raw.floorToDouble();
  }

  TextPainter _line(Color color, double maxWidth) {
    return TextPainter(
      text: TextSpan(text: text, style: style.copyWith(color: color)),
      textAlign: align,
      textDirection: direction,
      textScaler: scaler,
    )..layout(maxWidth: maxWidth);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final wave = math.sin(t * math.pi);
    final reach = strong ? 6.0 : 2.4;
    final shift = wave * reach;
    final ink = style.color ?? const Color(0xFF111111);

    void band(int salt, double heightFactor) {
      final top = size.height * (0.08 + _unit(salt) * 0.55);
      final height = math.max(2.0, size.height * heightFactor);
      final dx = (_unit(salt + 3) - 0.5) * 2 * reach * wave;
      final cyan = _line(const Color(0xE62EE6FF), size.width);
      final rose = _line(const Color(0xE6FF2A6A), size.width);
      final copy = _line(ink, size.width);
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(-12, top, size.width + 24, height));
      cyan.paint(canvas, Offset(-shift * 1.4, 0));
      rose.paint(canvas, Offset(shift, 0));
      copy.paint(canvas, Offset(dx, 0));
      canvas.restore();
      cyan.dispose();
      rose.dispose();
      copy.dispose();
    }

    band(1, strong ? 0.38 : 0.24);
    if (strong) band(9, 0.2);
  }

  @override
  bool shouldRepaint(covariant _GlitchPainter oldDelegate) {
    return oldDelegate.t != t || oldDelegate.seed != seed || oldDelegate.text != text || oldDelegate.strong != strong;
  }
}
