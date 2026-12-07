import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'arena_catalog.dart';
import 'arena_widgets.dart';

class Palace {
  static const midnight = Color(0xFF070B16);
  static const indigo = Color(0xFF141A2E);
  static const obsidian = Color(0xFF0C101C);
  static const gold = Color(0xFFE8C56B);
  static const goldDeep = Color(0xFF8C6424);
  static const sand = Color(0xFFD7C4A0);
  static const flagGreen = Color(0xFF005430);
}

enum CardRarity { silver, gold, exclusive }

CardRarity cardRarity(String id) {
  if (id == 'yoru' || id == 'sena') return CardRarity.exclusive;
  if (id == 'kaito' || id == 'haru' || id == 'daichi') return CardRarity.gold;
  return CardRarity.silver;
}

Size palacePhoneSize(BoxConstraints constraints) {
  const maxWidth = 430.0;
  final size = constraints.biggest;
  if (size.width <= maxWidth) return Size(size.width, size.height);
  final height = math.min(size.height, maxWidth * 19.5 / 9);
  final width = math.min(maxWidth, height * 9 / 19.5);
  return Size(width, height);
}

class PalaceStars extends StatelessWidget {
  const PalaceStars({super.key});

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(painter: _StarPainter(), child: SizedBox.expand());
  }
}

class _StarPainter extends CustomPainter {
  const _StarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF10182E), Color(0xFF070910), Color(0xFF1A140C)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, sky);
    final dot = Paint()..color = const Color(0xCCFFF6D8);
    final rnd = math.Random(7);
    for (var i = 0; i < 48; i++) {
      dot.color = Color.fromARGB(140 + rnd.nextInt(100), 255, 246, 216);
      canvas.drawCircle(Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height * 0.72), rnd.nextDouble() * 1.3 + 0.3, dot);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class GoldPanel extends StatelessWidget {
  const GoldPanel({required this.child, this.padding = const EdgeInsets.all(10), super.key});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF3A2C12), Palace.gold, Color(0xFF6E5018)]),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(1.6),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1A2036), Color(0xFF0C101C)]),
            border: Border.all(color: const Color(0x66E8C56B)),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class GlossyGoldButton extends StatelessWidget {
  const GlossyGoldButton({required this.label, required this.onPressed, this.icon = Icons.flash_on, this.dense = false, super.key});

  final String label;
  final VoidCallback? onPressed;
  final IconData icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Palace.gold.withValues(alpha: onPressed == null ? 0.05 : 0.45), blurRadius: 16)],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF1C2), Color(0xFFE8C56B), Color(0xFFB8862E)]),
              border: Border.all(color: const Color(0xFF6E5018), width: 1.4),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: dense ? 4 : 12, horizontal: dense ? 4 : 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!dense) ...[
                    Icon(icon, color: const Color(0xFF3A2508), size: 22),
                    const SizedBox(width: 8),
                  ],
                  Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: arenaText(size: dense ? 12 : 18, color: const Color(0xFF3A2508)))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CoinPill extends StatelessWidget {
  const CoinPill({required this.coins, super.key});

  final int coins;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xF0141208),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Palace.gold),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text('⬤ ${arenaDigits(coins)}', style: arenaText(size: 13, color: Palace.gold)),
      ),
    );
  }
}

class PalaceNav extends StatelessWidget {
  const PalaceNav({required this.index, required this.onSelect, super.key});

  final int index;
  final ValueChanged<int> onSelect;

