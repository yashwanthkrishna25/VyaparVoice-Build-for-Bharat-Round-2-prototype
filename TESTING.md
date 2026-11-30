# VyaparVoice Testing (`TESTING.md`)

## Running All Automated Checks
```bash
flutter analyze
flutter test
```

## Covered Test Suites
1. `test/voice/conversation_manager_test.dart`:
   - Integer-paise formatting (`formatInrFromPaise`)
   - Multilingual switching (`te-IN`, `hi-IN`, `en-IN`)
   - Duplicate-customer disambiguation & missing-amount clarification
   - Explicit confirmation guard & cancellation
   - Offline block & idempotency key deduplication
2. `test/shop/critical_acceptance_test.dart`:
   - Full 13-step multi-role acceptance scenario (Owner registration -> customer & product creation -> Cashier credit sale ₹120 -> stock decrement -> ₹50 payment -> ₹70 balance -> audit trail -> Cashier RBAC restriction)
   - Ledger reversal integrity & persistent storage reload verification
3. `test/widget_test.dart`:
   - End-to-end UI flow from Splash & Language Selection -> Login -> Sample Shop Sandbox -> Role PIN unlock -> Dashboard -> Voice Assistant screen.

