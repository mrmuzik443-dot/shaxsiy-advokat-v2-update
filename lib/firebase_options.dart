// Firebase configuration for project shaxsiy-advokat-v2.
// ignore_for_file: lines_longer_than_80_chars, avoid_classes_with_only_static_members
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for '
          '$defaultTargetPlatform.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyClTI4O_O1hUvHK0Xceuya8FL8ejTyHqFQ',
    appId: '1:46301372386:web:cebbcfa0f16f48966163bb',
    messagingSenderId: '46301372386',
    projectId: 'shaxsiy-advokat-v2',
    authDomain: 'shaxsiy-advokat-v2.firebaseapp.com',
    storageBucket: 'shaxsiy-advokat-v2.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyClTI4O_O1hUvHK0Xceuya8FL8ejTyHqFQ',
    appId: '1:46301372386:android:cebbcfa0f16f48966163bb',
    messagingSenderId: '46301372386',
    projectId: 'shaxsiy-advokat-v2',
    storageBucket: 'shaxsiy-advokat-v2.firebasestorage.app',
  );
}
