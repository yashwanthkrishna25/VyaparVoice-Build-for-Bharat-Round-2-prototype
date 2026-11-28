# VyaparVoice — Phase 1 Architecture & Setup Guide

## Phase 1 Summary
Phase 1 establishes the clean Flutter voice architecture, brand theme, bounded conversation state machine, language selector (`te-IN`, `hi-IN`, `en-IN`), and manual transcript fallback without pretending unconfigured cloud services are live.

## Missing Setup Requirements Found During Inspection
1. **Android SDK**: `ANDROID_HOME` points to `C:\Users\Yashwanth\AppData\Local\Android\Sdk`, but the SDK folder / `adb.exe` is not installed there yet.
   - Install Android Studio or Android Command-line Tools and SDK Platform / Build-Tools / Platform-Tools.
   - Run `flutter doctor --android-licenses` and verify `flutter doctor`.
2. **Firebase Project & FlutterFire Configuration** (needed before Phase 6):
   - Firebase CLI (`15.34.0`) and FlutterFire CLI (`1.4.1`) are installed and logged in.
   - Create/select a Firebase project and run:
     ```bash
     flutterfire configure
     firebase init firestore functions storage
     ```
3. **Google Cloud APIs & Secrets** (needed before Phases 4, 7, 8):
   - Enable **Cloud Speech-to-Text API (V2)**, **Cloud Text-to-Speech API**, and **Gemini API** in Google Cloud Console.
   - Enable billing on the Firebase/Google Cloud project (Blaze plan required for outbound Cloud Functions & Cloud STT/TTS).
   - Store privileged keys only in Firebase Functions Secrets:
     ```bash
     firebase functions:secrets:set GEMINI_API_KEY
     ```
4. **Firebase App Check** (recommended before production release):
   - Configure Play Integrity for Android and reCAPTCHA Enterprise for Web.
5. **Local Emulators** (recommended for Phases 4–9 testing):
   - Run `firebase emulators:start` once `firebase.json` and `functions/` are initialized.
   - Note: Docker is not currently installed on this machine (not required for standard Node.js Firebase emulators, though Java 17 is already installed for Firestore emulator).

## Implementation Phases
- **Phase 1 (Complete)**: Project scaffold, brand theme, provider interfaces, bounded conversation state machine, animated multilingual UI, manual transcript fallback, unit & widget tests.
- **Phase 2**: Integrate `speech_to_text` on Android (`te-IN`, `hi-IN`, `en-IN`) + permission/error handling.
- **Phase 3/4**: Firebase Cloud Functions + Gemini structured JSON intent parser + schema validation.
- **Phase 5**: Multi-turn clarification & shop directory lookup.
- **Phase 6**: Firebase Auth, Firestore shop-scoped ledger, idempotent atomic writes.
- **Phase 7**: `flutter_tts` + Google Cloud TTS / optional Gemini TTS.
- **Phase 8**: `record` + Firebase Storage temporary upload + Google Cloud STT V2.
- **Phase 9**: Offline recovery, App Check, security rules audit, and device QA.

