# VyaparVoice Architecture (`ARCHITECTURE.md`)

## Layer Separation
- `lib/app/` — App shell, 5-slot bottom navigation bar, design tokens.
- `lib/core/` — Config (`AppConfig`, `FirebaseBootstrap`), RBAC (`RolePermissionMatrix`), router (`GoRouter`), theme, shared widgets.
- `lib/data/` — Multi-tenant shop models (`shop_models.dart`), persistent local store (`LocalShopDatabase`), transactional state controller (`ShopController`).
- `lib/features/` — Feature modules (`authentication`, `dashboard`, `customers`, `pos`, `inventory`, `expenses`, `staff`, `accounting`, `owner_settings`, `reports`, `voice`).
- `functions/` — Trusted Firebase Cloud Functions (`processVoiceIntent`, `createConfirmedTransaction`, `recordCustomerPayment`).

## Voice Processing Pipeline
1. Capture speech via `SpeechRecognitionService` (`speech_to_text` + manual editable transcript fallback).
2. Extract structured JSON via `IntentUnderstandingService` (`ShopConnectedIntentService` / Gemini Cloud Function).
3. Validate entities, permissions, and integer-paise amounts via `TransactionValidationService`.
4. Disambiguate missing or duplicate entities via `ClarificationService`.
5. Display explicit confirmation card (`TransactionConfirmationCard`); never auto-commit.
6. Execute atomic sale/ledger/stock/audit update via `FinancialTransactionRepository` (`ShopController`).
7. Speak verified result via `TextToSpeechService` (`flutter_tts`).

