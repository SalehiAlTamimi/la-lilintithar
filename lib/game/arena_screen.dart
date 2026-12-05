import 'package:material_ui/material_ui.dart';

import '../routes.dart';
import 'arena_catalog.dart';
import 'arena_net.dart';
import 'arena_store.dart';
import 'arena_widgets.dart';
import 'battle_screen.dart';
import 'palace_pages.dart';
import 'palace_theme.dart';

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
          backgroundColor: const Color(0xFF07060F),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final size = palacePhoneSize(constraints);
              return ColoredBox(
                color: const Color(0xFF07060F),
                child: Center(
                  child: SizedBox(
                    width: size.width,
                    height: size.height,
                    child: Stack(
                      children: [
                        const PalaceStars(),
                        SafeArea(
                          child: _loading
                              ? const Center(child: CircularProgressIndicator())
                              : _profile == null
                                  ? _nickname()
                                  : _shell(_profile!),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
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
      PalaceLobby(
        profile: profile,
        searching: _searching,
        chests: _chests,
        onExit: () => Navigator.of(context).popUntil((route) => route.settings.name == AppRoutes.home || route.isFirst),
        onBattle: _searching || !profile.deckReady
            ? null
            : () async {
                setState(() => _searching = true);
                final seat = await PlazaMatchmaker().seek(profile);
                if (!mounted) return;
                setState(() => _searching = false);
                await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => BattleScreen(profile: profile, seat: seat)));
                await _load();
              },
      ),
      PalaceDeck(
        profile: profile,
        onOpen: (card) => showPalaceCard(context, card),
        onDrop: (slot, data) => _placeDeck(profile, slot, data),
      ),
      PalaceBanner(
        profile: profile,
        chests: _chests,
        onBanner: (color, emblem, motto) => _act(() => _repo.saveBanner(profile, color: color, emblem: emblem, motto: motto)),
      ),
      PalaceShop(
        profile: profile,
        busy: _busy,
        onClaim: () => _act(() => _repo.claimDaily(profile)),
        onOpen: (card) => showPalaceCard(context, card),
        onBuy: (card) => _act(() => _repo.buy(profile, card.id)),
      ),
    ];
    return Column(
      children: [
        if (_error != null) Text(_error!, textAlign: TextAlign.center, style: arenaText(size: 13, color: ArenaColors.crimson)),
        Expanded(child: pages[_tab]),
        PalaceNav(index: _tab, onSelect: (index) => setState(() => _tab = index)),
      ],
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
}
