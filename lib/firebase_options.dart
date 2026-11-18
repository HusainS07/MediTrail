import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDZ0p43dRofMEE8jfB_E8YbLQiPLNminZQ',
    appId: '1:437175949366:web:62f0ea5e44e202a433a097',
    messagingSenderId: '437175949366',
    projectId: 'meditrail-70a6c',
    authDomain: 'meditrail-70a6c.firebaseapp.com',
    storageBucket: 'meditrail-70a6c.firebasestorage.app',
    measurementId: 'G-CTK9MHQ1V0',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyB8QZJOKGnlWd45DYzHlXoXWXaYHfk6-wU',
    appId: '1:437175949366:android:870524733452f15933a097',
    messagingSenderId: '437175949366',
    projectId: 'meditrail-70a6c',
    storageBucket: 'meditrail-70a6c.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAflBh_Zg2hERTrjo-YUOx4RmFNl2VErP8',
    appId: '1:437175949366:ios:20d9f407ef069ff333a097',
    messagingSenderId: '437175949366',
    projectId: 'meditrail-70a6c',
    storageBucket: 'meditrail-70a6c.firebasestorage.app',
    iosClientId: '437175949366-vk6mukhkmi0dn6394da73bjaegcddd86.apps.googleusercontent.com',
    iosBundleId: 'com.example.meditrial',
  );
  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyAflBh_Zg2hERTrjo-YUOx4RmFNl2VErP8',
    appId: '1:437175949366:ios:20d9f407ef069ff333a097',
    messagingSenderId: '437175949366',
    projectId: 'meditrail-70a6c',
    storageBucket: 'meditrail-70a6c.firebasestorage.app',
    iosClientId: '437175949366-vk6mukhkmi0dn6394da73bjaegcddd86.apps.googleusercontent.com',
    iosBundleId: 'com.example.meditrial',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyDZ0p43dRofMEE8jfB_E8YbLQiPLNminZQ',
    appId: '1:437175949366:web:ec93a417ddd95a3933a097',
    messagingSenderId: '437175949366',
    projectId: 'meditrail-70a6c',
    authDomain: 'meditrail-70a6c.firebaseapp.com',
    storageBucket: 'meditrail-70a6c.firebasestorage.app',
    measurementId: 'G-LKQCXHHFQN',
  );
}
