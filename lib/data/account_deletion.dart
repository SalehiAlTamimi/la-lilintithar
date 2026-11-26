import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'favorite_store.dart';
import 'wallpaper_store.dart';

class AccountDeletion {
  /// Deletes the signed-in account, then its personal Firestore records.
  /// Null when the account is gone.
  static Future<String?> deleteWithPassword(String password) async {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email;
    if (user == null || email == null) return 'سجل الدخول أولاً';
    try {
      final credential = EmailAuthProvider.credential(email: email, password: password);
      await user.reauthenticateWithCredential(credential);
      final uid = user.uid;
      final db = FirebaseFirestore.instance;
      final account = await db.collection('accounts').doc(uid).get();
      final username = (account.data()?['username'] as String?)?.trim() ?? '';
      final batch = db.batch();
      batch.delete(db.collection('accounts').doc(uid));
      batch.delete(db.collection('userFavorites').doc(uid));
      batch.delete(db.collection('strikes').doc(uid));
      batch.delete(db.collection('registry').doc(uid));
      if (username.isNotEmpty) {
        final nameRef = db.collection('usernames').doc(username);
        final name = await nameRef.get();
        if (name.data()?['uid'] == uid) batch.delete(nameRef);
      }
      await batch.commit();
      final waits = await db.collection('placeWaits').where('uid', isEqualTo: uid).get();
      for (final doc in waits.docs) {
        await doc.reference.delete();
      }
      await user.delete();
      await FavoriteStore.instance.ensureLoaded();
      await WallpaperStore.instance.ensureLoaded();
      return null;
    } on FirebaseAuthException catch (error) {
      if (error.code == 'wrong-password' || error.code == 'invalid-credential') return 'كلمة السر غير صحيحة';
      if (error.code == 'requires-recent-login') return 'أعد تسجيل الدخول ثم حاول الحذف مرة أخرى';
      return 'تعذر حذف الحساب';
    } catch (_) {
      return 'تعذر حذف الحساب';
    }
  }
}
