import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

class TrendBoard {
  static Future<List<String>> topThree() async {
    if (Firebase.apps.isEmpty) return const [];
    final snap = await FirebaseFirestore.instance.collection('userFavorites').get();
    final counts = <String, int>{};
    for (final doc in snap.docs) {
      final data = doc.data();
      if (data['active'] == false) continue;
      final names = data['names'];
      if (names is! List) continue;
      for (final name in names) {
        if (name is! String || name.trim().isEmpty) continue;
        counts[name] = (counts[name] ?? 0) + 1;
      }
    }
    final ranked = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return [for (final entry in ranked.take(3)) entry.key];
  }

  static int weekNumber(DateTime date) {
    final start = DateTime(date.year, 1, 1);
    return 1 + date.difference(start).inDays ~/ 7;
  }
}
