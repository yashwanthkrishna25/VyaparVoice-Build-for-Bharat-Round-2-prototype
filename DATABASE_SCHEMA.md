# VyaparVoice Database Schema (`DATABASE_SCHEMA.md`)

All financial records are **shop-scoped** under `shops/{shopId}` and use **integer paise** (`100 paise = ₹1`) to prevent floating-point rounding bugs. Historical financial documents are **append-only**; corrections use explicit reversal entries.

## Logical Collections
- `users/{userId}` — Global user profile and shop memberships index.
- `shops/{shopId}` — Shop profile, category, GSTIN, settlement account summary, terminal lock flag.
- `shops/{shopId}/shop_members/{userId}` — Staff membership, role (`owner | store_manager | cashier | inventory_manager | accountant`), active/suspended status, custom permission overrides.
- `shops/{shopId}/invitations/{inviteId}` — Pending staff invitations.
- `shops/{shopId}/customers/{customerId}` — Customer profile, opening balance, `outstandingPaise`, credit limit.
- `shops/{shopId}/customer_ledger/{entryId}` — Immutable debit/credit entries with `runningBalancePaise`, `idempotencyKey`, and optional `isReversal`.
- `shops/{shopId}/customer_payments/{paymentId}` — Verified payment receipts.
- `shops/{shopId}/products/{productId}` — SKU, barcode, category, unit, `purchaseCostPaise`, `sellingPricePaise`, `currentStock`, `minStock`.
- `shops/{shopId}/stock_movements/{movementId}` — Auditable stock deltas (`SALE`, `OPENING_STOCK`, `PURCHASE`, `DAMAGED`, `RETURN`).
- `shops/{shopId}/sales/{saleId}` — POS and voice bills with line items and payment split (`cashPaise`, `upiPaise`, `creditPaise`).
- `shops/{shopId}/suppliers/{supplierId}` — Supplier profile and `outstandingPayablePaise`.
- `shops/{shopId}/expenses/{expenseId}` — Operating expenses (`category`, `amountPaise`, `paymentMethod`).
- `shops/{shopId}/audit_logs/{logId}` — Actor, role, action, target summary, timestamp.
- `shops/{shopId}/voice_sessions/{sessionId}` — Bounded multi-turn conversation snapshots.
- `shops/{shopId}/idempotency/{idempotencyKey}` — Deduplication lock records inside Cloud Function transactions.

## Example Customer Ledger Document
```json
{
  "id": "led-98a1c2",
  "shopId": "shop-101",
  "customerId": "cust-ramesh",
  "reference": "VV-1002",
  "description": "2 kg Sona Masoori Rice",
  "debitPaise": 12000,
  "creditPaise": 0,
  "runningBalancePaise": 12000,
  "createdByUserId": "user-cashier-1",
  "createdByName": "Rahul",
  "createdAt": "SERVER_TIMESTAMP",
  "idempotencyKey": "5f62b7e8-...",
  "isReversal": false
}
```

