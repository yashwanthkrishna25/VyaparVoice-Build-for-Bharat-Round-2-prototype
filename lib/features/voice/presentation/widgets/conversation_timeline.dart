import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/models/conversation_session.dart';
import '../../domain/models/voice_intent.dart';
import '../../domain/models/voice_language.dart';
import '../../domain/models/voice_status.dart';
import 'transaction_confirmation_card.dart';

/// Displays the animated conversation stream, sample multilingual prompts when
/// idle, interactive candidate customer chips during clarification, and the
/// confirmation card in a single overflow-safe scrollable timeline.
class ConversationTimeline extends StatefulWidget {
  const ConversationTimeline({
    super.key,
    required this.session,
    required this.onSampleTapped,
    required this.onCustomerSelected,
    required this.onConfirmTransaction,
    required this.onCancelTransaction,
    required this.onEditTranscript,
  });

  final ConversationSession session;
  final ValueChanged<String> onSampleTapped;
  final ValueChanged<EntityCandidate> onCustomerSelected;
  final VoidCallback onConfirmTransaction;
  final VoidCallback onCancelTransaction;
  final ValueChanged<String> onEditTranscript;

  @override
  State<ConversationTimeline> createState() => _ConversationTimelineState();
}

class _ConversationTimelineState extends State<ConversationTimeline> {
  final ScrollController _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant ConversationTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session.turns.length != widget.session.turns.length ||
        oldWidget.session.status != widget.session.status) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scrollController.hasClients) return;
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    if (session.turns.isEmpty) {
      return _EmptyConversationWelcome(
        language: session.language,
        onSampleTapped: widget.onSampleTapped,
      );
    }

    final pending = session.pendingTransaction;
    final showCandidates = pending != null && pending.hasAmbiguousCustomer;
    final showConfirmation =
        pending != null &&
        (session.status == VoiceStatus.confirmation ||
            session.status == VoiceStatus.saving);

    final extraCount = (showCandidates ? 1 : 0) + (showConfirmation ? 1 : 0);

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: session.turns.length + extraCount,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index < session.turns.length) {
          return _AnimatedTurnBubble(turn: session.turns[index]);
        }

        final extraIndex = index - session.turns.length;
        if (showCandidates && extraIndex == 0) {
          return _CustomerDisambiguationCard(
            candidates: pending.candidateCustomers,
            onCustomerSelected: widget.onCustomerSelected,
          );
        }

        return TransactionConfirmationCard(
          proposal: pending!,
          isSaving: session.status == VoiceStatus.saving,
          onConfirm: widget.onConfirmTransaction,
          onCancel: widget.onCancelTransaction,
          onEditTranscript: () => widget.onEditTranscript(pending.transcript),
        );
      },
    );
  }
}

class _EmptyConversationWelcome extends StatelessWidget {
  const _EmptyConversationWelcome({
    required this.language,
    required this.onSampleTapped,
  });

  final VoiceLanguage language;
  final ValueChanged<String> onSampleTapped;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(language);
    final samples = switch (language) {
      VoiceLanguage.telugu => <String>[
        language.samplePrompt,
        'రమేష్ కి 2 కేజీ బియ్యం 120 రూపాయలు ఉధార్ ఇచ్చాను',
        'నేటి మొత్తం అమ్మకాలు చెప్పు',
        'ఈరోజు 500 రూపాయలు అమ్మకం జరిగింది',
      ],
      VoiceLanguage.hindi => <String>[
        language.samplePrompt,
        'रमेश को 2 किलो चावल 120 रुपये उधार दिया',
        'Suresh ne 50 rupees diye',
        'आज की कुल बिक्री बताओ',
      ],
      VoiceLanguage.englishIndia => <String>[
        language.samplePrompt,
        'Ramesh ki 2 kilo rice 120 rupees udhaar diya',
        'Suresh ne 50 rupees diye',
        "What are today's sales?",
      ],
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [VyaparColors.softMintLight, VyaparColors.pureWhite],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: VyaparColors.softMint, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: VyaparColors.forestEmerald,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.record_voice_over_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bolo • Becho • Badhao',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: VyaparColors.forestEmeraldDark,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            VoicePhraseDictionary.tapToSpeakHint(language),
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  strings.tryNaturalPhrase,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: VyaparColors.slateMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: samples.map((phrase) {
                    return ActionChip(
                      backgroundColor: VyaparColors.pureWhite,
                      side: const BorderSide(color: VyaparColors.cardBorder),
                      avatar: const Icon(
                        Icons.auto_awesome_rounded,
                        size: 16,
                        color: VyaparColors.harvestAmber,
                      ),
                      label: Text(
                        phrase,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: VyaparColors.charcoal,
                        ),
                      ),
                      onPressed: () => onSampleTapped(phrase),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedTurnBubble extends StatelessWidget {
  const _AnimatedTurnBubble({required this.turn});

  final VoiceTurn turn;

  @override
  Widget build(BuildContext context) {
    final isUser = turn.speaker == TurnSpeaker.user;
    final isSystem = turn.speaker == TurnSpeaker.system;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 10),
            child: child,
          ),
        );
      },
      child: Align(
        alignment: isSystem
            ? Alignment.center
            : (isUser ? Alignment.centerRight : Alignment.centerLeft),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 340),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isSystem
                ? VyaparColors.amberSurface
                : (isUser
                      ? VyaparColors.forestEmerald
                      : VyaparColors.pureWhite),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(isUser ? 18 : 6),
              bottomRight: Radius.circular(isUser ? 6 : 18),
            ),
            border: isUser
                ? null
                : Border.all(
                    color: isSystem
                        ? VyaparColors.harvestAmber.withValues(alpha: 0.4)
                        : VyaparColors.cardBorder,
                  ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (turn.badgeText != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    color: isUser
                        ? Colors.white.withValues(alpha: 0.18)
                        : VyaparColors.softMintLight,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    turn.badgeText!,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: isUser
                          ? Colors.white
                          : VyaparColors.forestEmeraldDark,
                    ),
                  ),
                ),
              ],
              Text(
                turn.text,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.38,
                  fontWeight: FontWeight.w500,
                  color: isUser ? Colors.white : VyaparColors.charcoal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomerDisambiguationCard extends StatelessWidget {
  const _CustomerDisambiguationCard({
    required this.candidates,
    required this.onCustomerSelected,
  });

  final List<EntityCandidate> candidates;
  final ValueChanged<EntityCandidate> onCustomerSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: VyaparColors.amberSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: VyaparColors.harvestAmber.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.people_alt_outlined,
                size: 18,
                color: VyaparColors.charcoal,
              ),
              SizedBox(width: 8),
              Text(
                'Select exact customer account:',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: VyaparColors.charcoal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: candidates.map((candidate) {
              return ActionChip(
                backgroundColor: VyaparColors.pureWhite,
                side: const BorderSide(color: VyaparColors.forestEmerald),
                label: Text(
                  '${candidate.name} (${candidate.subtitle})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: VyaparColors.forestEmeraldDark,
                  ),
                ),
                onPressed: () => onCustomerSelected(candidate),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
