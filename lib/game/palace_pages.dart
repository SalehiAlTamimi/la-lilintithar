import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'arena_catalog.dart';
import 'arena_store.dart';
import 'arena_widgets.dart';
import 'palace_theme.dart';
import 'saudi_flag.dart';

class PalaceLobby extends StatefulWidget {
  const PalaceLobby({
    required this.profile,
    required this.searching,
    required this.chests,
    required this.onBattle,
    required this.onExit,
    super.key,
  });

  final ArenaProfile profile;
  final bool searching;
  final List<ChestRecord> chests;
  final VoidCallback? onBattle;
  final VoidCallback onExit;

  @override
  State<PalaceLobby> createState() => _PalaceLobbyState();
}

class _PalaceLobbyState extends State<PalaceLobby> with SingleTickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();

  @override
  void dispose() {
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final hero = arenaCard(profile.deck.isEmpty ? 'mira' : profile.deck.first);
    return AnimatedBuilder(
      animation: _idle,
      builder: (context, _) {
        final t = _idle.value;
        final bob = math.sin(t * math.pi * 2) * 4;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  children: [
                    CoinPill(coins: profile.coins),
                    const Spacer(),
                    Flexible(
                      child: Text(profile.nickname, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end, style: arenaText(size: 14, color: Palace.gold)),
                    ),
                    const SizedBox(width: 6),
                    Text('🔥 ${arenaDigits(profile.winStreak)}', style: arenaText(size: 14, color: const Color(0xFFFFC9A0))),
                    const SizedBox(width: 6),
                    ArenaExitIcon(onTap: widget.onExit),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(bottom: 72),
                    child: WavingSaudiFlag(),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.translate(
                        offset: Offset(0, bob),
                        child: Transform.scale(
                          scale: 1 + math.sin(t * math.pi * 2) * 0.015,
                          child: Image.asset('assets/arena/match3d/${hero.id}.png', height: 168, fit: BoxFit.contain),
                        ),
                      ),
                      CustomPaint(size: const Size(180, 36), painter: _PedestalPainter()),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Transform.scale(
                scale: widget.onBattle == null ? 1 : 1 + math.sin(t * math.pi * 2) * 0.018,
                child: GlossyGoldButton(
                  key: const Key('arena-start'),
                  label: widget.searching ? 'نبحث عن خصم...' : 'ابدأ المعركة',
                  icon: Icons.sports_martial_arts,
                  onPressed: widget.onBattle,
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 72,
              child: Row(
                children: [
                  for (var i = 0; i < 4; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _chestSlot(i),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        );
      },
    );
  }

  Widget _chestSlot(int index) {
    final earned = index == 0 && widget.chests.isNotEmpty;
    return GoldPanel(
      padding: const EdgeInsets.all(4),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: earned ? 1 : 0.45,
            child: Image.asset('assets/arena/chest.png', height: 36, fit: BoxFit.contain),
          ),
          if (earned)
            Align(
              alignment: Alignment.bottomCenter,
              child: Text(arenaDigits(widget.chests.first.coins), style: arenaText(size: 10, color: Palace.gold)),
            )
          else
            const Icon(Icons.lock, color: Palace.gold, size: 18),
        ],
      ),
    );
  }
}

class _PedestalPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(colors: [Color(0xFF8A7560), Color(0xFFD7C4A0), Color(0xFF6E5844)]).createShader(Offset.zero & size);
    canvas.drawOval(Rect.fromLTWH(8, 6, size.width - 16, size.height - 8), paint);
    canvas.drawOval(Rect.fromLTWH(24, 12, size.width - 48, size.height - 18), Paint()..color = const Color(0xFF3A2C22));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PalaceDeck extends StatelessWidget {
  const PalaceDeck({required this.profile, required this.onDrop, required this.onOpen, super.key});

  final ArenaProfile profile;
  final void Function(int slot, String data) onDrop;
  final void Function(ArenaCard card) onOpen;

  @override
  Widget build(BuildContext context) {
    final avg = profile.deck.isEmpty ? 0 : profile.deck.map((id) => arenaCard(id).ki).reduce((a, b) => a + b) / profile.deck.length;
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        GoldPanel(
          child: Column(
            children: [
              Text('عشر بطاقات', style: arenaText(size: 16, color: Palace.gold)),
              Text('متوسط الكي ${arenaDigits(avg, fraction: 1)}', style: arenaText(size: 12, color: ArenaColors.ki)),
              const SizedBox(height: 6),
              for (final row in [0, 5])
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: SizedBox(
                    height: 108,
                    child: Row(
                      children: [
                        for (var i = row; i < row + 5 && i < profile.deck.length; i++)
                          Expanded(child: Padding(padding: const EdgeInsets.all(2), child: _slot(context, i))),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text('اسحب بطاقة إلى خانة. اضغط للقصة.', style: arenaText(size: 12, weight: FontWeight.w500)),
        const SizedBox(height: 6),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          childAspectRatio: 0.72,
          children: [
            for (final card in arenaCards)
              Draggable<String>(
                data: 'card:${card.id}',
                feedback: Material(color: Colors.transparent, child: SizedBox(width: 72, height: 96, child: PalaceCard(card: card, portrait: true))),
                childWhenDragging: Opacity(opacity: 0.3, child: PalaceCard(card: card, portrait: true, locked: profile.countOf(card.id) < 1, dim: true)),
                child: PalaceCard(
                  card: card,
                  portrait: true,
                  locked: profile.countOf(card.id) < 1,
                  dim: profile.countOf(card.id) < 1,
                  onTap: () => onOpen(card),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _slot(BuildContext context, int index) {
    final card = arenaCard(profile.deck[index]);
    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) => onDrop(index, details.data),
      builder: (context, candidates, _) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: candidates.isEmpty ? null : [BoxShadow(color: ArenaColors.ki.withValues(alpha: 0.7), blurRadius: 10)],
          ),
          child: Draggable<String>(
            data: 'slot:$index',
            feedback: Material(color: Colors.transparent, child: SizedBox(width: 64, height: 90, child: PalaceCard(card: card, portrait: true))),
            childWhenDragging: Opacity(opacity: 0.3, child: PalaceCard(card: card, portrait: true)),
            child: PalaceCard(card: card, portrait: true, onTap: () => onOpen(card)),
          ),
        );
      },
    );
  }
}

class PalaceShop extends StatelessWidget {
  const PalaceShop({required this.profile, required this.busy, required this.onClaim, required this.onOpen, required this.onBuy, super.key});

  final ArenaProfile profile;
  final bool busy;
  final VoidCallback onClaim;
  final void Function(ArenaCard card) onOpen;
  final void Function(ArenaCard card) onBuy;

  @override
  Widget build(BuildContext context) {
    final offers = arenaCards.where((card) => card.inShop).toList();
    final featured = offers.firstWhere((card) => profile.countOf(card.id) < 1, orElse: () => offers.first);
    final today = arenaDayKey(DateTime.now().toUtc());
    final claimed = profile.dailyDay == today;
    final now = DateTime.now().toUtc();
    final next = DateTime.utc(now.year, now.month, now.day).add(const Duration(days: 1));
    final left = next.difference(now);
    final countdown = '${arenaDigits(left.inHours)}:${arenaDigits(left.inMinutes.remainder(60)).padLeft(2, '٠')}';
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        GoldPanel(
          child: Row(
            children: [
              GestureDetector(
                onTap: () => onOpen(featured),
                child: SizedBox(width: 92, height: 120, child: PalaceCard(card: featured)),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(featured.nameAr, style: arenaText(size: 18, color: Palace.gold))),
            ],
          ),
        ),
        const SizedBox(height: 8),
        GoldPanel(
          child: Column(
            children: [
              Text('المكافأة اليومية', style: arenaText(size: 16, color: Palace.gold)),
              Text(claimed ? 'تعود عند منتصف الليل' : '${arenaDigits(arenaDailyCoins)} عملة', style: arenaText(size: 13)),
              if (claimed) Text(countdown, style: arenaText(size: 14, color: Palace.sand)),
              const SizedBox(height: 6),
              GlossyGoldButton(label: claimed ? 'تم الاستلام' : 'استلام', onPressed: claimed || busy ? null : onClaim),
            ],
          ),
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 0.62,
          children: [
            for (final card in offers)
              Column(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => onOpen(card),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          PalaceCard(card: card, dim: profile.countOf(card.id) > 0),
                          if (profile.countOf(card.id) > 0)
                            Transform.rotate(
                              angle: -0.3,
                              child: Text('مملوكة', style: arenaText(size: 12, color: ArenaColors.crimson)),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  GlossyGoldButton(
                    dense: true,
                    label: arenaDigits(card.price),
                    onPressed: profile.countOf(card.id) > 0 || busy ? null : () => onBuy(card),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class PalaceBanner extends StatefulWidget {
  const PalaceBanner({required this.profile, required this.chests, required this.onBanner, super.key});

  final ArenaProfile profile;
  final List<ChestRecord> chests;
  final void Function(int color, int emblem, int motto) onBanner;

  @override
  State<PalaceBanner> createState() => _PalaceBannerState();
}

class _PalaceBannerState extends State<PalaceBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();
  var _artId = '';

  @override
  void initState() {
    super.initState();
    _loadArt();
  }

  Future<void> _loadArt() async {
    final id = await ArenaRepository.shared.loadBannerArt();
    if (!mounted) return;
    setState(() => _artId = id);
  }

  Future<void> _pickArt(String id) async {
    setState(() => _artId = id);
    await ArenaRepository.shared.saveBannerArt(id);
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final color = arenaBannerColors[profile.bannerColor.clamp(0, arenaBannerColors.length - 1)];
    final art = arenaBannerArtById(_artId);
    return AnimatedBuilder(
      animation: _wave,
      builder: (context, _) {
        final t = _wave.value;
        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            AnimatedContainer(
              key: const Key('arena-banner-preview'),
              duration: const Duration(milliseconds: 320),
              height: 160,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Palace.gold, width: 2),
                gradient: LinearGradient(colors: [color, Color.lerp(color, Colors.white, 0.12 + 0.08 * math.sin(t * math.pi * 2))!]),
                image: art == null
                    ? null
                    : DecorationImage(image: AssetImage(art.asset), fit: BoxFit.cover, alignment: Alignment.center),
              ),
              child: Stack(
                fit: StackFit.expand,
                alignment: Alignment.center,
                children: [
                  if (art != null)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.black.withValues(alpha: 0.40),
                            color.withValues(alpha: 0.18 + 0.08 * math.sin(t * math.pi * 2)),
                          ],
                        ),
                      ),
                    ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Transform.translate(offset: Offset(0, math.sin(t * math.pi * 2) * 3), child: ArenaEmblem(index: profile.bannerEmblem, size: 54)),
                      Directionality(textDirection: TextDirection.ltr, child: Text(profile.nickname, style: arenaText(size: 20))),
                      Text(arenaMottos[profile.bannerMotto.clamp(0, arenaMottos.length - 1)], style: arenaText(size: 14, color: Palace.gold)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text('لون الراية', style: arenaText(size: 15, color: Palace.gold)),
            Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < arenaBannerColors.length; i++)
                  GestureDetector(
                    onTap: () => widget.onBanner(i, profile.bannerEmblem, profile.bannerMotto),
                    child: Container(width: 28, height: 28, decoration: BoxDecoration(color: arenaBannerColors[i], shape: BoxShape.circle, border: Border.all(color: profile.bannerColor == i ? ArenaColors.ki : Palace.gold))),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text('الشعار', style: arenaText(size: 15, color: Palace.gold)),
            Wrap(
              children: [
                for (var i = 0; i < 6; i++)
                  GestureDetector(
                    onTap: () => widget.onBanner(profile.bannerColor, i, profile.bannerMotto),
                    child: Padding(padding: const EdgeInsets.all(4), child: ArenaEmblem(index: i, size: 36)),
                  ),
              ],
            ),
            Text('العبارة', style: arenaText(size: 15, color: Palace.gold)),
            Wrap(
              spacing: 6,
              children: [
                for (var i = 0; i < arenaMottos.length; i++)
                  ChoiceChip(
                    label: Text(arenaMottos[i], style: arenaText(size: 12, color: ArenaColors.ink)),
                    selected: profile.bannerMotto == i,
                    onSelected: (_) => widget.onBanner(profile.bannerColor, profile.bannerEmblem, i),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text('منظر الراية', style: arenaText(size: 15, color: Palace.gold)),
            const SizedBox(height: 6),
            SizedBox(
              height: 86,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _artChip(selected: art == null, label: 'لون فقط', color: color, onTap: () => _pickArt('')),
                  for (final option in arenaBannerArts)
                    _artChip(
                      selected: art?.id == option.id,
                      label: option.nameAr,
                      color: color,
                      asset: option.asset,
                      onTap: () => _pickArt(option.id),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text('آخر الصناديق', style: arenaText(size: 15, color: Palace.gold)),
            if (widget.chests.isEmpty) Text('لا صناديق بعد.', style: arenaText(size: 13)),
            for (final chest in widget.chests)
              Text(chest.cardId.isEmpty ? '${arenaDigits(chest.coins)} عملة' : '${arenaDigits(chest.coins)} عملة + ${arenaCard(chest.cardId).nameAr}', style: arenaText(size: 13)),
          ],
        );
      },
    );
  }

  Widget _artChip({required bool selected, required String label, required Color color, required VoidCallback onTap, String? asset}) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 84,
          child: Column(
            children: [
              Container(
                width: 84,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: selected ? ArenaColors.ki : Palace.gold, width: selected ? 2 : 1),
                  color: color,
                  image: asset == null ? null : DecorationImage(image: AssetImage(asset), fit: BoxFit.cover, alignment: Alignment.center),
                ),
                alignment: Alignment.center,
                child: asset == null ? Text('لون', style: arenaText(size: 12, color: Colors.white)) : null,
              ),
              const SizedBox(height: 2),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: arenaText(size: 11, color: selected ? ArenaColors.ki : Palace.sand)),
            ],
          ),
        ),
      ),
    );
  }
}
