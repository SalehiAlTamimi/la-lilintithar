import 'package:material_ui/material_ui.dart';

import '../data/strike_store.dart';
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
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Text('عدد المستخدمين', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600, shadows: _glow)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 2),
            child: Text('$_count', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, shadows: _glow)),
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
