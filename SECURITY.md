# VyaparVoice Security & RBAC (`SECURITY.md`)

## Permission Matrix
| Permission | Owner | Store Manager | Cashier | Inventory Mgr | Accountant / Munim |
|---|:---:|:---:|:---:|:---:|:---:|
| View Dashboard | Yes | Yes | Yes | Yes | Yes |
| Create Cash/UPI Sale | Yes | Yes | Yes | No | No |
| Create Credit (Udhaar) Sale | Yes | Yes | Yes | No | No |
| Receive Customer Payment | Yes | Yes | Yes | No | No |
| Add / Edit Customers | Yes | Yes | No | No | No |
| Add / Edit Products & Stock | Yes | Yes | No | Yes | No |
| Record Expenses | Yes | Yes | No | No | Yes |
| Manage Suppliers | Yes | Yes | No | Yes | Yes |
| Accounting & GST Reports | Yes | Yes | No | No | Yes |
| View Profit Margins | Yes | No | No | No | Yes |
| Manage Staff | Yes | No | No | No | No |
| Assign Roles / Settlement / Lock | Yes | No | No | No | No |

## Core Security Controls
- **No client-side secrets**: Gemini & Google Cloud keys stay in Firebase Functions Secrets (`defineSecret`).
- **Tenant Isolation**: Every document and query is scoped to `shopId`.
- **Immutable Financial Audit**: Ledger entries cannot be deleted; corrections create reversal entries (`reverseLedgerEntry`).
- **Idempotency**: Every financial write carries an `idempotencyKey` to prevent duplicate entries on retries.
- **Emergency Lock**: Owner can lock all non-owner terminals in one tap.

