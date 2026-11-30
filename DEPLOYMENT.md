# VyaparVoice Deployment Guide (`DEPLOYMENT.md`)

## 1. Local Development (Without Firebase Credentials)
```bash
flutter pub get
flutter run -d web-server --web-port 8080
```
Runs with real local persistence (`SharedPreferences`) and an explicit Development Auth / Sample Sandbox notice.

## 2. Firebase Emulator Testing
```bash
cd functions && npm install && npm run build && cd ..
firebase emulators:start
flutter run -d web-server --web-port 8080 --dart-define=USE_FIREBASE_EMULATORS=true
```

## 3. Docker Compose (Flutter Web + Nginx)
```bash
docker compose up --build
```
Serves the production Flutter Web bundle at `http://localhost:8080` with SPA fallback routing (`nginx.conf`) and zero embedded private keys.

## 4. Android Production Build
Once Android SDK is installed at `ANDROID_HOME`:
```bash
flutterfire configure
flutter build apk --release
```

