import 'package:material_ui/material_ui.dart';

import '../data/wallpaper_store.dart';

/// Paints the signed-in account's wallpaper inside the phone column, behind a screen.
class WallpaperBackdrop extends StatefulWidget {
  const WallpaperBackdrop({super.key, required this.child});

  final Widget child;

  @override
  State<WallpaperBackdrop> createState() => _WallpaperBackdropState();
}

class _WallpaperBackdropState extends State<WallpaperBackdrop> {
  @override
  void initState() {
    super.initState();
    WallpaperStore.instance.addListener(_onWallpaper);
    WallpaperStore.instance.ensureLoaded();
  }

  @override
  void dispose() {
    WallpaperStore.instance.removeListener(_onWallpaper);
    super.dispose();
  }

  void _onWallpaper() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final bytes = WallpaperStore.instance.bytes;
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(scaffoldBackgroundColor: Colors.transparent),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Colors.white),
          if (bytes != null)
            Center(
              child: SizedBox(
                width: 402,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true),
                    const ColoredBox(color: Color(0x66FFFFFF)),
                  ],
                ),
              ),
            ),
          widget.child,
        ],
      ),
    );
  }
}
