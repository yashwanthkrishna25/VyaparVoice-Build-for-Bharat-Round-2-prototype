import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/models/voice_intent.dart';

/// Accessible high-clarity confirmation card shown before any financial write.
class TransactionConfirmationCard extends ConsumerWidget {
  const TransactionConfirmationCard({
    super.key,
    required this.proposal,
    required this.isSaving,
    required this.onConfirm,
    required this.onCancel,
    required this.onEditTranscript,
  });

  final ProposedTransaction proposal;
  final bool isSaving;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final VoidCallback onEditTranscript;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.94, end: 1.0),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) {
        return Transform.scale(scale: scale, child: child);
      },
      child: Container(
        key: const ValueKey('transaction_confirmation_card'),
        decoration: BoxDecoration(
          color: VyaparColors.pureWhite,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: VyaparColors.forestEmerald.withValues(alpha: 0.35),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: VyaparColors.forestEmerald.withValues(alpha: 0.10),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: VyaparColors.softMint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    proposal.intent.displayTitle.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: VyaparColors.forestEmeraldDark,
                    ),
                  ),
                ),
                const Spacer(),
                if (proposal.isPreviewOnly)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: VyaparColors.amberSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: VyaparColors.harvestAmber.withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Text(
                      'LOCAL DEMO',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: VyaparColors.charcoal,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  proposal.formattedAmount,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: VyaparColors.charcoal,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 10),
                if (proposal.customerName != null)
                  Expanded(
                    child: Text(
                      '• ${proposal.customerName!}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: VyaparColors.forestEmerald,
                      ),
                    ),
                  ),
              ],
            ),
            if (proposal.items.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: proposal.items.map((item) {
                  final qty = item.formattedQuantity;
                  final label = qty.isEmpty ? item.name : '$qty ${item.name}';
                  return Chip(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    backgroundColor: VyaparColors.warmIvory,
                    side: const BorderSide(color: VyaparColors.cardBorder),
                    avatar: const Icon(
                      Icons.inventory_2_outlined,
                      size: 16,
                      color: VyaparColors.forestEmerald,
                    ),
                    label: Text(
                      label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: VyaparColors.charcoal,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            if (proposal.actionSummary != null &&
                proposal.actionSummary!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: VyaparColors.softMintLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: VyaparColors.forestEmerald.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: VyaparColors.forestEmeraldDark,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        proposal.actionSummary!,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: VyaparColors.forestEmeraldDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: VyaparColors.warmIvory,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '“${proposal.transcript}”',
                style: const TextStyle(
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                  color: VyaparColors.slateMuted,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: OutlinedButton.icon(
                    key: const ValueKey('cancel_transaction_button'),
                    onPressed: isSaving ? null : onCancel,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 13,
                      ),
                    ),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        strings.cancelBtn,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  tooltip: 'Edit transcript',
                  onPressed: isSaving ? null : onEditTranscript,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(44, 46),
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 4,
                  child: ElevatedButton.icon(
                    key: const ValueKey('confirm_transaction_button'),
                    onPressed: isSaving ? null : onConfirm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: VyaparColors.successGreen,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 13,
                      ),
                    ),
                    icon: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 18,
                          ),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        isSaving ? '...' : strings.confirmBtn,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
