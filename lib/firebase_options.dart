import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Android values from google-services.json, iOS values from
/// ios/Runner/GoogleService-Info.plist, web values from the Firebase
/// console Web app. All three belong to project la-lilintithar.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      TargetPlatform.iOS => ios,
      _ => throw UnsupportedError('Firebase is configured for Android, iOS, and web.'),
    };
  }

  static bool get configured {
    final options = currentPlatform;
    return options.projectId.isNotEmpty && options.appId.isNotEmpty && options.apiKey.isNotEmpty;
  }

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyBtd3v8mOK3BlQmPXsat-xUvg9Uv_G0jzE',
    appId: '1:281782123888:android:c9f9a688a794ea47d923b5',
    messagingSenderId: '281782123888',
    projectId: 'la-lilintithar',
    storageBucket: 'la-lilintithar.firebasestorage.app',
  );

  static const ios = FirebaseOptions(
    apiKey: 'AIzaSyCwLkt4MrQhUn4PjLe0Yx-UJFCkS7guwyo',
    appId: '1:281782123888:ios:a06002b8a3a88bf5d923b5',
    messagingSenderId: '281782123888',
    projectId: 'la-lilintithar',
    authDomain: 'la-lilintithar.firebaseapp.com',
    storageBucket: 'la-lilintithar.firebasestorage.app',
    iosBundleId: 'com.lalilintithar.app',
  );

  static const web = FirebaseOptions(
    apiKey: 'AIzaSyC-8yQBxBFfBbASfE0z6vf8AJiCbd8JXQ4',
    appId: '1:281782123888:web:6c96c1680f6faf84d923b5',
    messagingSenderId: '281782123888',
    projectId: 'la-lilintithar',
    authDomain: 'la-lilintithar.firebaseapp.com',
    storageBucket: 'la-lilintithar.firebasestorage.app',
  );
}
