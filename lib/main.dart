import 'dart:ui';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:rive/rive.dart' as rive;
import 'package:whispr/features/notifications/data/push_notification_service.dart';
import 'app/env.dart';
import 'app/theme.dart';
import 'app/palette.dart';
import 'app/router.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load local service credentials from the gitignored asset so plain
  // `flutter run` / `flutter build apk` work without extra flags.
  await AppEnv.load();

  try {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  } catch (e) {
    debugPrint('Failed to lock orientation: $e');
  }

  try {
    await FlutterDisplayMode.setHighRefreshRate();
  } catch (e) {
    debugPrint('Failed to set high refresh rate: $e');
  }

  try {
    await rive.RiveNative.init();
  } catch (e) {
    debugPrint('Rive init failed: $e');
  }

  var firebaseReady = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseReady = true;
  } catch (e, st) {
    debugPrint('Firebase init failed: $e\n$st');
  }

  if (firebaseReady) {
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  // Show the UI first; push setup must never block or crash app start-up.
  runApp(const ProviderScope(child: UndertoneApp()));

  if (firebaseReady) {
    _initPush();
  }
}

Future<void> _initPush() async {
  try {
    await PushNotificationService.instance
        .initialize(navigatorKey: rootNavigatorKey);
  } catch (e, st) {
    debugPrint('Push init failed: $e\n$st');
    FirebaseCrashlytics.instance.recordError(e, st);
  }
}

class UndertoneApp extends ConsumerWidget {
  const UndertoneApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      // The Android "recent apps" card uses this title (via SystemChrome),
      // not only the manifest label.
      title: 'Undertone',
      debugShowCheckedModeBanner: false,
      theme: WTheme.light,
      darkTheme: WTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        // Keep the shared palette in step with the active theme.
        NewPalette.sync(context);
        return child ?? const SizedBox.shrink();
      },
    );
  }
}
