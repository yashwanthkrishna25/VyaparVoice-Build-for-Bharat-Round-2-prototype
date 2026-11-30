import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/app_config.dart';
import 'core/config/firebase_bootstrap.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/shop_repository.dart';
import 'data/services/local_shop_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}');
  };

  LocalShopDatabase db = LocalShopDatabase();
  try {
    final prefs = await SharedPreferences.getInstance().timeout(
      const Duration(seconds: 2),
    );
    final loadedDb = LocalShopDatabase(prefs);
    await loadedDb.init();
    db = loadedDb;
  } catch (e) {
    debugPrint('Local DB bootstrap fallback: $e');
  }

  runApp(
    ProviderScope(
      overrides: [localShopDatabaseProvider.overrideWithValue(db)],
      child: const VyaparVoiceApp(),
    ),
  );
}

class VyaparVoiceApp extends ConsumerStatefulWidget {
  const VyaparVoiceApp({super.key});

  @override
  ConsumerState<VyaparVoiceApp> createState() => _VyaparVoiceAppState();
}

class _VyaparVoiceAppState extends ConsumerState<VyaparVoiceApp> {
  late final GoRouter _router = createAppRouter(initialLocation: '/');

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(shopControllerProvider.notifier).initialize();
      await _initFirebaseInBackground();
    });
  }

  Future<void> _initFirebaseInBackground() async {
    if (!kIsWeb && defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    const geminiDeployed = bool.fromEnvironment(
      'GEMINI_BACKEND_DEPLOYED',
      defaultValue: false,
    );
    try {
      final fb = await FirebaseBootstrap.initializeSafely();
      if (!mounted) return;
      ref
          .read(appConfigControllerProvider.notifier)
          .update(
            AppConfig(
              isFirebaseConfigured: fb.isInitialized,
              isEmulatorMode: fb.isEmulatorEnabled,
              isGeminiBackendConfigured: geminiDeployed,
              firebaseStatusMessage: fb.statusMessage,
            ),
          );
      ref
          .read(shopControllerProvider.notifier)
          .setFirebaseConnected(fb.isInitialized);
    } catch (e) {
      debugPrint('Background Firebase bootstrap skipped: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'VyaparVoice',
      debugShowCheckedModeBanner: false,
      theme: VyaparTheme.light(),
      routerConfig: _router,
    );
  }
}
