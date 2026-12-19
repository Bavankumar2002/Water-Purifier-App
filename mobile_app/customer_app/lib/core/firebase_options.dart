import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    throw UnsupportedError(
      'DefaultFirebaseOptions are configured for Android only.',
    );
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC6qYRxmd5rubt8qF9fyuSF0cNcsNfQMxg',
    appId: '1:120066276809:android:8b07b6d21d71392da33c18',
    messagingSenderId: '120066276809',
    projectId: 'water-purifier-app-6ffed',
    storageBucket: 'water-purifier-app-6ffed.firebasestorage.app',
  );
}
