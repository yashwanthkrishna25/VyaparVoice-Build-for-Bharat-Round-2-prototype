import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/design_tokens.dart';
import '../../data/repositories/shop_repository.dart';
import '../../features/voice/application/conversation_manager.dart';
import '../../features/voice/domain/models/voice_language.dart';
import '../localization/app_strings.dart';

/// Compact interactive pill allowing the shopkeeper to switch language at any
/// time from any screen, updating the entire app UI AND Voice STT/TTS locale.
class LanguagePickerPill extends ConsumerWidget {
  const LanguagePickerPill({super.key, this.onDarkHeader = true});

  final bool onDarkHeader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(
      shopControllerProvider.select((s) => s.db.preferredLanguageLocale),
    );
    final current = VoiceLanguage.fromLocale(locale);

    return InkWell(
      key: const ValueKey('global_language_picker_pill'),
      borderRadius: BorderRadius.circular(20),
      onTap: () => showLanguageSelectorSheet(context, ref),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: onDarkHeader
              ? VyaparColors.white.withValues(alpha: 0.16)
              : VyaparColors.lightAqua,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: onDarkHeader
                ? VyaparColors.white.withValues(alpha: 0.3)
                : VyaparColors.deepTeal.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.translate_rounded,
              size: 15,
              color: onDarkHeader ? VyaparColors.white : VyaparColors.deepTeal,
            ),
            const SizedBox(width: 5),
            Text(
              current.nativeName,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: onDarkHeader
                    ? VyaparColors.white
                    : VyaparColors.deepTeal,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: onDarkHeader ? VyaparColors.white : VyaparColors.deepTeal,
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showLanguageSelectorSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  final strings = ref.read(appStringsProvider);
  final currentLocale = ref
      .read(shopControllerProvider)
      .db
      .preferredLanguageLocale;
  final current = VoiceLanguage.fromLocale(currentLocale);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: VyaparColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.changeLanguage,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: VyaparColors.charcoal,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              strings.selectLanguageSubtitle,
              style: const TextStyle(
                fontSize: 13,
                color: VyaparColors.slateMuted,
              ),
            ),
            const SizedBox(height: 14),
            ...VoiceLanguage.values.map((lang) {
              final selected = lang == current;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  key: ValueKey('sheet_lang_${lang.localeId}'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: selected
                          ? VyaparColors.deepTeal
                          : VyaparColors.borderLight,
                      width: selected ? 1.8 : 1,
                    ),
                  ),
                  tileColor: selected
                      ? VyaparColors.softMintLight
                      : VyaparColors.white,
                  leading: CircleAvatar(
                    backgroundColor: selected
                        ? VyaparColors.deepTeal
                        : VyaparColors.lightAqua,
                    child: Text(
                      lang.shortCode,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: selected
                            ? VyaparColors.white
                            : VyaparColors.deepTeal,
                      ),
                    ),
                  ),
                  title: Text(
                    '${lang.nativeName} (${lang.englishName})',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    lang.localeId,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: selected
                        ? VyaparColors.tangerineOrange
                        : VyaparColors.slateMuted,
                  ),
                  onTap: () async {
                    await ref
                        .read(shopControllerProvider.notifier)
                        .setPreferredLanguage(lang.localeId);
                    await ref
                        .read(conversationManagerProvider.notifier)
                        .setLanguage(lang);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              );
            }),
          ],
        ),
      ),
    ),
  );
}
