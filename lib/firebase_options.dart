import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static const FirebaseOptions currentPlatform = android;

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'REDACTED-FOR-PUBLIC-BUILD-CHECK',
    appId: '1:464070249537:android:7017c0c2e1b440f5890ac0',
    messagingSenderId: '464070249537',
    projectId: 'crdts-b4102',
    storageBucket: 'crdts-b4102.firebasestorage.app',
  );
}
