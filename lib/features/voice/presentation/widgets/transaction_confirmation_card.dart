import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/models/voice_intent.dart';

/// Accessible high-clarity confirmation card shown before any financial write.
class TransactionConfirmationCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: VyaparColors.amberSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: VyaparColors.harvestAmber.withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Text(
                      'PHASE 1 PREVIEW',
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
                  final label =
                      qty.isEmpty ? item.name : '$qty ${item.name}';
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
                  child: OutlinedButton.icon(
                    key: const ValueKey('cancel_transaction_button'),
                    onPressed: isSaving ? null : onCancel,
                    icon: const Icon(Icons.close_rounded, size: 20),
                    label: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.outlined(
                  tooltip: 'Edit transcript',
                  onPressed: isSaving ? null : onEditTranscript,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(52, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    key: const ValueKey('confirm_transaction_button'),
                    onPressed: isSaving ? null : onConfirm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: VyaparColors.successGreen,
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
                        : const Icon(Icons.check_circle_outline_rounded),
                    label: Text(isSaving ? 'Preparing...' : 'Confirm'),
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

