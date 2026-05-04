import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show kIsWeb, TargetPlatform, defaultTargetPlatform;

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
      case TargetPlatform.linux:
        return linux;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyD-1P4a7-R8twd339hiEKX5Zl0jar0ZWMo',
    appId: '1:438581749036:web:a0892495fd07e13bb3b889',
    messagingSenderId: '438581749036',
    projectId: 'lab2-app-a675a',
    authDomain: 'lab2-app-a675a.firebaseapp.com',
    storageBucket: 'lab2-app-a675a.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyD-1P4a7-R8twd339hiEKX5Zl0jar0ZWMo',
    appId: '1:438581749036:web:a0892495fd07e13bb3b889',
    messagingSenderId: '438581749036',
    projectId: 'lab2-app-a675a',
    authDomain: 'lab2-app-a675a.firebaseapp.com',
    storageBucket: 'lab2-app-a675a.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyD-1P4a7-R8twd339hiEKX5Zl0jar0ZWMo',
    appId: '1:438581749036:web:a0892495fd07e13bb3b889',
    messagingSenderId: '438581749036',
    projectId: 'lab2-app-a675a',
    authDomain: 'lab2-app-a675a.firebaseapp.com',
    storageBucket: 'lab2-app-a675a.firebasestorage.app',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyD-1P4a7-R8twd339hiEKX5Zl0jar0ZWMo',
    appId: '1:438581749036:web:a0892495fd07e13bb3b889',
    messagingSenderId: '438581749036',
    projectId: 'lab2-app-a675a',
    authDomain: 'lab2-app-a675a.firebaseapp.com',
    storageBucket: 'lab2-app-a675a.firebasestorage.app',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyD-1P4a7-R8twd339hiEKX5Zl0jar0ZWMo',
    appId: '1:438581749036:web:a0892495fd07e13bb3b889',
    messagingSenderId: '438581749036',
    projectId: 'lab2-app-a675a',
    authDomain: 'lab2-app-a675a.firebaseapp.com',
    storageBucket: 'lab2-app-a675a.firebasestorage.app',
  );

  static const FirebaseOptions linux = FirebaseOptions(
    apiKey: 'AIzaSyD-1P4a7-R8twd339hiEKX5Zl0jar0ZWMo',
    appId: '1:438581749036:web:a0892495fd07e13bb3b889',
    messagingSenderId: '438581749036',
    projectId: 'lab2-app-a675a',
    authDomain: 'lab2-app-a675a.firebaseapp.com',
    storageBucket: 'lab2-app-a675a.firebasestorage.app',
  );
}