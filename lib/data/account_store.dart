import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'strike_store.dart';

class SavedAccount {
  const SavedAccount({required this.email, required this.username, this.updates = 0, this.lastUpdate = '', this.verified = false});

  final String email;
  final String username;
  final int updates;
  final String lastUpdate;
  final bool verified;
}

class AccountStore {
  String? get _uid {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser?.uid;
  }

  Future<SavedAccount?> session() async {
    final userId = _uid;
    if (userId == null) return null;
    try {
      final snap = await FirebaseFirestore.instance.collection('accounts').doc(userId).get();
      final data = snap.data();
      if (data == null) return null;
      return SavedAccount(
        email: data['email'] as String? ?? '',
        username: data['username'] as String? ?? '',
        updates: (data['updates'] as num?)?.toInt() ?? 0,
        lastUpdate: data['lastUpdate'] as String? ?? '',
        verified: data['verified'] as bool? ?? false,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveProfile({
    required String email,
    required String username,
    required int updates,
    required String lastUpdate,
    bool verified = false,
  }) async {
    final userId = _uid;
    if (userId == null) return;
    try {
      final ref = FirebaseFirestore.instance.collection('accounts').doc(userId);
      final snap = await ref.get();
      final payload = <String, Object?>{
        'email': email.trim(),
        'username': username.trim(),
        'updates': updates,
        'lastUpdate': lastUpdate,
        'verified': verified,
      };
      if (!snap.exists) {
        payload['banned'] = false;
        payload['banReason'] = '';
        payload['banUntil'] = null;
      }
      await ref.set(payload, SetOptions(merge: true));
      final name = username.trim();
      if (name.isEmpty) return;
      final nameRef = FirebaseFirestore.instance.collection('usernames').doc(name);
      final existing = await nameRef.get();
      if (!existing.exists || existing.data()?['uid'] == userId) {
        await nameRef.set({'uid': userId, 'email': email.trim()});
      }
    } catch (_) {}
  }

  Future<bool> usernameTaken(String username) async {
    final userId = _uid;
    if (userId == null) return false;
    try {
      final snap = await FirebaseFirestore.instance.collection('usernames').doc(username.trim()).get();
      if (!snap.exists) return false;
      return snap.data()?['uid'] != userId;
    } catch (_) {
      return false;
    }
  }

  /// Empty when the account may enter. A past banUntil lifts the ban.
  Future<String?> activeBanMessage() async {
    final userId = _uid;
    if (userId == null) return null;
    try {
      final data = (await FirebaseFirestore.instance.collection('accounts').doc(userId).get()).data();
      if (data == null || data['banned'] != true) return null;
      final until = data['banUntil'];
      if (until is Timestamp && !until.toDate().isAfter(DateTime.now())) return null;
      final reason = (data['banReason'] as String? ?? '').trim();
      return reason.isEmpty ? 'هذا الحساب موقوف' : reason;
    } catch (_) {
      return null;
    }
  }

  Future<String?> setBan({
    required String username,
    required bool banned,
    String reason = '',
    DateTime? until,
  }) async {
    if (Firebase.apps.isEmpty) return 'Firebase غير جاهز';
    try {
      final name = await FirebaseFirestore.instance.collection('usernames').doc(username.trim()).get();
      final uid = name.data()?['uid'];
      if (uid is! String || uid.isEmpty) return 'لا يوجد حساب بهذا الاسم';
      await FirebaseFirestore.instance.collection('accounts').doc(uid).set({
        'banned': banned,
        'banReason': reason.trim(),
        'banUntil': until == null ? null : Timestamp.fromDate(until),
      }, SetOptions(merge: true));
      await FirebaseFirestore.instance.collection('userFavorites').doc(uid).set({
        'active': !banned,
      }, SetOptions(merge: true));
      if (banned) await StrikeStore.clear(uid, username.trim());
      return null;
    } catch (_) {
      return 'تعذر تحديث الحظر';
    }
  }
}

String? usernameIssue(String raw) {
  final name = raw.trim();
  if (name.isEmpty) return 'اكتب اسم المستخدم';
  if (RegExp('[A-Za-z]').hasMatch(name)) return 'الأحرف الإنجليزية غير مسموحة';
  final parts = name.split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
  if (parts.length < 2) return 'اكتب الاسم ثم حرفًا عربيًا منفصلًا';
  if (!RegExp(r'^[\u0621-\u064A]{2,}$').hasMatch(parts.first)) return 'الاسم الأول حروف عربية متصلة';
  var hasLetter = false;
  for (final part in parts.skip(1)) {
    final letter = RegExp(r'^[\u0621-\u064A]$').hasMatch(part);
    final digits = RegExp(r'^[0-9\u0660-\u0669]+$').hasMatch(part);
    if (!letter && !digits) return 'بعد الاسم: حرف عربي واحد، أو أرقام متصلة';
    if (letter) hasLetter = true;
  }
  if (!hasLetter) return 'أضف حرفًا عربيًا منفصلًا بعد الاسم';
  return null;
}
