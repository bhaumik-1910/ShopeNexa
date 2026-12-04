// firebase_options.dart — dynamically built from AppEnv (.env file)
// Run: flutterfire configure  OR  fill .env with your Firebase values.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import '../core/config/app_env.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return ios; // reuse iOS config for macOS
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions: ${defaultTargetPlatform.name} not configured.',
        );
    }
  }

  static FirebaseOptions get android => FirebaseOptions(
        apiKey: AppEnv.firebaseAndroidApiKey,
        appId: AppEnv.firebaseAndroidAppId,
        messagingSenderId: AppEnv.firebaseAndroidMessagingSenderId,
        projectId: AppEnv.firebaseAndroidProjectId,
        storageBucket: AppEnv.firebaseAndroidStorageBucket,
      );

  static FirebaseOptions get ios => FirebaseOptions(
        apiKey: AppEnv.firebaseIosApiKey,
        appId: AppEnv.firebaseIosAppId,
        messagingSenderId: AppEnv.firebaseIosMessagingSenderId,
        projectId: AppEnv.firebaseIosProjectId,
        storageBucket: AppEnv.firebaseIosStorageBucket,
        iosBundleId: AppEnv.firebaseIosBundleId,
      );

  static FirebaseOptions get web => FirebaseOptions(
        apiKey: AppEnv.firebaseWebApiKey,
        appId: AppEnv.firebaseWebAppId,
        messagingSenderId: AppEnv.firebaseWebMessagingSenderId,
        projectId: AppEnv.firebaseWebProjectId,
        storageBucket: AppEnv.firebaseWebStorageBucket,
        authDomain: AppEnv.firebaseWebAuthDomain,
        measurementId: AppEnv.firebaseWebMeasurementId,
      );
}
