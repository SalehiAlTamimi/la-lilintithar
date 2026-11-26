import 'package:material_ui/material_ui.dart';

import '../data/favorite_store.dart';

const starBlue = Color(0xFF0A3A86);

class PlaceStar extends StatelessWidget {
  const PlaceStar({super.key, required this.place, this.size = 18});

  final FavoritePlace place;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: FavoriteStore.instance,
      builder: (context, _) {
        final saved = FavoriteStore.instance.contains(place);
        return GestureDetector(
          onTap: () async {
            final result = await FavoriteStore.instance.toggle(place);
            if (result != FavoriteToggle.limited || !context.mounted) return;
            await showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                content: const Text('حد اقصى 5 للتفضيل!', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('حسنًا')),
                ],
              ),
            );
          },
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Icon(saved ? Icons.star : Icons.star_border, color: starBlue, size: size),
          ),
        );
      },
    );
  }
}
