import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopnexa/core/config/app_env.dart';
import 'package:shopnexa/core/routes/app_router.dart';
import 'package:shopnexa/core/theme/app_theme.dart';
import 'package:shopnexa/core/services/local_storage_service.dart';
import 'package:shopnexa/features/auth/presentation/providers/auth_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:shopnexa/firebase_options.dart';
import 'package:shopnexa/core/services/app_notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1️⃣ Parallelize storage loading and environment setup
  final prefsFuture = SharedPreferences.getInstance();
  const envFile =
      kDebugMode ? 'assets/config/app.env' : 'assets/config/app.production.env';
  try {
    await AppEnv.load(filename: envFile);
  } catch (e) {
    debugPrint('⚠️ Warning: Failed to load $envFile: $e');
    try {
      await AppEnv.load(filename: 'assets/config/app.env');
    } catch (_) {}
  }

  // 2️⃣ Initialize Firebase (reads keys from AppEnv). Every feature depends
  // on it, so a failure is shown to the user instead of launching a
  // half-working app.
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  } catch (e) {
    debugPrint('❌ Firebase initialization failed: $e');
    runApp(const StartupErrorApp(onRetry: main));
    return;
  }

  // 3️⃣ Initialize Dynamic Notifications (FCM & Local notifications)
  try {
    await AppNotificationService.instance.initialize();
  } catch (e) {
    debugPrint('⚠️ Warning: Notification service initialization skipped: $e');
  }

  // 3️⃣ Crashlytics — only in production when enabled
  try {
    if (AppEnv.enableCrashlytics) {
      FlutterError.onError = (errorDetails) {
        FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
      };
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
    }
  } catch (e) {
    debugPrint('⚠️ Warning: Crashlytics setup skipped: $e');
  }

  // 4️⃣ Resolve local preferences and inject into Riverpod
  final sharedPrefs = await prefsFuture;
  // One-off cleanup of personal data older versions cached in plain text.
  await LocalStorageService(sharedPrefs).purgeLegacyData();

  final stripePublishableKey = AppEnv.stripePublishableKey;
  if (stripePublishableKey.isNotEmpty) {
    Stripe.publishableKey = stripePublishableKey;
    await Stripe.instance.applySettings();
  }

  runApp(
    ProviderScope(
      overrides: [
        localStorageServiceProvider.overrideWithValue(
          LocalStorageService(sharedPrefs),
        ),
      ],
      child: const ShopNexaApp(),
    ),
  );
}

/// Shown when Firebase cannot be initialised (bad config / no connectivity at
/// first launch) so the user gets a clear message and a retry instead of a
/// broken app.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, size: 64),
                const SizedBox(height: 16),
                const Text(
                  "We couldn't start ShopNexa",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Please check your internet connection and try again.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(onPressed: onRetry, child: const Text('Retry')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ShopNexaApp extends ConsumerWidget {
  const ShopNexaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeModeStr = ref.watch(themeModeProvider);

    final ThemeMode themeMode;
    switch (themeModeStr) {
      case 'light':
        themeMode = ThemeMode.light;
        break;
      case 'dark':
        themeMode = ThemeMode.dark;
        break;
      default:
        themeMode = ThemeMode.system;
    }

    return MaterialApp.router(
      title: AppEnv.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
      // Analytics observer injected separately via GoRouter observer
    );
  }
}
