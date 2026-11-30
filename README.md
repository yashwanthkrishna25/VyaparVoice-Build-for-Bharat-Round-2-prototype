<div align="center">

<img src="assets/images/vyapar_voice_logo.jpg" width="150" alt="VyaparVoice Logo" />

# VyaparVoice — *Bolo • Becho • Badhao*

**Your Entire Shop. One Simple Conversation.**

A multilingual (**Telugu • Hindi • English**), voice-first shop assistant, POS billing, UPI Soundbox, and digital Bahi-Khata built for India's small businesses.

[![Build for Bharat Round 2](https://img.shields.io/badge/Build%20for%20Bharat-Round%202%20Prototype-064E50?style=for-the-badge)](https://vyaparvoice-c8353.web.app)
[![Theme](https://img.shields.io/badge/Theme-Livelihoods%20%26%20Small%20Business-FF861A?style=for-the-badge)](#-why-vyaparvoice)
[![Zero API Keys Required](https://img.shields.io/badge/Docker%20Ready-Zero%20Secret%20Keys%20Needed-2E7D32?style=for-the-badge)](#-quick-start-for-judges--evaluators)
[![Live Demo](https://img.shields.io/badge/Live%20Web%20App-vyaparvoice--c8353.web.app-1565C0?style=for-the-badge)](https://vyaparvoice-c8353.web.app)

[Live Demo](https://vyaparvoice-c8353.web.app) • [Docker Quickstart](#-quick-start-for-judges--evaluators) • [Voice Capabilities](#-core-capabilities) • [Architecture](#-architecture--voice-pipeline) • [Environment Config](#-environment-variables) • [Documentation](#-documentation--submission-index)

</div>

---

## 🎯 Why VyaparVoice?

Over 63 million MSMEs and neighborhood kirana, medical, dairy, garment, and general stores across India run daily operations by juggling paper notebooks, calculators, and separate UPI soundboxes. Existing billing software forces shopkeepers to **type, tap through nested menus, and manage English-only forms**.

**VyaparVoice replaces forms with natural speech** in **Telugu (`te-IN`)**, **Hindi (`hi-IN`)**, and **English (`en-IN`)** — with an explicit AI confirmation loop so no entry changes ledger balances or stock without the shopkeeper's approval.

| Everyday Shop Task | Traditional Billing Apps | **VyaparVoice (Voice-First)** |
| :--- | :--- | :--- |
| **Record Cash / Udhaar Sale** | Search SKUs, type customer name, select ledger type | Speak once: *"Ramesh ki 2 kg rice 120 rupees udhaar"* → Confirm |
| **Update Prices & Stock** | Open inventory menu, locate product, edit fields manually | Speak price/stock change → AI reads back exact update → Confirm |
| **Check Today's Sales & Balance** | Navigate to reports and apply date filters | Ask aloud → Spoken + visual summary card in seconds |
| **UPI QR & Payment Alerts** | Paid third-party soundbox hardware + static QR sticker | Built-in dynamic `upi://pay` QR per bill + free AI Voice Soundbox |
| **GST / Thermal Receipts** | Generic unbranded bill formats | One-time shop branding setup with custom uploaded logo & GST details |

---

## ✨ Core Capabilities

- **🗣️ Trilingual Voice Assistant (`te-IN`, `hi-IN`, `en-IN`)**
  - Uses on-device/browser Speech-to-Text (`speech_to_text`) with an editable transcript input fallback and spoken replies via Text-to-Speech (`flutter_tts`).
  - Supports **Cash Sales**, **Customer Udhaar (Credit)**, **Payments Received**, **Shop Expenses**, **Price & Stock Updates**, and **Today's Sales / Balance Queries**.
- **✅ Mandatory Confirmation-Before-Commit Guardrail**
  - Every voice command is parsed into a structured draft card showing exact item/customer/amount/price changes (`actionSummary`), spoken back to the shopkeeper, and saved **only** after explicit confirmation (tap or voice).
- **🧾 One-Time Branded Billing & Dynamic UPI QR**
  - Upload a custom shop logo (`file_picker`), configure shop name/GSTIN/header details once, generate formatted thermal/GST bills, and render live scannable **`upi://pay` QR codes** (`qr_flutter`) compatible with PhonePe, Paytm, Google Pay, FamPay, and BHIM.
- **🔊 Built-In AI UPI Soundbox**
  - Announces incoming customer UPI payments aloud in the shopkeeper's selected language (powered locally for zero-cost testing, plus an optional `upiPaymentWebhook` Cloud Function for automated webhooks).
- **👥 5-Role RBAC & Integer-Paise Accounting**
  - Built-in Role-Based Access Control (`Owner / Admin`, `Store Manager`, `Cashier`, `Inventory Manager`, `Accountant / Munim`) and exact integer-paise financial arithmetic (`100 paise = ₹1`) to avoid floating-point rounding errors.
- **⚡ Local-First, Zero-Key Evaluation Mode**
  - Boots directly into an animated brand intro and runs persistent local storage (`SharedPreferences`) + deterministic multilingual intent parsing **with zero `.env` or secret API keys required**.

---

## 🚀 Quick Start (For Judges & Evaluators)

### 1. Run with Docker Compose (Recommended — Zero Setup)

Starts the production Nginx + Flutter Web build cleanly **without `.env` or any secret keys**:

```bash
docker compose up --build
```

Then open **[http://localhost:8080](http://localhost:8080)** in Chrome and click **`Instant Voice Demo (No Login Needed)`** to test every screen immediately.

> **Live Hosted Bonus Link:** [https://vyaparvoice-c8353.web.app](https://vyaparvoice-c8353.web.app) (loads directly with no login wall).

### 2. Run Locally with Flutter

```bash
# Install dependencies
flutter pub get

# Static analysis
flutter analyze --no-pub

# Run automated unit, widget, and end-to-end tests
flutter test --no-pub --concurrency=1

# Launch web app locally on port 8080
flutter run -d web-server --web-port 8080
```

---

## 🏗️ Architecture & Voice Pipeline

VyaparVoice separates UI presentation, Riverpod state management, deterministic + cloud intent engines, and repository persistence:

```mermaid
flowchart LR
    U["Shopkeeper Voice / Text<br/>(Telugu • Hindi • English)"] --> STT["Speech-to-Text<br/>(speech_to_text + Editable Input)"]
    STT --> CM["ConversationManager<br/>(State & Turn Guardrails)"]
    CM --> NLU["Intent Engine<br/>(Built-In Deterministic Parser<br/>+ Optional Gemini Cloud Function)"]
    NLU --> CONF["Confirmation Card + TTS<br/>(Reads Exact Action Aloud)"]
    CONF -->|Confirmed| REPO["ShopRepository<br/>(Integer-Paise Ledger, Stock & RBAC)"]
    REPO --> STORE["SharedPreferences Local DB<br/>+ Optional Cloud Firestore"]
    REPO --> POS["Branded GST/Thermal Bill<br/>+ Dynamic UPI QR + Soundbox"]
```

### App Routes & Screens
- `/` — Animated Brand Intro (`BrandIntroScreen`)
- `/language` — Language Picker & **`Instant Voice Demo (No Login Needed)`** (`SplashLanguageScreen`)
- `/login`, `/otp`, `/roles`, `/register` — Phone Auth, Role Selection & Shop Onboarding
- `/app` — Main Shop Shell (Dashboard, POS Billing, Customer Khata Ledger, Reports)
- `/voice` — Dedicated Multilingual Voice Assistant
- `/inventory`, `/expenses`, `/suppliers`, `/staff`, `/accountant`, `/owner-settings` — Full MSME Operations Suite

---

## 🔐 Environment Variables

The application runs completely out-of-the-box **without any `.env` file or API keys**. For optional Firebase & Gemini Cloud Functions deployment, [`.env.example`](.env.example) documents every environment variable using placeholders only:

| Variable | Purpose | Required for Docker / Demo? |
| :--- | :--- | :---: |
| `FIREBASE_PROJECT_ID` | Optional Firebase project ID (`vyaparvoice-c8353`) | No |
| `FIREBASE_STORAGE_BUCKET` | Optional Firebase Storage bucket for audio archival | No |
| `USE_FIREBASE_EMULATORS` | Connect to local Firebase Emulator Suite (`true`/`false`) | No |
| `GEMINI_API_KEY` | Backend-only secret for optional `processVoiceIntent` Cloud Function | No |
| `GOOGLE_CLOUD_PROJECT_ID` | Optional Google Cloud project ID for Cloud STT/TTS | No |
| `GOOGLE_CLOUD_STT_REGION` | Cloud Speech-to-Text region (e.g., `asia-south1`) | No |
| `GOOGLE_CLOUD_TTS_DEFAULT_VOICE_TE` | Optional Telugu Cloud TTS voice (`te-IN-Standard-A`) | No |
| `GOOGLE_CLOUD_TTS_DEFAULT_VOICE_HI` | Optional Hindi Cloud TTS voice (`hi-IN-Wavenet-A`) | No |
| `GOOGLE_CLOUD_TTS_DEFAULT_VOICE_EN` | Optional English Cloud TTS voice (`en-IN-Wavenet-A`) | No |
| `TEMP_AUDIO_TTL_HOURS` | Retention TTL for temporary uploaded voice clips (`24`) | No |

> **Security Guarantee:** No secret keys, `.env` files, or service-account credentials are committed to this repository. Client code never holds `GEMINI_API_KEY`.

---

## 📂 Project Structure

```text
vyapar_voice/
├── assets/
│   └── images/
│       └── vyapar_voice_logo.jpg        # Brand logo & splash icon
├── lib/
│   ├── app/
│   │   ├── shell/                       # Navigation shell & bottom tabs
│   │   └── theme/                       # Brand design tokens (#064E50, #FF861A, #FFF9EF)
│   ├── core/
│   │   ├── config/                      # AppConfig & Firebase bootstrap
│   │   ├── localization/                # Telugu, Hindi, English UI strings
│   │   ├── router/                      # GoRouter route definitions
│   │   ├── security/                    # 5-role RBAC permission matrix
│   │   └── widgets/                     # Shared UI components
│   ├── data/
│   │   ├── models/                      # Shop, Product, Sale, Ledger & Staff models
│   │   ├── repositories/                # Integer-paise ShopRepository
│   │   └── services/                    # LocalShopDatabase & FirebaseCloudService
│   └── features/
│       ├── voice/                       # STT/TTS, ConversationManager & Confirmation UI
│       ├── pos/                         # POS Billing, Bill Customizer & Dynamic UPI QR
│       ├── customers/                   # Customer Udhaar / Khata Ledger
│       ├── inventory/                   # Stock management & voice price/stock updates
│       ├── expenses/                    # Daily expenses & supplier management
│       ├── reports/                     # Sales reports & AI UPI Soundbox sheet
│       ├── accounting/                  # Accountant / Munim view
│       ├── staff/ & owner_settings/     # Team RBAC & shop configuration
│       └── authentication/              # Brand intro, language picker, onboarding
├── functions/
│   └── src/index.ts                     # Optional Cloud Functions: processVoiceIntent,
│                                        # createConfirmedTransaction, upiPaymentWebhook,
│                                        # recordCustomerPayment
├── test/
│   ├── widget_test.dart                 # Smoke & app bootstrap tests
│   ├── e2e_all_screens_test.dart        # Full navigation & screen E2E tests
│   ├── shop/critical_acceptance_test.dart
│   └── voice/conversation_manager_test.dart
├── docs/
│   ├── HACKATHON_PITCH_DECK.md          # Build for Bharat Round 2 Pitch Deck
│   ├── YOUTUBE_DEMO_SCRIPT.md           # <= 3 min live demo storyboard
│   └── ROUND2_SUBMISSION_CHECKLIST.md   # Verification checklist
├── Dockerfile                           # Multi-stage Flutter Web + Nginx 1.27 Alpine build
├── docker-compose.yml                   # One-command container launch on port 8080
├── nginx.conf                           # SPA routing & static serving config
└── .env.example                         # Placeholder backend env configuration
```

---

## 🧪 Automated Test Coverage

All automated tests run locally without external network dependencies or API keys:

| Test File | What It Verifies |
| :--- | :--- |
| [`test/voice/conversation_manager_test.dart`](test/voice/conversation_manager_test.dart) | Multilingual voice intent parsing, confirmation guardrails, price/stock updates, query handling |
| [`test/shop/critical_acceptance_test.dart`](test/shop/critical_acceptance_test.dart) | Integer-paise ledger integrity, Udhaar balances, RBAC enforcement, transaction mutations |
| [`test/e2e_all_screens_test.dart`](test/e2e_all_screens_test.dart) | End-to-end navigation and rendering across core shop workflows |
| [`test/widget_test.dart`](test/widget_test.dart) | App bootstrap and widget initialization |

---

## 📚 Documentation & Submission Index

- **Architecture & Data:** [ARCHITECTURE.md](ARCHITECTURE.md) • [DATABASE_SCHEMA.md](DATABASE_SCHEMA.md) • [SECURITY.md](SECURITY.md)
- **Design & Ops:** [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) • [FIREBASE_SETUP.md](FIREBASE_SETUP.md) • [TESTING.md](TESTING.md) • [DEPLOYMENT.md](DEPLOYMENT.md)
- **Build for Bharat Round 2:** [Pitch Deck (PDF)](docs/VyaparVoice_Pitch_Deck.pdf) • [Pitch Deck (Markdown)](docs/HACKATHON_PITCH_DECK.md) • [YouTube Demo Script](docs/YOUTUBE_DEMO_SCRIPT.md) • [Submission Checklist](docs/ROUND2_SUBMISSION_CHECKLIST.md)
- **Project Logs:** [PROJECT_AUDIT.md](PROJECT_AUDIT.md) • [PROJECT_STATUS.md](PROJECT_STATUS.md)

---

<div align="center">

Built with ❤️ for India's small businesses — **VyaparVoice** (`Bolo • Becho • Badhao`)

</div>
