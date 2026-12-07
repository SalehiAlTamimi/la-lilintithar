import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../routes.dart';
import 'arena_catalog.dart';

class ArenaColors {
  static const night = Color(0xFF140F28);
  static const panel = Color(0xFF2C234C);
  static const gold = Color(0xFFE4B15A);
  static const ki = Color(0xFF7EE0C6);
  static const sand = Color(0xFFF6E7CC);
  static const ink = Color(0xFF1A1430);
  static const crimson = Color(0xFFC4334A);
  static const good = Color(0xFF3CB87A);
}

const arenaBannerColors = <Color>[
  Color(0xFF2A2148),
  Color(0xFF7A2434),
  Color(0xFF1E4D45),
  Color(0xFF8A5A22),
  Color(0xFF243A6B),
  Color(0xFF4A2E58),
];

TextStyle arenaText({double size = 16, FontWeight weight = FontWeight.w600, Color color = ArenaColors.sand, double height = 1.35}) {
  return TextStyle(fontFamily: 'NotoNaskhArabic', fontSize: size, fontWeight: weight, color: color, height: height);
}

ThemeData arenaTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: 'NotoNaskhArabic',
    scaffoldBackgroundColor: ArenaColors.night,
    colorScheme: ColorScheme.fromSeed(seedColor: ArenaColors.gold, brightness: Brightness.dark),
  );
}

class ArenaExitIcon extends StatelessWidget {
  const ArenaExitIcon({this.onTap, super.key});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ?? () => Navigator.of(context).popUntil((route) => route.settings.name == AppRoutes.home || route.isFirst),
      child: Container(
        width: 40,
        height: 40,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
        child: Image.asset('assets/icon/app_icon.png', fit: BoxFit.contain),
      ),
    );
  }
}

class ArenaHud extends StatelessWidget {
  const ArenaHud({required this.streak, required this.nickname, this.center, this.onExit, super.key});

  final int streak;
  final String nickname;
  final String? center;
  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 74,
      child: Stack(
        children: [
          if (center != null)
            Positioned(
              left: 0,
              right: 0,
              top: 22,
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xCC1A1430),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ArenaColors.gold),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
                    child: Text(center!, textAlign: TextAlign.center, style: arenaText(size: 16, color: ArenaColors.gold)),
                  ),
                ),
              ),
            ),
          Positioned(
            right: 8,
            top: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 120),
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(nickname, maxLines: 1, overflow: TextOverflow.ellipsis, style: arenaText(size: 14, color: Colors.white)),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text('🔥 ${arenaDigits(streak)}', style: arenaText(size: 14, color: const Color(0xFFFFC9A0))),
                  ],
                ),
                const SizedBox(height: 2),
                ArenaExitIcon(onTap: onExit),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ArenaCardFace extends StatelessWidget {
  const ArenaCardFace({required this.card, this.onTap, this.selected = false, this.dim = false, this.compact = false, this.badge, super.key});

  final ArenaCard card;
  final VoidCallback? onTap;
  final bool selected;
  final bool dim;
  final bool compact;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final width = compact ? 74.0 : 104.0;
    return Opacity(
      opacity: dim ? 0.45 : 1,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: width,
          decoration: BoxDecoration(
            color: ArenaColors.panel,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? ArenaColors.ki : ArenaColors.gold, width: selected ? 2.4 : 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 2),
                decoration: const BoxDecoration(
                  color: Color(0xFF3A2E12),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(11)),
                ),
                child: Text('${arenaDigits(card.ki)} كي', textAlign: TextAlign.center, style: arenaText(size: 11, color: ArenaColors.ki)),
              ),
              AspectRatio(
                aspectRatio: 1,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Image.asset(card.asset, fit: BoxFit.contain),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 0, 2, 4),
                child: Text(card.nameAr, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: arenaText(size: compact ? 11 : 13)),
              ),
              if (badge != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(badge!, textAlign: TextAlign.center, style: arenaText(size: 10, color: ArenaColors.gold)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class ArenaCardPage extends StatelessWidget {
  const ArenaCardPage({required this.card, super.key});

  final ArenaCard card;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: arenaTheme(),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(title: Text(card.nameAr, style: arenaText(size: 22))),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Center(child: Image.asset(card.asset, height: 220, fit: BoxFit.contain)),
              const SizedBox(height: 8),
              Text(card.abilityName, textAlign: TextAlign.center, style: arenaText(size: 20, color: ArenaColors.gold)),
              const SizedBox(height: 8),
              Text(card.abilityText, textAlign: TextAlign.center, style: arenaText(size: 16)),
              const SizedBox(height: 14),
              _stat('الكي', arenaDigits(card.ki)),
              if (card.kind != CardKind.spell) ...[
                _stat('الصحة', arenaDigits(card.hp)),
                _stat('الضرر', arenaDigits(card.damage)),
                _stat('السرعة', arenaDigits(card.speed, fraction: 1)),
                _stat('المدى', arenaDigits(card.range, fraction: 1)),
              ] else
                _stat('الشفاء', arenaDigits(card.heal)),
              _stat('الهدف', card.targetsAr),
              if (card.exclusive) _stat('المصدر', 'صندوق أحمر حصري'),
              if (card.inShop) _stat('السعر', '${arenaDigits(card.price)} عملة'),
              const SizedBox(height: 16),
              Text('الحكاية', style: arenaText(size: 18, color: ArenaColors.gold)),
              const SizedBox(height: 6),
              Text(card.story, style: arenaText(size: 16, weight: FontWeight.w500, height: 1.7)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(label, style: arenaText(size: 15, color: ArenaColors.gold)),
          const Spacer(),
          Flexible(child: Text(value, textAlign: TextAlign.left, style: arenaText(size: 15))),
        ],
      ),
    );
  }
}

