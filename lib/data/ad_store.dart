import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

const adAdminEmail = 'saleh.altamimi2023@gmail.com';
const adEmptyLine = 'لا شركة تعرض جديد هنا في الوقت الحالي.';
const adLife = Duration(days: 30);

class LiveAd {
  const LiveAd({required this.bytes, required this.createdAt});

  final Uint8List bytes;
  final DateTime createdAt;
}

class AdStore {
  static bool get ready => Firebase.apps.isNotEmpty;

  static bool get isAdmin {
    if (!ready) return false;
    final user = FirebaseAuth.instance.currentUser;
    return user != null && user.emailVerified && user.email == adAdminEmail;
  }

  static Stream<List<LiveAd>> watch(String slot) {
    if (!ready) return Stream.value(const []);
    return FirebaseFirestore.instance.collection('ads').where('slot', isEqualTo: slot).snapshots().map((snap) {
      final now = DateTime.now();
      final ads = <LiveAd>[];
      for (final doc in snap.docs) {
        final data = doc.data();
        final created = data['createdAt'];
        final image = data['image'];
        if (created is! Timestamp || image is! String || image.isEmpty) continue;
        final at = created.toDate();
        if (now.difference(at) >= adLife) continue;
        try {
          ads.add(LiveAd(bytes: base64Decode(image), createdAt: at));
        } catch (_) {}
      }
      ads.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return ads;
    });
  }

  static Future<String?> publish(String slot, Uint8List bytes) async {
    if (!isAdmin) return 'رفع الإعلان للمدير فقط';
    if (bytes.length > 500000) return 'الصورة كبيرة. اختر صورة أصغر';
    try {
      await FirebaseFirestore.instance.collection('ads').add({
        'slot': slot,
        'image': base64Encode(bytes),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return null;
    } catch (_) {
      return 'تعذر رفع الصورة';
    }
  }
}

/// Arabic words, English digits. An ad older than 30 days is not shown.
String adAge(DateTime uploaded, DateTime now) {
  final minutes = now.difference(uploaded).inMinutes;
  if (minutes < 1) return 'منذ أقل من دقيقة';
  if (minutes < 60) return 'منذ $minutes ${_unit(minutes, 'دقيقة', 'دقيقتين', 'دقائق', 'دقيقة')}';
  final hours = minutes ~/ 60;
  if (hours < 24) return 'منذ $hours ${_unit(hours, 'ساعة', 'ساعتين', 'ساعات', 'ساعة')}';
  final days = hours ~/ 24;
  return 'منذ $days ${_unit(days, 'يوم', 'يومين', 'أيام', 'يوماً')}';
}

String _unit(int count, String one, String two, String few, String many) {
  if (count == 1) return one;
  if (count == 2) return two;
  if (count >= 3 && count <= 10) return few;
  return many;
}
