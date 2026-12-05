import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'arena_catalog.dart';
import 'arena_net.dart';
import 'arena_store.dart';
import 'arena_widgets.dart';
import 'battle_screen.dart';

class ArenaScreen extends StatefulWidget {
  const ArenaScreen({super.key});

  @override
  State<ArenaScreen> createState() => _ArenaScreenState();
}

class _ArenaScreenState extends State<ArenaScreen> {
  final _repo = ArenaRepository.shared;
  final _nick = TextEditingController();
  ArenaProfile? _profile;
  List<ChestRecord> _chests = const [];
  var _loading = true;
  var _busy = false;
  var _searching = false;
  var _tab = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nick.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final profile = await _repo.load();
    final chests = profile == null ? const <ChestRecord>[] : await _repo.chests();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _chests = chests;
      _loading = false;
    });
  }

  Future<void> _act(Future<String?> Function() run) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await run();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
      _profile = _repo.memory ?? _profile;
    });
    if (error == null) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: arenaTheme(),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: SafeArea(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _profile == null
                    ? _nickname()
                    : _shell(_profile!),
          ),
        ),
      ),
    );
  }

  Widget _nickname() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Align(alignment: Alignment.topRight, child: ArenaExitIcon()),
        const SizedBox(height: 12),
        Text('ساحة الكي', textAlign: TextAlign.center, style: arenaText(size: 32, color: ArenaColors.gold)),
        const SizedBox(height: 8),
        Text('اختر اسمك في الساحة. أحرف إنجليزية وأرقام فقط.', textAlign: TextAlign.center, style: arenaText(size: 16)),
        const SizedBox(height: 18),
        Directionality(
          textDirection: TextDirection.ltr,
          child: TextField(
            key: const Key('arena-nick-field'),
            controller: _nick,
            textCapitalization: TextCapitalization.none,
            decoration: const InputDecoration(hintText: 'Name12', filled: true),
            style: arenaText(size: 18, color: Colors.white),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, textAlign: TextAlign.center, style: arenaText(size: 14, color: ArenaColors.crimson)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy
              ? null
              : () async {
                  final value = _nick.text.trim();
                  if (!arenaNickOk(value)) {
                    setState(() => _error = 'الأحرف الإنجليزية والأرقام فقط، من ٣ إلى ١٤');
                    return;
                  }
                  await _act(() => _repo.create(value));
                },
          child: Text('ادخل الساحة', style: arenaText(size: 18, color: ArenaColors.ink)),
        ),
      ],
    );
  }

  Widget _shell(ArenaProfile profile) {
    final pages = [
      _lobby(profile),
      _deck(profile),
      _banner(profile),
      _shop(profile),
    ];
    return Column(
      children: [
        ArenaHud(streak: profile.winStreak, nickname: profile.nickname),
        if (_error != null) Text(_error!, style: arenaText(size: 13, color: ArenaColors.crimson)),
        Expanded(child: pages[_tab]),
        NavigationBar(
          selectedIndex: _tab,
          backgroundColor: ArenaColors.panel,
          onDestinationSelected: (index) => setState(() => _tab = index),
          destinations: [
            NavigationDestination(icon: const Icon(Icons.flash_on), label: 'المعركة'),
            NavigationDestination(icon: const Icon(Icons.style), label: 'المجموعة'),
            NavigationDestination(icon: const Icon(Icons.flag), label: 'الراية'),
            NavigationDestination(icon: const Icon(Icons.storefront), label: 'المتجر'),
          ],
        ),
      ],
    );
  }

  Widget _lobby(ArenaProfile profile) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('ساحة الكي', textAlign: TextAlign.center, style: arenaText(size: 28, color: ArenaColors.gold)),
        const SizedBox(height: 6),
        Text('ساحة مفتوحة. سور حجري حول كل ملك، بلا نهر وبلا جسور.', textAlign: TextAlign.center, style: arenaText(size: 15)),
        const SizedBox(height: 14),
        Text('عملاتك: ${arenaDigits(profile.coins)}', textAlign: TextAlign.center, style: arenaText(size: 18)),
        Text('انتصارات ${arenaDigits(profile.wins)}   هزائم ${arenaDigits(profile.losses)}', textAlign: TextAlign.center, style: arenaText(size: 14)),
        const SizedBox(height: 18),
        FilledButton(
          key: const Key('arena-start'),
          onPressed: _searching || !profile.deckReady
              ? null
              : () async {
                  setState(() => _searching = true);
                  final seat = await PlazaMatchmaker().seek(profile);
                  if (!mounted) return;
                  setState(() => _searching = false);
                  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => BattleScreen(profile: profile, seat: seat)));
                  await _load();
                },
          child: Text(_searching ? 'نبحث عن خصم...' : 'ابدأ المعركة', style: arenaText(size: 18, color: ArenaColors.ink)),
        ),
        const SizedBox(height: 8),
        Text(
          _searching ? 'إن لم نجد لاعباً ينزل حارس الساحة.' : 'الكي يتجدد أسرع من إكسير الملاعب المألوفة. المجموعة عشر بطاقات.',
          textAlign: TextAlign.center,
          style: arenaText(size: 13, weight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _deckCard(ArenaCard card, {String? badge, required String drag, VoidCallback? onTap}) {
    return LongPressDraggable<String>(
      data: drag,
      feedback: Material(color: Colors.transparent, child: ArenaCardFace(card: card, compact: true)),
      childWhenDragging: Opacity(opacity: 0.35, child: ArenaCardFace(card: card, compact: true, badge: badge)),
      child: ArenaCardFace(card: card, compact: true, badge: badge, onTap: onTap),
    );
  }

  Widget _deckSlot(ArenaProfile profile, int index) {
    final id = profile.deck[index];
    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) => _placeDeck(profile, index, details.data),
      builder: (context, candidates, _) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: candidates.isEmpty ? Colors.transparent : ArenaColors.ki, width: 2),
          ),
          child: _deckCard(
            arenaCard(id),
            drag: 'slot:$index',
            onTap: () => openArenaCard(context, arenaCard(id)),
          ),
        );
      },
    );
  }

  Future<void> _placeDeck(ArenaProfile profile, int slot, String data) async {
    final next = List<String>.from(profile.deck);
    if (data.startsWith('slot:')) {
      final from = int.parse(data.substring(5));
      if (from == slot || from < 0 || from >= next.length) return;
      final hold = next[slot];
      next[slot] = next[from];
      next[from] = hold;
    } else if (data.startsWith('card:')) {
      final id = data.substring(5);
      if (!arenaById.containsKey(id) || profile.countOf(id) < 1) return;
      final from = next.indexOf(id);
      if (from == slot) return;
      if (from >= 0) {
        final hold = next[slot];
        next[slot] = id;
        next[from] = hold;
      } else {
        next[slot] = id;
      }
    } else {
      return;
    }
    if (next.toSet().length != arenaDeckSize) return;
    await _act(() => _repo.saveDeck(profile, next));
  }

  Widget _deck(ArenaProfile profile) {
    final owned = arenaCards.where((card) => profile.countOf(card.id) > 0).toList();
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text('عشر بطاقات', style: arenaText(size: 18, color: ArenaColors.gold)),
        const SizedBox(height: 4),
        Text('اسحب بطاقة إلى خانة لتبديلها، أو اسحب الخانات لترتيبها. اضغط للقصة.', style: arenaText(size: 13, weight: FontWeight.w500)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [for (var i = 0; i < profile.deck.length && i < arenaDeckSize; i++) _deckSlot(profile, i)],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final card in owned)
              _deckCard(
                card,
                drag: 'card:${card.id}',
                badge: profile.deck.contains(card.id) ? 'في المجموعة' : null,
                onTap: () => openArenaCard(context, card),
              ),
          ],
        ),
      ],
    );
  }

  Widget _banner(ArenaProfile profile) {
    return _LivingBanner(
      profile: profile,
      chests: _chests,
      onBanner: (color, emblem, motto) => _act(() => _repo.saveBanner(profile, color: color, emblem: emblem, motto: motto)),
    );
  }


  Widget _shop(ArenaProfile profile) {
    final today = arenaDayKey(DateTime.now().toUtc());
    final claimed = profile.dailyDay == today;
    final goods = arenaCards.where((card) => card.inShop || card.exclusive).toList();
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: ArenaColors.panel, borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              Text('المكافأة اليومية', style: arenaText(size: 18, color: ArenaColors.gold)),
              Text(claimed ? 'استلمتها اليوم. تعود غداً بتوقيت عالمي.' : '${arenaDigits(arenaDailyCoins)} عملة، جزء صغير من ثمن بطاقة. النصر هو مصدر العملات.', textAlign: TextAlign.center, style: arenaText(size: 14)),
              const SizedBox(height: 6),
              FilledButton(
                onPressed: claimed || _busy ? null : () => _act(() => _repo.claimDaily(profile)),
                child: Text(claimed ? 'تم الاستلام' : 'استلام', style: arenaText(color: ArenaColors.ink)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text('عملاتك: ${arenaDigits(profile.coins)}', style: arenaText(size: 16)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final card in goods)
              ArenaCardFace(
                card: card,
                badge: card.exclusive ? (profile.countOf(card.id) > 0 ? 'حصري · معك' : 'حصري من الصندوق') : (profile.countOf(card.id) > 0 ? 'مملوكة' : arenaDigits(card.price)),
                onTap: () async {
                  final buy = await showModalBottomSheet<String>(
                    context: context,
                    builder: (context) => Directionality(
                      textDirection: TextDirection.rtl,
                      child: SafeArea(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ListTile(title: Text(card.nameAr, style: arenaText(color: ArenaColors.ink, size: 18)), subtitle: Text(card.abilityName, style: arenaText(color: ArenaColors.ink, size: 14, weight: FontWeight.w500))),
                            ListTile(title: Text('التفاصيل', style: arenaText(color: ArenaColors.ink)), onTap: () => Navigator.pop(context, 'info')),
                            if (card.inShop && profile.countOf(card.id) == 0)
                              ListTile(
                                title: Text('اشترِ بـ ${arenaDigits(card.price)} عملة', style: arenaText(color: ArenaColors.ink)),
                                onTap: () => Navigator.pop(context, 'buy'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                  if (!mounted || buy == null) return;
                  if (buy == 'info') {
                    await openArenaCard(context, card);
                    return;
                  }
                  await _act(() => _repo.buy(profile, card.id));
                },
              ),
          ],
        ),
      ],
    );
  }
}

class _LivingBanner extends StatefulWidget {
  const _LivingBanner({required this.profile, required this.chests, required this.onBanner});

  final ArenaProfile profile;
  final List<ChestRecord> chests;
  final void Function(int color, int emblem, int motto) onBanner;

  @override
  State<_LivingBanner> createState() => _LivingBannerState();
}

class _LivingBannerState extends State<_LivingBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final color = arenaBannerColors[profile.bannerColor.clamp(0, arenaBannerColors.length - 1)];
    return AnimatedBuilder(
      animation: _wave,
      builder: (context, _) {
        final t = _wave.value;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 360),
              height: 168,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: ArenaColors.gold, width: 2),
                gradient: LinearGradient(
                  begin: Alignment(-1 + t * 2, -1),
                  end: Alignment(1, 1),
                  colors: [color, Color.lerp(color, Colors.white, 0.18)!, color.withValues(alpha: 0.85)],
                ),
                boxShadow: [BoxShadow(color: ArenaColors.gold.withValues(alpha: 0.25 + 0.2 * math.sin(t * math.pi * 2)), blurRadius: 16)],
              ),
              child: CustomPaint(
                painter: _ClothPainter(t),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Transform.translate(
                      offset: Offset(0, math.sin(t * math.pi * 2) * 3),
                      child: ArenaEmblem(index: profile.bannerEmblem, size: 62),
                    ),
                    const SizedBox(height: 6),
                    Directionality(textDirection: TextDirection.ltr, child: Text(profile.nickname, style: arenaText(size: 22))),
                    Text(arenaMottos[profile.bannerMotto.clamp(0, arenaMottos.length - 1)], style: arenaText(size: 16, color: ArenaColors.gold)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text('لون الراية', style: arenaText(size: 16, color: ArenaColors.gold)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < arenaBannerColors.length; i++)
                  GestureDetector(
                    onTap: () => widget.onBanner(i, profile.bannerEmblem, profile.bannerMotto),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: profile.bannerColor == i ? 42 : 32,
                      height: profile.bannerColor == i ? 42 : 32,
                      decoration: BoxDecoration(
                        color: arenaBannerColors[i],
                        shape: BoxShape.circle,
                        border: Border.all(color: profile.bannerColor == i ? ArenaColors.ki : Colors.white24, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text('الشعار', style: arenaText(size: 16, color: ArenaColors.gold)),
            Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < 6; i++)
                  GestureDetector(
                    onTap: () => widget.onBanner(profile.bannerColor, i, profile.bannerMotto),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: profile.bannerEmblem == i ? [BoxShadow(color: ArenaColors.gold.withValues(alpha: 0.45), blurRadius: 10)] : null,
                        border: Border.all(color: profile.bannerEmblem == i ? ArenaColors.ki : Colors.transparent, width: 2),
                      ),
                      child: ArenaEmblem(index: i, size: 42),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text('العبارة', style: arenaText(size: 16, color: ArenaColors.gold)),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < arenaMottos.length; i++)
                  ChoiceChip(
                    label: Text(arenaMottos[i], style: arenaText(size: 13, color: ArenaColors.ink)),
                    selected: profile.bannerMotto == i,
                    onSelected: (_) => widget.onBanner(profile.bannerColor, profile.bannerEmblem, i),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('آخر الصناديق', style: arenaText(size: 16, color: ArenaColors.gold)),
            if (widget.chests.isEmpty) Text('لا صناديق بعد. النصر يفتح صندوقاً أحمر.', style: arenaText(size: 14)),
            for (final chest in widget.chests)
              Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: const Color(0xFF3A2030), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFC4334A))),
                child: Text(
                  chest.cardId.isEmpty ? '${arenaDigits(chest.coins)} عملة' : '${arenaDigits(chest.coins)} عملة + ${arenaCard(chest.cardId).nameAr}',
                  style: arenaText(size: 14),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ClothPainter extends CustomPainter {
  _ClothPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.08)..style = PaintingStyle.stroke..strokeWidth = 2;
    final path = Path();
    for (var x = 0.0; x <= size.width; x += 8) {
      final y = size.height * 0.55 + math.sin((x / size.width + t) * math.pi * 4) * 8;
      if (x == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ClothPainter oldDelegate) => oldDelegate.t != t;
}
