import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vyapar_voice/main.dart';

void main() {
  testWidgets('VyaparVoice Phase 1 screen renders, switches languages, and processes manual transcript',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: VyaparVoiceApp()));
    await tester.pumpAndSettle();

    // Brand identity
    expect(find.text('VyaparVoice'), findsOneWidget);
    expect(
      find.text('Your Entire Shop. One Simple Conversation.'),
      findsOneWidget,
    );

    // Language selector (te-IN, hi-IN, en-IN)
    expect(find.byKey(const ValueKey('lang_option_te-IN')), findsOneWidget);
    expect(find.byKey(const ValueKey('lang_option_hi-IN')), findsOneWidget);
    expect(find.byKey(const ValueKey('lang_option_en-IN')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lang_option_te-IN')));
    await tester.pumpAndSettle();

    // Manual transcript fallback flow -> Confirmation card -> Confirm
    await tester.enterText(
      find.byKey(const ValueKey('manual_transcript_input')),
      'Suresh ne 50 rupees diye',
    );
    await tester.tap(find.byKey(const ValueKey('send_transcript_button')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('transaction_confirmation_card')),
      findsOneWidget,
    );
    expect(find.text('₹50'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('confirm_transaction_button')));
    await tester.pumpAndSettle();

    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Preview Draft'), findsOneWidget);

    // Open Setup Status bottom sheet
    await tester.tap(find.byKey(const ValueKey('setup_status_pill')));
    await tester.pumpAndSettle();
    expect(find.text('VyaparVoice Engine Status'), findsOneWidget);
  });
}
