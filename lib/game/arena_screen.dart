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

  Widget _deck(ArenaProfile profile) {
    final deck = profile.deck;
    final owned = arenaCards.where((card) => profile.countOf(card.id) > 0).toList();
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text('عشر بطاقات', style: arenaText(size: 18, color: ArenaColors.gold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var i = 0; i < arenaDeckSize; i++)
              deck.length > i
                  ? ArenaCardFace(
                      card: arenaCard(deck[i]),
                      compact: true,
                      onTap: () => openArenaCard(context, arenaCard(deck[i])),
                    )
                  : const SizedBox(width: 74, height: 110),
          ],
        ),
        const SizedBox(height: 8),
        Text('اضغط بطاقة مملوكة لتبديلها مع أول خانة، أو اضغط الاسم لرؤية الحكاية.', style: arenaText(size: 13, weight: FontWeight.w500)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final card in owned)
              ArenaCardFace(
                card: card,
                compact: true,
                badge: deck.contains(card.id) ? 'في المجموعة' : null,
                onTap: () async {
                  final action = await showModalBottomSheet<String>(
                    context: context,
                    builder: (context) => Directionality(
                      textDirection: TextDirection.rtl,
                      child: SafeArea(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ListTile(title: Text('الحكاية والإحصاء', style: arenaText(color: ArenaColors.ink)), onTap: () => Navigator.pop(context, 'info')),
                            ListTile(title: Text(deck.contains(card.id) ? 'أخرجها من المجموعة' : 'ضعها في المجموعة', style: arenaText(color: ArenaColors.ink)), onTap: () => Navigator.pop(context, 'deck')),
                          ],
                        ),
                      ),
                    ),
                  );
                  if (!mounted || action == null) return;
                  if (action == 'info') {
                    await openArenaCard(context, card);
                    return;
                  }
                  final next = List<String>.from(deck);
                  if (next.contains(card.id)) {
                    if (next.length <= arenaDeckSize) {
                      setState(() => _error = 'المجموعة تبقى عشراً. استبدل لا تحذف.');
                      return;
                    }
                  } else {
                    final replace = await _pickSlot(next);
                    if (replace == null || !mounted) return;
                    next[replace] = card.id;
                    await _act(() => _repo.saveDeck(profile, next));
                  }
                },
              ),
          ],
        ),
      ],
    );
  }

  Future<int?> _pickSlot(List<String> deck) {
    return showModalBottomSheet<int>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(padding: const EdgeInsets.all(12), child: Text('استبدل أي خانة؟', style: arenaText(color: ArenaColors.ink, size: 18))),
              for (var i = 0; i < deck.length; i++)
                ListTile(
                  title: Text('${arenaDigits(i + 1)} ${arenaCard(deck[i]).nameAr}', style: arenaText(color: ArenaColors.ink)),
                  onTap: () => Navigator.pop(context, i),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _banner(ArenaProfile profile) {
    final color = arenaBannerColors[profile.bannerColor.clamp(0, arenaBannerColors.length - 1)];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16), border: Border.all(color: ArenaColors.gold, width: 2)),
          child: Column(
            children: [
              ArenaEmblem(index: profile.bannerEmblem),
              const SizedBox(height: 8),
              Directionality(textDirection: TextDirection.ltr, child: Text(profile.nickname, style: arenaText(size: 22))),
              Text(arenaMottos[profile.bannerMotto.clamp(0, arenaMottos.length - 1)], style: arenaText(size: 16, color: ArenaColors.gold)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text('لون الراية', style: arenaText(size: 16, color: ArenaColors.gold)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: [
            for (var i = 0; i < arenaBannerColors.length; i++)
              GestureDetector(
                onTap: () => _act(() => _repo.saveBanner(profile, color: i, emblem: profile.bannerEmblem, motto: profile.bannerMotto)),
                child: Container(
                  width: 36,
                  height: 36,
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
                onTap: () => _act(() => _repo.saveBanner(profile, color: profile.bannerColor, emblem: i, motto: profile.bannerMotto)),
                child: Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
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
                onSelected: (_) => _act(() => _repo.saveBanner(profile, color: profile.bannerColor, emblem: profile.bannerEmblem, motto: i)),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text('آخر الصناديق', style: arenaText(size: 16, color: ArenaColors.gold)),
        if (_chests.isEmpty) Text('لا صناديق بعد.', style: arenaText(size: 14)),
        for (final chest in _chests)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              chest.cardId.isEmpty ? '${arenaDigits(chest.coins)} عملة' : '${arenaDigits(chest.coins)} عملة + ${arenaCard(chest.cardId).nameAr}',
              style: arenaText(size: 14),
            ),
          ),
      ],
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
              Text(claimed ? 'استلمتها اليوم. تعود غداً بتوقيت عالمي.' : '${arenaDigits(arenaDailyCoins)} عملة مرة كل يوم.', textAlign: TextAlign.center, style: arenaText(size: 14)),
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
