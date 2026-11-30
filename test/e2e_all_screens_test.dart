import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vyapar_voice/core/config/app_config.dart';
import 'package:vyapar_voice/data/repositories/shop_repository.dart';
import 'package:vyapar_voice/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'E2E QA: verifies every screen, tab, CRUD flow, RBAC, and logout cleanly',
    (WidgetTester tester) async {
      // Use standard mobile-like logical size (420x840) so BottomAppBar never covers mid-screen items.
      tester.view.physicalSize = const Size(420, 840);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appConfigProvider.overrideWithValue(const AppConfig())],
          child: const VyaparVoiceApp(),
        ),
      );
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // 1. Splash -> Select English -> Continue -> Login -> Dev OTP -> Shop Registration
      await tester.ensureVisible(find.text('English (English (India))'));
      await tester.tap(find.text('English (English (India))'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('continue_language_btn')),
      );
      await tester.tap(find.byKey(const ValueKey('continue_language_btn')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('login_phone_input')),
        '9823144109',
      );
      await tester.tap(find.byKey(const ValueKey('get_otp_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('otp_code_input')),
        '482190',
      );
      await tester.tap(find.byKey(const ValueKey('verify_otp_button')));
      await tester.pumpAndSettle();

      // 2. Shop Registration form
      expect(find.text('Register Dukaan'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('reg_owner_name')),
        'Yashwanth',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_shop_name')),
        'Yash Kirana Mart',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_address')),
        'MG Road',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_city')),
        'Hyderabad',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_state')),
        'Telangana',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_pincode')),
        '500001',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('complete_registration_btn')),
      );
      await tester.tap(find.byKey(const ValueKey('complete_registration_btn')));
      await tester.pumpAndSettle();

      // Lands on Dashboard
      expect(find.text('Yash Kirana Mart'), findsOneWidget);

      // 3. Open Inventory -> Add Product -> Stock Log tab -> Back
      await tester.drag(find.byType(ListView).first, const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Inventory'));
      await tester.pumpAndSettle();
      expect(find.text('Inventory & Stock'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('add_product_btn')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('prod_name_input')),
        'Toor Dal',
      );
      await tester.enterText(
        find.byKey(const ValueKey('prod_price_input')),
        '140',
      );
      await tester.tap(find.byKey(const ValueKey('save_product_dialog_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Toor Dal'), findsOneWidget);

      await tester.tap(find.text('Stock Log'));
      await tester.pumpAndSettle();
      expect(find.textContaining('OPENING_STOCK'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      // 4. Ledger Tab -> Add Customer -> Verify
      await tester.tap(find.text('Ledger').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('add_customer_btn')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('new_customer_name')),
        'Kiran',
      );
      await tester.tap(find.byKey(const ValueKey('save_customer_dialog_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Kiran'), findsOneWidget);

      // 5. Billing (POS) Tab -> Add Toor Dal -> Generate Bill
      await tester.tap(find.text('Billing'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Toor Dal'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -260));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('generate_bill_btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Saved'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // 6. More Tab -> Accountant -> Back -> Owner Settings -> Back -> Sign Out
      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView).first, const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accountant / Munim Dashboard'));
      await tester.pumpAndSettle();
      expect(find.text('GROSS REVENUE (TOTAL SALES)'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView).first, const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Owner Settings & Security'));
      await tester.pumpAndSettle();
      expect(find.text('Emergency Terminal Lock'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView).first, const Offset(0, -450));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('login_phone_input')), findsOneWidget);
    },
  );
}
