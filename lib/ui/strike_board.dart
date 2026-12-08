import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../data/strike_store.dart';
import '../routes.dart';
import 'strike_mark.dart';

const _glow = [Shadow(color: Color(0xE6FFFFFF), blurRadius: 10), Shadow(color: Color(0x80FFFFFF), blurRadius: 18)];

class StrikeLeaderboard extends StatefulWidget {
  const StrikeLeaderboard({super.key});

  @override
  State<StrikeLeaderboard> createState() => _StrikeLeaderboardState();
}

class _StrikeLeaderboardState extends State<StrikeLeaderboard> {
  var _count = 0;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    final count = await StrikeStore.accountCount();
    final warning = await StrikeStore.takeWarning();
    if (!mounted) return;
    setState(() => _count = count);
    if (warning == null) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(warning, textAlign: TextAlign.right, style: const TextStyle(fontSize: 15, height: 1.5)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('حسنًا')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: const Color(0xFF070707), borderRadius: BorderRadius.circular(18)),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 6, 2),
            child: SizedBox(
              width: double.infinity,
              // RTL: the two entry icons stay on the right and the count only gets the width left over,
              // so even a 7–8 digit number ellipsizes instead of drawing over the horror icon.
              // The invisible copy of the count keeps the header exactly as tall as before (icon side = header height).
              child: Stack(
                children: [
                  const Visibility(visible: false, maintainSize: true, maintainAnimation: true, maintainState: true, child: _CountText(count: 0)),
                  Positioned.fill(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _BoredMark(),
                        const SizedBox(width: 4),
                        Expanded(child: _CountText(count: _count)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<StrikeRow>>(
              stream: StrikeStore.watchTop(),
              builder: (context, snapshot) {
                final rows = snapshot.data ?? const <StrikeRow>[];
                if (rows.isEmpty) {
                  return const Center(
                    child: Text('لا أسماء على اللوحة بعد', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 12, shadows: _glow)),
                  );
                }
                final mine = FirebaseAuth.instance.currentUser?.uid ?? '';
                return LayoutBuilder(
                  builder: (context, constraints) {
                    return FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        width: constraints.maxWidth,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
                          child: Column(
                            children: [
                              for (final row in rows)
                                Padding(
                                  key: ValueKey(row.uid),
                                  padding: const EdgeInsets.symmetric(vertical: 2),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          row.username,
                                          textAlign: TextAlign.right,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600, shadows: _glow),
                                        ),
                                      ),
                                      if (row.uid == mine) ...[
                                        const SizedBox(width: 2),
                                        _ChatButton(onPick: () => _pickEmoji(context)),
                                      ],
                                      if (row.emoji.isNotEmpty) ...[
                                        const SizedBox(width: 4),
                                        _PopEmoji(id: row.emoji),
                                      ],
                                      const SizedBox(width: 6),
                                      StrikeMark(count: row.strike, numberColor: Colors.white),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _pickEmoji(BuildContext context) async {
  final chosen = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      content: SizedBox(
        width: 280,
        child: GridView.count(
          crossAxisCount: 5,
          shrinkWrap: true,
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          children: [
            for (final id in chatEmojiIds)
              Material(
                color: const Color(0xFFF4F4F4),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => Navigator.pop(context, id),
                  child: Padding(padding: const EdgeInsets.all(4), child: Image.asset('assets/emojis/$id.png')),
                ),
              ),
          ],
        ),
      ),
    ),
  );
  if (chosen == null) return;
  await StrikeStore.setEmoji(chosen);
}

class _CountText extends StatelessWidget {
  const _CountText({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text('عدد المستخدمين', textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600, shadows: _glow)),
        Text('$count', textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, shadows: _glow)),
      ],
    );
  }
}

/// Gray empty app tile with طفشان؟ running down its left side, same turn as the bank hub.
class _BoredMark extends StatelessWidget {
  const _BoredMark();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: const [
        _EmptyAppIcon(),
        SizedBox(width: 1),
        _VerticalBored(),
        SizedBox(width: 6),
        _HorrorAppIcon(),
        SizedBox(width: 1),
        _VerticalHorror(),
      ],
    );
  }
}

class _EmptyAppIcon extends StatelessWidget {
  const _EmptyAppIcon();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.maxHeight;
        return GestureDetector(
          key: const Key('arena-entry'),
          onTap: () => Navigator.pushNamed(context, AppRoutes.arena),
          child: SizedBox(
            width: side,
            height: side,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(side * 0.22),
              child: Image.asset('assets/arena/game_icon_256.png', fit: BoxFit.cover),
            ),
          ),
        );
      },
    );
  }
}

class _VerticalBored extends StatelessWidget {
  const _VerticalBored();

  @override
  Widget build(BuildContext context) {
    return const RotatedBox(
      quarterTurns: 3,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          'طفشان؟',
          style: TextStyle(color: Color(0xFFFF2A2A), fontSize: 16, fontWeight: FontWeight.w800, height: 1),
        ),
      ),
    );
  }
}

/// ليالي الرصاص | نوتشى سفينتسا — opens the offline horror game.
class _HorrorAppIcon extends StatelessWidget {
  const _HorrorAppIcon();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.maxHeight;
        return GestureDetector(
          key: const Key('horror-entry'),
          onTap: () => Navigator.pushNamed(context, AppRoutes.horror),
          child: SizedBox(
            width: side,
            height: side,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(side * 0.22),
              child: Image.asset('assets/horror/horror_icon_256.png', fit: BoxFit.cover),
            ),
          ),
        );
      },
    );
  }
}

class _VerticalHorror extends StatelessWidget {
  const _VerticalHorror();

  @override
  Widget build(BuildContext context) {
    return const RotatedBox(
      quarterTurns: 3,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          'رعب؟',
          style: TextStyle(color: Color(0xFFFF2A2A), fontSize: 16, fontWeight: FontWeight.w800, height: 1),
        ),
      ),
    );
  }
}

class _ChatButton extends StatelessWidget {
  const _ChatButton({required this.onPick});

  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: IconButton(
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
        iconSize: 16,
        onPressed: onPick,
        icon: const Icon(Icons.chat_bubble_outline, color: Colors.white, size: 16),
      ),
    );
  }
}

class _PopEmoji extends StatelessWidget {
  const _PopEmoji({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(id),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
      child: Image.asset('assets/emojis/$id.png', width: 22, height: 22, gaplessPlayback: true),
    );
  }
}
