import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';

/// Displays honest integration readiness across Phase 1..8 and missing setup steps.
class SetupStatusSheet extends StatelessWidget {
  const SetupStatusSheet({super.key, required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    final items = config.integrationChecklist;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: VyaparColors.cardBorder,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  color: VyaparColors.forestEmerald,
                ),
                const SizedBox(width: 10),
                Text(
                  'VyaparVoice Engine Status',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Honest Phase 1 readiness status. External speech, Gemini AI, and Firebase services remain safely disabled until configured.',
              style: TextStyle(
                fontSize: 13,
                color: VyaparColors.slateMuted,
              ),
            ),
            const SizedBox(height: 14),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: item.isConfigured
                          ? VyaparColors.successSurface
                          : VyaparColors.warmIvory,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: item.isConfigured
                            ? VyaparColors.successGreen.withValues(alpha: 0.35)
                            : VyaparColors.cardBorder,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          item.isConfigured
                              ? Icons.check_circle_rounded
                              : Icons.schedule_rounded,
                          size: 20,
                          color: item.isConfigured
                              ? VyaparColors.successGreen
                              : VyaparColors.harvestAmber,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: VyaparColors.charcoal,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: VyaparColors.cardBorder,
                                      ),
                                    ),
                                    child: Text(
                                      item.phaseLabel,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: VyaparColors.slateMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.summary,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: VyaparColors.slateMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

