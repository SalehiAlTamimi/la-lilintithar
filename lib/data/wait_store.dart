import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'account_store.dart';
import 'strike_store.dart';
import 'wait_place.dart';

class WaitReport {
  const WaitReport({
    required this.waitLabel,
    required this.username,
    required this.uid,
    required this.updatedAt,
  });

  final String waitLabel;
  final String username;
  final String uid;
  final DateTime updatedAt;
}

class WaitStore {
  static const dailyLimit = 3;

  static bool get ready => Firebase.apps.isNotEmpty;

  static Stream<WaitReport?> watch(WaitPlace place) {
    if (!ready) return Stream.value(null);
    return FirebaseFirestore.instance.collection('placeWaits').doc(place.id).snapshots().map((snap) {
      final data = snap.data();
      if (data == null) return null;
      final at = data['updatedAt'];
      if (at is! Timestamp) return null;
      return WaitReport(
        waitLabel: data['waitLabel'] as String? ?? '',
        username: data['username'] as String? ?? '',
        uid: data['uid'] as String? ?? '',
        updatedAt: at.toDate(),
      );
    });
  }

  /// Null when the update is saved. Otherwise a short message for the user.
  static Future<String?> submit(WaitPlace place, String waitLabel) async {
    if (!ready) return 'سجل الدخول أولاً';
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'سجل الدخول أولاً';
    final accountRef = FirebaseFirestore.instance.collection('accounts').doc(user.uid);
    final waitRef = FirebaseFirestore.instance.collection('placeWaits').doc(place.id);
    final day = _day(DateTime.now());
    var shownName = user.email ?? '';
    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final account = await tx.get(accountRef);
        final data = account.data() ?? {};
        if (_isBanned(data)) throw StateError('banned');
        final count = data['updateDay'] == day ? (data['updatesToday'] as num?)?.toInt() ?? 0 : 0;
        if (count >= dailyLimit) throw StateError('limit');
        final username = (data['username'] as String?)?.trim();
        shownName = username == null || username.isEmpty ? (user.email ?? '') : username;
        tx.set(accountRef, {
          'updateDay': day,
          'updatesToday': count + 1,
        }, SetOptions(merge: true));
        tx.set(waitRef, {
          'category': place.category,
          'district': place.district,
          'neighborhood': place.neighborhood,
          'placeName': place.placeName,
          'waitLabel': waitLabel,
          'username': shownName,
          'uid': user.uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
      try {
        await StrikeStore.recordUpdate(shownName);
      } catch (_) {}
      return null;
    } on StateError catch (error) {
      if (error.message == 'limit') return 'بلغت الحد اليومي: 3 تحديثات';
      if (error.message == 'banned') {
        final message = await AccountStore().activeBanMessage();
        return message ?? 'هذا الحساب موقوف';
      }
      return 'تعذر حفظ التحديث';
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') return 'تعذر حفظ التحديث: قواعد البيانات لم تُنشر بعد';
      return 'تعذر حفظ التحديث';
    } catch (_) {
      return 'تعذر حفظ التحديث';
    }
  }

  static bool _isBanned(Map<String, dynamic> data) {
    if (data['banned'] != true) return false;
    final until = data['banUntil'];
    if (until is Timestamp && !until.toDate().isAfter(DateTime.now())) return false;
    return true;
  }

  static String _day(DateTime time) {
    final month = time.month.toString().padLeft(2, '0');
    final day = time.day.toString().padLeft(2, '0');
    return '${time.year}-$month-$day';
  }
}

/// A report older than this is shown as possibly out of date.
const waitStaleAfter = Duration(hours: 2);

const waitStaleLabel = 'قد لا يكون محدثاً';

bool waitIsStale(DateTime updated, DateTime now) => now.difference(updated) > waitStaleAfter;

String waitAgo(DateTime updated, DateTime now) {
  final minutes = now.difference(updated).inMinutes;
  if (minutes < 1) return 'قبل أقل من دقيقة';
  if (minutes < 60) return 'قبل $minutes ${_unit(minutes, 'دقيقة', 'دقيقتين', 'دقائق', 'دقيقة')}';
  final hours = minutes ~/ 60;
  if (hours < 24) return 'قبل $hours ${_unit(hours, 'ساعة', 'ساعتين', 'ساعات', 'ساعة')}';
  final days = hours ~/ 24;
  return 'قبل $days ${_unit(days, 'يوم', 'يومين', 'أيام', 'يوماً')}';
}

String _unit(int count, String one, String two, String few, String many) {
  if (count == 1) return one;
  if (count == 2) return two;
  if (count >= 3 && count <= 10) return few;
  return many;
}
