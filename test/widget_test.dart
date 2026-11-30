import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vyapar_voice/core/config/app_config.dart';
import 'package:vyapar_voice/data/repositories/shop_repository.dart';
import 'package:vyapar_voice/features/voice/application/conversation_manager.dart'
    hide appConfigProvider;
import 'package:vyapar_voice/features/voice/domain/models/voice_language.dart';
import 'package:vyapar_voice/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'VyaparVoice full flow: Splash Telugu selection -> Login -> Sandbox -> PIN -> Dashboard -> Live Hindi switch -> Voice Assistant sync',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appConfigProvider.overrideWithValue(const AppConfig())],
          child: const VyaparVoiceApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('VyaparVoice'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // 1. Select Telugu on Splash screen -> UI updates immediately to Telugu
      expect(find.text('VyaparVoice'), findsOneWidget);
      await tester.tap(find.text('తెలుగు (Telugu)'));
      await tester.pumpAndSettle();
      expect(find.text('మీ భాషను ఎంచుకోండి'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('continue_language_btn')),
      );
      await tester.tap(find.byKey(const ValueKey('continue_language_btn')));
      await tester.pumpAndSettle();

      // 2. Login screen renders in Telugu
      expect(find.text('నమస్తే వ్యాపారి గారు!'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('enter_sample_sandbox_btn')),
      );
      await tester.tap(find.byKey(const ValueKey('enter_sample_sandbox_btn')));
      await tester.pumpAndSettle();

      // 3. Role Selection -> Unlock Owner with sample PIN 1234
      expect(find.text('Sample Kirana & General Store'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('staff_pin_input')));
      await tester.enterText(
        find.byKey(const ValueKey('staff_pin_input')),
        '1234',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('continue_role_button')),
      );
      await tester.tap(find.byKey(const ValueKey('continue_role_button')));
      await tester.pumpAndSettle();

      // 4. Dashboard & Bottom Nav render in Telugu
      expect(find.text('నేటి మొత్తం అమ్మకాలు'), findsOneWidget);
      expect(find.text('హోమ్'), findsOneWidget);
      expect(find.text('ఖాతా'), findsWidgets);

      // 5. Switch language live from Dashboard header pill -> Hindi updates entire app + Voice AI
      await tester.tap(
        find.byKey(const ValueKey('global_language_picker_pill')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sheet_lang_hi-IN')));
      await tester.pumpAndSettle();

      expect(find.text('आज की कुल बिक्री'), findsOneWidget);
      expect(find.text('होम'), findsOneWidget);
      expect(find.text('खाता'), findsWidgets);

      // 6. Open Voice Assistant -> verify Voice language synced to Hindi and run cash sale
      await tester.tap(find.byKey(const ValueKey('central_voice_fab')));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byKey(const ValueKey('manual_transcript_input'))),
      );
      expect(
        container.read(conversationManagerProvider).language,
        VoiceLanguage.hindi,
      );

      await tester.enterText(
        find.byKey(const ValueKey('manual_transcript_input')),
        'Aaj 500 rupees ki sale hui',
      );
      await tester.tap(find.byKey(const ValueKey('send_transcript_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('transaction_confirmation_card')),
        findsOneWidget,
      );
      expect(find.text('₹500'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('confirm_transaction_button')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Completed'), findsOneWidget);
    },
  );

  testWidgets(
    'One-time login: reopening VyaparVoiceApp when already authenticated opens Dashboard directly',
    (WidgetTester tester) async {
      final container = ProviderContainer();
      final ctrl = container.read(shopControllerProvider.notifier);
      await ctrl.initialize();
      await ctrl.enterDevelopmentSandbox('+919800000001');
      final db = container.read(shopControllerProvider).db;
      container.dispose();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localShopDatabaseProvider.overrideWithValue(db),
            appConfigProvider.overrideWithValue(const AppConfig()),
          ],
          child: const VyaparVoiceApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('VyaparVoice'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('dashboard_today_sales')),
        findsOneWidget,
      );
      expect(find.text('Namaste Dukandar!'), findsNothing);
    },
  );
}
