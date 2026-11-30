# VyaparVoice (Wispr Flow) — Build for Bharat Round 2 Pitch Deck
**Theme**: Livelihoods and Small Business  
**Tagline**: *Bolo • Becho • Badhao — Your Entire Shop. One Simple Conversation.*  
**Live Prototype**: `https://vyaparvoice-c8353.web.app`

*(Export this deck to a PDF of ≤ 30 pages and ≤ 10 MB with selectable text — Build for Bharat's evaluator reads the text inside the PDF directly.)*

---

## Slide 1 — Title & Vision
- **Product**: VyaparVoice (Wispr Flow)
- **One-Liner**: A multilingual, voice-first AI shop operating system for India's small retailers.
- **Core Promise**: Run daily sales, *Khata* (Udhaar), inventory, price/stock updates, GST billing, and UPI Soundbox alerts with a natural voice conversation in **Telugu (`te-IN`)**, **Hindi (`hi-IN`)**, or **English (`en-IN`)**.

## Slide 2 — The Problem
- Over **63 million MSMEs** and **12M+ neighborhood kirana & retail shops** in India still rely on paper notebooks, calculators, and memory.
- Existing POS/accounting tools fail small retailers because they demand manual typing, English accounting terms, and complex multi-screen forms.
- Daily pain points:
  - Forgotten *Udhaar* (customer credit) entries and awkward payment follow-ups.
  - Confusing daily cash inflow with actual profit (after COGS & expenses).
  - Manual price/stock tracking mistakes and costly dedicated UPI soundbox hardware rentals.

## Slide 3 — Target Users & Voice-First Workflow
- **Users**: Kirana stores, fruit & vegetable vendors, dairy booths, medical shops, garments/footwear shops, and multi-counter family retail businesses (Owner, Store Manager, Cashier, Inventory Manager, Accountant / Munim).
- **End-to-End Voice Flow**:
  - Shopkeeper speaks in Telugu, Hindi, or English:
    - *"Today I sold 5 kg rice for ₹500 and 2 litres oil for ₹300"* → AI extracts 2 items, sums `₹800`, and asks confirmation.
    - *"Ramesh ki 2 kilo rice 120 rupees udhaar diya"* → AI disambiguates duplicate customers and updates Khata + stock.
    - *"Rice price 68 rupees karo"* / *"Add 15 kg rice stock"* → AI speaks and displays the exact before → after delta (`₹60 → ₹68 / kg`) before updating.
    - *"How much today's sales and balance?"* → Instant spoken & visual summary in 1 turn.

## Slide 4 — Key Product Innovations & Differentiators
1. **Multilingual Voice + UI Sync (`te-IN`, `hi-IN`, `en-IN`)**: One tap updates the entire interface, speech recognition locale, and AI spoken TTS responses simultaneously.
2. **Financial Safety Guardrails**: AI never writes money or inventory blindly—every mutation goes through structured validation, clarification, explicit spoken/visual confirmation, and idempotency keys.
3. **One-Time Branded GST / Thermal Billing + Scannable UPI QR**: Shopkeepers upload their **custom shop logo**, set Shop Name, GSTIN, address, tagline, footer, and UPI ID **once**; every future POS bill renders a Thermal or GST A4 invoice with CGST/SGST and a real scannable NPCI `upi://pay` QR code (with 1-tap Edit anytime).
4. **Built-In AI UPI Soundbox & Apps Connector**: Announces incoming payments aloud (*"Received ₹1,000 from Krishna via PhonePe"*) in Telugu, Hindi, or English and works with PhonePe, Paytm, GPay, and FamPay deep links + merchant webhook support.
5. **5-Role RBAC & Immutable Audit Trail**: PIN-protected roles (`Owner`, `Store Manager`, `Cashier`, `Inventory Manager`, `Accountant / Munim`), reversal-only ledger corrections, and 1-tap Emergency Terminal Lock.

## Slide 5 — System Architecture (Free-Tier & Offline-Resilient)
- **Frontend**: Flutter (Web & Android), Riverpod, GoRouter, `qr_flutter`, `file_picker`.
- **On-Device Voice Layer**: `speech_to_text` (fast browser/mobile capture with session debouncing + editable transcript fallback) & `flutter_tts` auto-speak AI replies + Soundbox announcer.
- **Hybrid AI Layer**: Built-in deterministic multilingual parser (zero secret keys required, runs offline/Docker out of the box) + optional `gemini-2.5-flash` Firebase Cloud Function (`processVoiceIntent`).
- **Backend & Security**: Persistent local store (`SharedPreferences`, integer-paise math) + Firebase Spark Hosting, Auth, & shop-scoped Firestore Security Rules + optional Cloud Functions (`createConfirmedTransaction`, `upiPaymentWebhook`).

## Slide 6 — Addressable Market (India)
- **TAM**: ~12–14 million neighborhood kirana and small retail stores across India (within 63M+ Indian MSMEs).
- **SAM**: ~4.5 million smartphone-first small shopkeepers across Tier-2, Tier-3, and semi-urban India speaking Telugu, Hindi, Hinglish, or Indian English.
- **SOM (Year 1 Pilot → Scale)**: **100-shop field pilot** (Telangana & Rajasthan) → **10,000 active shops** within 12 months via regional wholesale distributors and customer WhatsApp receipt/reminder viral loops.

## Slide 7 — Third-Party Dependencies, Cost & Availability Risks
| Dependency | Purpose | Cost & Risk | Mitigation in VyaparVoice |
|---|---|---|---|
| Device STT (`speech_to_text`) / Optional Cloud STT V2 | Multilingual speech recognition | Device STT is ₹0; Cloud STT V2 is pay-per-minute & needs connectivity | On-device / Web Speech STT primary + editable text fallback + clarification prompts |
| Built-In Parser / Optional Gemini API (`gemini-2.5-flash`) | Structured JSON intent extraction | Gemini API incurs token fees & needs API key/internet | Zero-key deterministic multilingual parser runs cleanly out of the box; strict validation before commits |
| `flutter_tts` / Optional Cloud TTS | Spoken confirmations & UPI Soundbox | OS voices vary by device; Cloud TTS costs per character | Free `flutter_tts` with automatic `en-IN` locale fallback + always-visible on-screen confirmation cards |
| Firebase (Spark Hosting, Auth, Firestore) / Optional Blaze Functions | Auth, multi-tenant sync & webhooks | Spark Auth has daily SMS OTP limits; Cloud Functions need Blaze | Persistent local store (`SharedPreferences`) + Dev OTP fallback + 1-tap Instant Demo; works via `docker compose up` with zero keys |
| UPI Apps (`upi://pay`) / Merchant Webhooks | PhonePe, Paytm, GPay, FamPay payments | Consumer UPI apps don't expose direct bank-read APIs | Standard NPCI QR deep links (`upi://pay`) work free today; production auto-Soundbox plugs into PhonePe Business / Paytm Business / Razorpay webhooks (`upiPaymentWebhook`) |

## Slide 8 — Go-To-Market (GTM) & Revenue Model
- **Months 1–2 (100-Shop Pilot)**: Onboard kirana and medical shops in Hyderabad (`te-IN`/`en-IN`) and Jaipur (`hi-IN`); track bills/day, Udhaar collection speed, and voice recognition rate.
- **Months 3–6 (Organic Referral Loop)**: Branded UPI QR bills & polite Telugu/Hindi/English WhatsApp Khata reminders expose nearby wholesalers and neighborhood shops to VyaparVoice.
- **Months 6–12 (Freemium SaaS + Fintech)**:
  - **Free Tier**: Single-counter voice billing, Khata ledger, custom logo GST/Thermal bills, QR UPI, and on-device AI Soundbox.
  - **Pro Tier (₹199–₹299/month)**: Multi-staff cloud sync, Munim GST export, noise-robust Cloud STT/TTS, and automated merchant UPI webhook Soundbox.

## Slide 9 — Working Prototype Verification Today
- **Live Deployed App**: Public URL ([https://vyaparvoice-c8353.web.app](https://vyaparvoice-c8353.web.app)) with one-time login + 1-tap Instant Voice Demo.
- **Docker Compose & Repo**: Runs immediately with `docker compose up --build` with zero `.env` or secret keys needed (all variables documented cleanly in `.env.example`).
- **Quality & Testing**: **0** `flutter analyze` issues and **14/14 automated tests passing** covering voice multi-item parsing, Telugu/Hindi queries, clarification escape, price/stock updates, RBAC permissions, custom logo + bill customization, and end-to-end UI workflows.

## Slide 10 — Round 3 Roadmap & Social Impact
- **Impact**: Cuts daily manual bookkeeping time by >60%, eliminates forgotten Udhaar, gives non-English shopkeepers instant clarity on real profit vs cash, and replaces hardware soundboxes with free smartphone AI voice.
- **Next in Round 3**: Collect noisy real-market Telugu/Hindi shop audio to fine-tune speech accuracy, enable direct Bluetooth thermal printing (ESC/POS), and onboard 100 pilot stores.
