import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/models/voice_language.dart';

/// Smoothly animated segmented language selector for Telugu, Hindi, and English.
class LanguageSelectorBar extends StatelessWidget {
  const LanguageSelectorBar({
    super.key,
    required this.selectedLanguage,
    required this.onLanguageSelected,
  });

  final VoiceLanguage selectedLanguage;
  final ValueChanged<VoiceLanguage> onLanguageSelected;

  @override
  Widget build(BuildContext context) {
    final languages = VoiceLanguage.values;
    final selectedIndex = languages.indexOf(selectedLanguage);

    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: VyaparColors.softMintLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VyaparColors.softMint, width: 1.5),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segmentWidth = constraints.maxWidth / languages.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                left: segmentWidth * selectedIndex,
                top: 0,
                bottom: 0,
                width: segmentWidth,
                child: Container(
                  decoration: BoxDecoration(
                    color: VyaparColors.forestEmerald,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: VyaparColors.forestEmerald.withValues(
                          alpha: 0.24,
                        ),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: languages.map((lang) {
                  final isSelected = lang == selectedLanguage;
                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: isSelected,
                      label: 'Select ${lang.englishName} (${lang.localeId})',
                      child: InkWell(
                        key: ValueKey('lang_option_${lang.localeId}'),
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => onLanguageSelected(lang),
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : VyaparColors.charcoal,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              fontSize: 13.5,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(lang.nativeName),
                                Text(
                                  lang.localeId,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isSelected
                                        ? Colors.white.withValues(alpha: 0.85)
                                        : VyaparColors.slateMuted,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          );
        },
      ),
    );
  }
}