  static const _items = [
    (Icons.sports_martial_arts, 'المعركة'),
    (Icons.style, 'المجموعة'),
    (Icons.flag, 'الراية'),
    (Icons.storefront, 'المتجر'),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF1A160C), Color(0xFF0C1018)]),
        border: Border(top: BorderSide(color: Palace.goldDeep)),
      ),
      child: SizedBox(
        height: 62,
        child: Row(
          children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                child: GestureDetector(
                  onTap: () => onSelect(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: EdgeInsets.only(top: index == i ? 0 : 8),
                    decoration: BoxDecoration(
                      gradient: index == i ? const LinearGradient(colors: [Color(0xFF3A2C12), Color(0xFF1A2034)]) : null,
                      border: index == i ? const Border(top: BorderSide(color: Palace.gold, width: 2)) : null,
                      boxShadow: index == i ? [BoxShadow(color: Palace.gold.withValues(alpha: 0.35), blurRadius: 10)] : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(_items[i].$1, color: index == i ? Palace.gold : Palace.sand, size: 20),
                        Text(_items[i].$2, style: arenaText(size: 11, color: index == i ? Palace.gold : Palace.sand)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class CardFaceCropSpec {
  const CardFaceCropSpec(this.alignment, this.zoom);

  final Alignment alignment;
  final double zoom;
}

/// Head-and-shoulders window into the existing full-body art. Offsets are in
/// image space so each face lands in the middle of the card.
const cardFaceCrops = <String, CardFaceCropSpec>{
  'rino': CardFaceCropSpec(Alignment(-0.05, -0.42), 2.45),
  'mira': CardFaceCropSpec(Alignment(-0.04, -0.43), 2.45),
  'kaito': CardFaceCropSpec(Alignment(-0.05, -0.39), 2.45),
  'yuna': CardFaceCropSpec(Alignment(-0.03, -0.41), 2.45),
  'haru': CardFaceCropSpec(Alignment(-0.02, -0.38), 2.45),
  'sora': CardFaceCropSpec(Alignment(-0.07, -0.41), 2.45),
  'daichi': CardFaceCropSpec(Alignment(-0.09, -0.44), 2.45),
  'aoi': CardFaceCropSpec(Alignment(-0.05, -0.38), 2.45),
  'shin': CardFaceCropSpec(Alignment(-0.06, -0.38), 2.45),
  'hana': CardFaceCropSpec(Alignment(0, -0.41), 2.45),
  'ryo': CardFaceCropSpec(Alignment(-0.18, -0.42), 2.45),
  'nari': CardFaceCropSpec(Alignment(-0.04, -0.39), 2.45),
  'toka': CardFaceCropSpec(Alignment(-0.14, -0.42), 2.45),
  'kumo': CardFaceCropSpec(Alignment(-0.02, -0.42), 2.45),
  'ren': CardFaceCropSpec(Alignment(-0.02, -0.43), 2.45),
  'mio': CardFaceCropSpec(Alignment(-0.19, -0.17), 2.45),
  'yoru': CardFaceCropSpec(Alignment(-0.09, -0.40), 2.45),
  'sena': CardFaceCropSpec(Alignment(0, -0.39), 2.45),
  'bow': CardFaceCropSpec(Alignment(0.02, -0.20), 1.9),
  'cannon': CardFaceCropSpec(Alignment(-0.04, -0.12), 1.85),
  'nest': CardFaceCropSpec(Alignment(0, -0.16), 1.85),
  'gate': CardFaceCropSpec(Alignment(0, 0.05), 1.6),
  'dew': CardFaceCropSpec(Alignment(0.01, 0.02), 1.7),
};

class CardFaceCrop extends StatelessWidget {
  const CardFaceCrop({required this.card, super.key});

  final ArenaCard card;

  @override
  Widget build(BuildContext context) {
    final crop = cardFaceCrops[card.id] ?? const CardFaceCropSpec(Alignment(0, -0.4), 2.45);
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        if (!w.isFinite || !h.isFinite || w <= 0 || h <= 0) {
          return Image.asset(card.asset, fit: BoxFit.cover);
        }
        final side = math.max(w, h);
        final fx = (crop.alignment.x + 1) / 2 * side;
        final fy = (crop.alignment.y + 1) / 2 * side;
        return ClipRect(
          child: Transform(
            alignment: Alignment.topLeft,
            transform: Matrix4.identity()
              ..translateByDouble(w / 2, h / 2, 0, 1)
              ..scaleByDouble(crop.zoom, crop.zoom, 1, 1)
              ..translateByDouble(-fx, -fy, 0, 1),
            child: SizedBox(
              width: side,
              height: side,
              child: Image.asset(card.asset, fit: BoxFit.contain, filterQuality: FilterQuality.medium),
            ),
          ),
        );
      },
    );
  }
}

class PalaceCard extends StatelessWidget {
  const PalaceCard({required this.card, this.locked = false, this.dim = false, this.portrait = false, this.onTap, super.key});

  final ArenaCard card;
  final bool locked;
  final bool dim;
  final bool portrait;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final rarity = cardRarity(card.id);
    final border = switch (rarity) {
      CardRarity.exclusive => const Color(0xFFB388FF),
      CardRarity.gold => Palace.gold,
      CardRarity.silver => const Color(0xFFC9D0DC),
    };
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: dim ? 0.45 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border, width: rarity == CardRarity.silver ? 1.2 : 2),
            boxShadow: [BoxShadow(color: border.withValues(alpha: 0.25), blurRadius: 6)],
            color: Palace.obsidian,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
            children: [
              Column(
                children: [
                  Align(
                    alignment: Alignment.topLeft,
                    child: Container(
                      margin: const EdgeInsets.all(3),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: const BoxDecoration(color: Color(0xFF12352C), shape: BoxShape.circle),
                      child: Text(arenaDigits(card.ki), style: arenaText(size: 9, color: ArenaColors.ki)),
                    ),
                  ),
                  Expanded(child: portrait ? CardFaceCrop(card: card) : Image.asset(card.asset, fit: BoxFit.contain)),
                  Text(card.nameAr, maxLines: 1, overflow: TextOverflow.ellipsis, style: arenaText(size: 10)),
                  const SizedBox(height: 3),
                ],
              ),
              if (locked) const Center(child: Icon(Icons.lock, color: Palace.gold, size: 22)),
              if (rarity == CardRarity.exclusive) const Positioned(top: 2, right: 2, child: Icon(Icons.star, color: Color(0xFFB388FF), size: 12)),
            ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showPalaceCard(BuildContext context, ArenaCard card) {
  return showDialog<void>(
    context: context,
    builder: (context) => Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: Colors.transparent,
        child: GoldPanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(card.nameAr, style: arenaText(size: 22, color: Palace.gold)),
              const SizedBox(height: 6),
              Image.asset(card.asset, height: 140, fit: BoxFit.contain),
              Text(card.abilityName, style: arenaText(size: 16, color: ArenaColors.ki)),
              const SizedBox(height: 4),
              Text(card.abilityText, textAlign: TextAlign.center, style: arenaText(size: 13)),
              const SizedBox(height: 6),
              Text('الصحة ${arenaDigits(card.hp)}   الضرر ${arenaDigits(card.damage)}   الكي ${arenaDigits(card.ki)}', style: arenaText(size: 12, color: Palace.sand)),
              const SizedBox(height: 6),
              Text(card.story, textAlign: TextAlign.center, style: arenaText(size: 13, weight: FontWeight.w500, height: 1.6)),
              TextButton(onPressed: () => Navigator.pop(context), child: Text('إغلاق', style: arenaText(color: Palace.gold))),
            ],
          ),
        ),
      ),
    ),
  );
}