Future<void> openArenaCard(BuildContext context, ArenaCard card) {
  return Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ArenaCardPage(card: card)));
}

class ArenaEmblem extends StatelessWidget {
  const ArenaEmblem({required this.index, this.size = 54, super.key});

  final int index;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _EmblemPainter(index));
  }
}

class _EmblemPainter extends CustomPainter {
  _EmblemPainter(this.index);

  final int index;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = ArenaColors.gold..style = PaintingStyle.stroke..strokeWidth = 2.4..strokeCap = StrokeCap.round;
    final fill = Paint()..color = ArenaColors.sand;
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.36;
    switch (index % 6) {
      case 0:
        final path = Path()
          ..moveTo(c.dx, c.dy - r)
          ..lineTo(c.dx + r, c.dy + r * 0.2)
          ..lineTo(c.dx, c.dy)
          ..lineTo(c.dx - r, c.dy + r * 0.2)
          ..close();
        canvas.drawPath(path, fill);
        canvas.drawPath(path, paint);
      case 1:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: r * 1.1, height: r * 1.6), const Radius.circular(4)), fill);
        canvas.drawLine(Offset(c.dx, c.dy - r), Offset(c.dx, c.dy - r * 0.55), paint);
      case 2:
        canvas.drawArc(Rect.fromCircle(center: c, radius: r), math.pi * 0.15, math.pi * 1.5, false, paint..strokeWidth = 4);
      case 3:
        final path = Path();
        for (var i = 0; i < 8; i++) {
          final ang = -math.pi / 2 + i * math.pi / 4;
          final rad = i.isEven ? r : r * 0.42;
          final p = Offset(c.dx + math.cos(ang) * rad, c.dy + math.sin(ang) * rad);
          if (i == 0) {
            path.moveTo(p.dx, p.dy);
          } else {
            path.lineTo(p.dx, p.dy);
          }
        }
        path.close();
        canvas.drawPath(path, fill);
      case 4:
        final path = Path()
          ..moveTo(c.dx - r, c.dy)
          ..quadraticBezierTo(c.dx - r / 2, c.dy - r * 0.7, c.dx, c.dy)
          ..quadraticBezierTo(c.dx + r / 2, c.dy + r * 0.7, c.dx + r, c.dy);
        canvas.drawPath(path, paint..strokeWidth = 3);
      default:
        final path = Path()
          ..moveTo(c.dx - r, c.dy + r * 0.6)
          ..lineTo(c.dx - r * 0.2, c.dy - r)
          ..lineTo(c.dx + r * 0.15, c.dy - r * 0.1)
          ..lineTo(c.dx + r, c.dy + r * 0.6)
          ..close();
        canvas.drawPath(path, fill);
        canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _EmblemPainter oldDelegate) => oldDelegate.index != index;
}
