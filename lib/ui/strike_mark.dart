import 'package:material_ui/material_ui.dart';

import 'glitch_text.dart';

class StrikeMark extends StatelessWidget {
  const StrikeMark({super.key, required this.count, this.numberColor});

  final int count;
  final Color? numberColor;

  @override
  Widget build(BuildContext context) {
    final look = strikeLook(count);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Fire(color: look.color, lit: look.lit),
        const SizedBox(width: 2),
        GlitchText(
          '$count',
          strong: true,
          style: TextStyle(
            color: numberColor ?? look.color,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            shadows: numberColor == null
                ? null
                : const [Shadow(color: Color(0xCCFFFFFF), blurRadius: 8)],
          ),
        ),
      ],
    );
  }
}

class StrikeLook {
  const StrikeLook(this.color, {this.lit = false});

  final Color color;
  final bool lit;
}

StrikeLook strikeLook(int count) {
  if (count <= 0) return const StrikeLook(Color(0xFF9A9A9A));
  if (count <= 49) return const StrikeLook(Color(0xFFE53935));
  if (count <= 99) return const StrikeLook(Color(0xFF1E5EFF));
  if (count <= 499) return const StrikeLook(Color(0xFF7B2FFF));
  if (count <= 999) return const StrikeLook(Color(0xFF18A84A));
  return const StrikeLook(Color(0xFF111111), lit: true);
}

class _Fire extends StatelessWidget {
  const _Fire({required this.color, required this.lit});

  final Color color;
  final bool lit;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(Icons.local_fire_department, color: color, size: 18);
    if (!lit) return icon;
    return Container(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Color(0xEEFFFFFF), blurRadius: 8, spreadRadius: 1),
          BoxShadow(color: Color(0x66FFE082), blurRadius: 12, spreadRadius: 2),
        ],
      ),
      child: icon,
    );
  }
}
