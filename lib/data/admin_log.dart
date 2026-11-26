import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class AdminLogEntry {
  const AdminLogEntry({required this.user, required this.time, required this.action});

  final String user;
  final DateTime time;
  final String action;
}

class AdminLog {
  static Future<void> add(String user, String action) async {
    if (Firebase.apps.isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('adminLogs').add({
        'user': user.trim().isEmpty ? uid : user.trim(),
        'action': action,
        'uid': uid,
        'time': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  static Stream<List<AdminLogEntry>> watch() {
    if (Firebase.apps.isEmpty) return Stream.value(const []);
    return FirebaseFirestore.instance.collection('adminLogs').orderBy('time', descending: true).limit(80).snapshots().map((snap) {
      final rows = <AdminLogEntry>[];
      for (final doc in snap.docs) {
        final data = doc.data();
        final time = data['time'];
        if (time is! Timestamp) continue;
        rows.add(AdminLogEntry(
          user: data['user'] as String? ?? '',
          time: time.toDate(),
          action: data['action'] as String? ?? '',
        ));
      }
      return rows;
    });
  }
}
