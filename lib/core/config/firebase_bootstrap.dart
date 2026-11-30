import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

/// Tracks honest Firebase bootstrap state without crashing or faking cloud sync.
class FirebaseBootstrapResult {
  const FirebaseBootstrapResult({
    required this.isInitialized,
    required this.isEmulatorEnabled,
    required this.statusMessage,
  });

  final bool isInitialized;
  final bool isEmulatorEnabled;
  final String statusMessage;
}

class FirebaseBootstrap {
  FirebaseBootstrap._();

  static const bool _useEmulators = bool.fromEnvironment(
    'USE_FIREBASE_EMULATORS',
    defaultValue: false,
  );

  static Future<FirebaseBootstrapResult> initializeSafely() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      if (_useEmulators) {
        const host = kIsWeb ? 'localhost' : '10.0.2.2';
        await FirebaseAuth.instance.useAuthEmulator(host, 9099);
        FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
        FirebaseFunctions.instanceFor(
          region: 'asia-south1',
        ).useFunctionsEmulator(host, 5001);
        await FirebaseStorage.instance.useStorageEmulator(host, 9199);
      }

      return FirebaseBootstrapResult(
        isInitialized: true,
        isEmulatorEnabled: _useEmulators,
        statusMessage: _useEmulators
            ? 'Firebase vyaparvoice-c8353 initialized (Emulator mode).'
            : 'Firebase vyaparvoice-c8353 connected.',
      );
    } on UnsupportedError catch (e) {
      return FirebaseBootstrapResult(
        isInitialized: false,
        isEmulatorEnabled: _useEmulators,
        statusMessage:
            'Firebase platform unsupported here (${e.message ?? ""}). Using local persistence.',
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Firebase initialization failed: $e');
      }
      return FirebaseBootstrapResult(
        isInitialized: false,
        isEmulatorEnabled: _useEmulators,
        statusMessage: 'Firebase unavailable ($e). Running local persistence.',
      );
    }
  }
}
