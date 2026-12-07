import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'favorite_store.dart';
import 'strike_store.dart';
import 'wallpaper_store.dart';

class AuthService {
  static bool get ready => Firebase.apps.isNotEmpty;

  static User? get user => ready ? FirebaseAuth.instance.currentUser : null;

  static bool get canEnter => user?.emailVerified == true;

  static Future<String?> signUp({required String email, required String password}) async {
    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await credential.user?.sendEmailVerification();
      await FavoriteStore.instance.ensureLoaded();
      await WallpaperStore.instance.ensureLoaded();
      await StrikeStore.ensureRegistered();
      return null;
    } on FirebaseAuthException catch (error) {
      return _message(error.code);
    } catch (_) {
      return 'تعذر إنشاء الحساب';
    }
  }

  static Future<String?> signIn({required String email, required String password}) async {
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await FavoriteStore.instance.ensureLoaded();
      await WallpaperStore.instance.ensureLoaded();
      await StrikeStore.ensureRegistered();
      return null;
    } on FirebaseAuthException catch (error) {
      return _message(error.code);
    } catch (_) {
      return 'تعذر تسجيل الدخول';
    }
  }

  static Future<bool> reloadVerified() async {
    final current = user;
    if (current == null) return false;
    await current.reload();
    return FirebaseAuth.instance.currentUser?.emailVerified ?? false;
  }

  /// Null when Firebase accepted the reset email. Otherwise a short Arabic message.
  static Future<String?> sendPasswordReset(String email) async {
    final trimmed = email.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed)) {
      return 'اكتب بريدًا صحيحًا';
    }
    if (!ready) return 'تعذر إرسال الرابط';
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: trimmed);
      return null;
    } on FirebaseAuthException catch (error) {
      return _resetMessage(error.code);
    } catch (_) {
      return 'تعذر إرسال رابط إعادة التعيين';
    }
  }

  static Future<String?> resendVerification() async {
    final current = user;
    if (current == null) return 'سجل الدخول أولاً';
    try {
      await current.sendEmailVerification();
      return null;
    } on FirebaseAuthException catch (error) {
      return _message(error.code);
    } catch (_) {
      return 'تعذر إعادة إرسال الرابط';
    }
  }

  static Future<void> signOut() async {
    if (!ready) return;
    await FirebaseAuth.instance.signOut();
    await FavoriteStore.instance.ensureLoaded();
    await WallpaperStore.instance.ensureLoaded();
  }

  static String _resetMessage(String code) {
    return switch (code) {
      'invalid-email' || 'missing-email' => 'البريد غير صحيح',
      'user-not-found' => 'لا يوجد حساب بهذا البريد',
      'too-many-requests' => 'محاولات كثيرة. حاول لاحقًا',
      'network-request-failed' => 'تعذر الاتصال',
      _ => 'تعذر إرسال رابط إعادة التعيين',
    };
  }

  static String _message(String code) {
    return switch (code) {
      'invalid-email' => 'البريد غير صحيح',
      'email-already-in-use' => 'هذا البريد مسجل من قبل',
      'weak-password' => 'كلمة المرور قصيرة. استخدم 6 أحرف على الأقل',
      'invalid-credential' || 'wrong-password' || 'user-not-found' => 'البريد أو كلمة المرور غير صحيحة',
      'user-disabled' => 'هذا الحساب موقوف',
      'too-many-requests' => 'محاولات كثيرة. حاول لاحقًا',
      'network-request-failed' => 'تعذر الاتصال',
      'operation-not-allowed' => 'فعّل تسجيل البريد وكلمة المرور في Firebase',
      _ => 'تعذر إكمال العملية',
    };
  }
}
