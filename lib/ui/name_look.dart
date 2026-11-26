import 'package:material_ui/material_ui.dart';

final _arabic = RegExp(r'[\u0600-\u06FF]');
final _latin = RegExp(r'[A-Za-z]');

bool nameIsEnglish(String text) => _latin.hasMatch(text) && !_arabic.hasMatch(text);

TextStyle placeNameStyle(String text, {double size = 14, Color? color}) {
  if (nameIsEnglish(text)) {
    return TextStyle(
      fontFamily: 'Segoe Script',
      fontFamilyFallback: const ['Brush Script MT', 'Georgia', 'cursive'],
      fontSize: size + 3,
      fontWeight: FontWeight.w600,
      fontStyle: FontStyle.italic,
      letterSpacing: 0.3,
      color: color ?? const Color(0xFF16324F),
      height: 1.05,
    );
  }
  return TextStyle(
    fontFamily: 'Traditional Arabic',
    fontFamilyFallback: const ['Amiri', 'Noto Naskh Arabic', 'serif'],
    fontSize: size + 2,
    fontWeight: FontWeight.w700,
    color: color ?? const Color(0xFF4A2412),
    height: 1.05,
    shadows: const [Shadow(color: Color(0x334A2412), offset: Offset(0.4, 0.8), blurRadius: 0)],
  );
}
