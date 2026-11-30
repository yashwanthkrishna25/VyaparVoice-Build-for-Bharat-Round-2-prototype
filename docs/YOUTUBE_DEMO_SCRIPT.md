# VyaparVoice — Winning 2m 45s YouTube Demo Script (Max 3:00!)

**Target Length**: 2 minutes 40–45 seconds *(strictly under the 3:00 YouTube limit!)*.  
**URL to Record**: `https://vyaparvoice-c8353.web.app` (or `http://localhost:8080` via `docker compose up --build`).  
**Pro Tip to Score Maximum Points**: Keep your face/voice clear, use real spoken Chrome microphone input at least twice, turn media volume UP so judges hear VyaparVoice AI speaking back, and make sure the video timer stays under **2:50**.

---

### [0:00 – 0:25] Hook, Brand Intro & Zero-Friction Start
- **Visual**: Open `https://vyaparvoice-c8353.web.app` cleanly (watch the animated VyaparVoice shopkeeper logo reveal).
- **Action**:
  1. Tap **తెలుగు (Telugu)** → watch the screen translate instantly → tap **Instant Voice Demo (No Login Needed)** (explain *"one-time persistent login in production, plus 1-tap Instant Demo for judges"*).
- **Narration**:
  > *"Over 12 million kirana and small shopkeepers across India still track sales, Udhaar, and stock in paper notebooks because existing apps require typing and English jargon. Meet VyaparVoice — Bolo, Becho, Badhao: Your entire shop in one simple voice conversation across Telugu, Hindi, and English."*

---

### [0:25 – 0:55] Live Language Switching & Real-Time Shop Dashboard
- **Visual**: Dashboard showing real Today's Sales, Cash/UPI/Credit split, Market Udhaar, Low Stock alerts, and Live Dukaan Feed.
- **Action**:
  1. Tap the top-right **Language Pill (`TE`)** → switch live to **हिन्दी (Hindi)** → then **English (`EN`)** (entire navigation, KPIs, and Voice AI sync automatically).
- **Narration**:
  > *"Every number here is computed from real integer-paise entries. With one tap, the entire app and voice AI switch seamlessly between Telugu, Hindi, and English."*

---

### [0:55 – 1:40] Core Voice-First Multi-Item Sale, Queries & Price/Stock Confirmation
- **Visual**: Tap the glowing **Orange Mic Button** at the bottom center.
- **Action (Speak live into Chrome mic — or tap sample / type if noisy)**:
  1. Say: **`"Today I sold 5 kg rice for ₹500 and 2 litres oil for ₹300"`**
     - Point out: AI extracts **2 items** (`5 kg rice`, `2 litres oil`), sums **₹800**, speaks the confirmation aloud, and waits for **Confirm**.
     - Tap **Confirm** → Today's Sales jumps by ₹800 and stock deducts cleanly.
  2. Ask a 1-turn voice query: **`"How much today's sales and balance?"`**
     - Point out: AI replies immediately in 1 turn with Today's Sales + Market Udhaar balance.
  3. Say a catalog update: **`"Rice price 68 rupees karo"`**
     - Point out: **Before saving**, AI speaks & displays the exact before → after change (*`₹60 → ₹68 / kg`*) for shopkeeper confirmation. Tap **Confirm**.
- **Narration**:
  > *"Safety comes first: VyaparVoice never lets AI blindly mutate money or prices. Every sale, Udhaar entry, or price/stock update shows the exact change and speaks back for confirmation first."*

---

### [1:40 – 2:15] Customer Khata + Branded Shop Bill (Logo & Live UPI QR) + UPI Soundbox
- **Action**:
  1. Open **Billing** tab → tap receipt icon in header (`Customize Shop Bill Template`) briefly to show **Shop Logo Upload, GSTIN, Header/Footer & Thermal vs GST A4**, close → add an item (`Sona Masoori Rice`) → tap **UPI** (show **real scannable UPI QR** updating live!) → tap **Generate Bill & Save Entry** → show branded receipt with Shop Name, Logo, CGST/SGST & scannable QR + **Edit Bill** button.
  2. Tap **Open UPI Soundbox & Apps** (or **More → UPI Soundbox & Payment Apps**) → tap **Receive & Announce Payment Aloud** (`₹1,000 from Krishna via PhonePe`).
     - Judges hear AI speak aloud: *"Received ₹1,000 from Krishna via PhonePe in your shop account!"*
- **Narration**:
  > *"Shopkeepers customize their shop name, logo, GSTIN, and scannable PhonePe/Paytm/GPay/FamPay UPI QR once — every future bill generates automatically. Plus our AI UPI Soundbox announces incoming payments aloud in the shopkeeper's own language."*

---

### [2:15 – 2:45] Immutable Khata, 5-Role RBAC & Docker / Zero-Secret Readiness
- **Action**:
  1. Quick tap **Ledger (Khata)** → show Ramesh's balance + **Statement** (immutable audit rule: reversals, never silent deletes).
  2. Quick tap **More → Accountant / Munim Dashboard** (Gross vs Operating Profit) and **Switch Role** (5 PIN-protected roles: Owner, Manager, Cashier, Inventory, Munim).
- **Closing Narration**:
  > *"VyaparVoice enforces 5-role PIN security, immutable ledgers, offline persistence, and boots out of the box via `docker compose up` with zero secret keys required. VyaparVoice — Bolo, Becho, Badhao. Thank you!"*
