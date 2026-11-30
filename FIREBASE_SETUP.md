# Firebase Setup Guide (`FIREBASE_SETUP.md`)

1. **Install & Authenticate CLIs** (already verified on this machine):
   - `firebase login`
   - `flutterfire configure` inside `d:\Sclare_Project`
2. **Enable Required Firebase & Google Cloud Services**:
   - Firebase Authentication → **Phone Sign-In** (configure test phone numbers for dev).
   - Cloud Firestore → Native mode in `asia-south1`.
   - Firebase Cloud Functions (Blaze plan) → deploy from `functions/`.
   - Firebase Storage → deploy `storage.rules`.
   - Firebase App Check → Play Integrity (Android) and reCAPTCHA Enterprise (Web).
   - Enable Gemini API, Cloud Speech-to-Text V2, and Cloud Text-to-Speech in Google Cloud Console.
3. **Configure Server Secrets (NEVER in Flutter code)**:
   ```bash
   firebase functions:secrets:set GEMINI_API_KEY
   ```
4. **Deploy Rules, Indexes & Functions**:
   ```bash
   cd functions && npm install && npm run build && cd ..
   firebase deploy --only firestore:rules,firestore:indexes,storage,functions
   ```
5. **Run Local Firebase Emulators**:
   ```bash
   firebase emulators:start
   ```
   Pass `--dart-define=USE_FIREBASE_EMULATORS=true` when launching Flutter.

