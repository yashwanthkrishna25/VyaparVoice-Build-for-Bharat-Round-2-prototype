# VyaparVoice Design System (`DESIGN_SYSTEM.md`)

Based on the three VyaparVoice UI reference boards, the app pairs high-trust **Deep Teal** operational headers with high-affordance **Tangerine Orange** voice and primary CTAs on a **Soft Cream** canvas.

## 1. Color Tokens
| Token | Hex | Usage |
|---|---|---|
| `deepTeal` | `#064E50` | Navigation headers, Khata net balance card, primary dark surfaces |
| `darkTeal` | `#043D40` | Header gradients, pressed dark containers, status badges |
| `tangerineOrange` | `#FF861A` | Primary CTAs, central Voice Mic FAB, waveform orb, confirm actions |
| `softCream` | `#FFF9EF` | Scaffold canvas background across all modules |
| `freshGreen` | `#32A879` | Received cash, stock healthy, verified badges |
| `lightAqua` | `#D8F0EA` | Active permission pills, soft teal tinted containers |
| `lightBlue` | `#EAF4F8` | Informational callouts, UPI / digital payment badges |
| `charcoal` | `#263238` | Primary body and numeric headings |
| `white` | `#FFFFFF` | Card surfaces and modal sheets |
| `success` | `#16865B` | Completed transactions, verified OTP/GST badges |
| `warning` | `#E6A12A` | Low stock alerts, pending sync, clarification cards |
| `error` | `#D94747` | Overdue Udhaar > 7 days, destructive actions, terminal lock |

## 2. Typography & Script Support
- Clear hierarchy using tabular numerals (`FontFeature.tabularFigures()`) for all ₹ amounts and invoice totals.
- Supports Latin (`en-IN`), Devanagari (`hi-IN`), and Telugu (`te-IN`) with comfortable `1.35`–`1.45` line height and minimum `13px` readable body text (`14px`–`16px` primary labels).
- Large touch targets (`>= 48dp` buttons, `52dp+` CTAs, `64dp` floating voice FAB).

## 3. Spacing, Radius & Elevation
- **Spacing scale**: `4`, `8`, `12`, `16`, `20`, `24`, `32` (`VyaparSpacing`).
- **Corner radius**: `10` (badges), `14` (inputs/chips), `18` (standard cards), `24` (hero cards & bottom sheets).
- **Shadows**: Soft ambient charcoal shadow (`alpha: 0.06`, `blur: 14`, `y: 4`) for cards; warm orange glow (`alpha: 0.34`, `blur: 18`) for the central mic button.

