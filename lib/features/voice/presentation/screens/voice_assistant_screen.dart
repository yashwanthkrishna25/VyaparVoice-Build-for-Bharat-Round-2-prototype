import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/repositories/shop_repository.dart' as shop_repo;
import '../../application/conversation_manager.dart';
import '../../domain/models/voice_status.dart';
import '../widgets/animated_mic_button.dart';
import '../widgets/conversation_timeline.dart';
import '../widgets/language_selector_bar.dart';
import '../widgets/setup_status_sheet.dart';

class VoiceAssistantScreen extends ConsumerStatefulWidget {
  const VoiceAssistantScreen({super.key});

  @override
  ConsumerState<VoiceAssistantScreen> createState() =>
      _VoiceAssistantScreenState();
}

class _VoiceAssistantScreenState extends ConsumerState<VoiceAssistantScreen> {
  final TextEditingController _transcriptController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  @override
  void initState() {
    super.initState();
    _initConnectivityListener();
  }

  Future<void> _initConnectivityListener() async {
    try {
      final connectivity = Connectivity();
      final results = await connectivity.checkConnectivity();
      _applyConnectivity(results);
      _connectivitySub = connectivity.onConnectivityChanged.listen(
        _applyConnectivity,
        onError: (_) {},
      );
    } on MissingPluginException {
      // Widget tests or platforms without connectivity plugin keep default online state.
    } catch (_) {
      // Non-fatal fallback.
    }
  }

  void _applyConnectivity(List<ConnectivityResult> results) {
    if (!mounted) return;
    final hasConnection = results.any((r) => r != ConnectivityResult.none);
    ref
        .read(conversationManagerProvider.notifier)
        .setOnlineStatus(hasConnection);
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    _transcriptController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }

  void _submitManualTranscript() {
    final text = _transcriptController.text.trim();
    if (text.isEmpty) return;
    final isEdited = ref.read(conversationManagerProvider).isEditingTranscript;
    _transcriptController.clear();
    _inputFocusNode.unfocus();
    ref
        .read(conversationManagerProvider.notifier)
        .submitTranscript(text, isEdited: isEdited);
  }

  void _loadTranscriptForEditing(String existingText) {
    _transcriptController.text = existingText;
    _transcriptController.selection = TextSelection.fromPosition(
      TextPosition(offset: existingText.length),
    );
    ref.read(conversationManagerProvider.notifier).setTranscriptEditMode(true);
    _inputFocusNode.requestFocus();
  }

  void _openSetupStatusSheet() {
    final config = ref.read(appConfigProvider);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: VyaparColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => SetupStatusSheet(config: config),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(conversationManagerProvider, (previous, next) {
      if (next.status == VoiceStatus.listening &&
          next.liveTranscript.isNotEmpty &&
          _transcriptController.text != next.liveTranscript) {
        _transcriptController.text = next.liveTranscript;
        _transcriptController.selection = TextSelection.fromPosition(
          TextPosition(offset: next.liveTranscript.length),
        );
      } else if (previous?.status == VoiceStatus.listening &&
          next.status != VoiceStatus.listening &&
          !next.isEditingTranscript) {
        _transcriptController.clear();
      }
    });
    final session = ref.watch(conversationManagerProvider);
    final manager = ref.read(conversationManagerProvider.notifier);
    final config = ref.watch(appConfigProvider);
    final autoSpeak = ref.watch(autoSpeakEnabledProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                _BrandHeader(
                  isOnline: session.isOnline,
                  isPreviewMode: config.isPreviewModeOnly,
                  autoSpeak: autoSpeak,
                  onToggleAutoSpeak: () =>
                      ref.read(autoSpeakEnabledProvider.notifier).toggle(),
                  strings: AppStrings.of(session.language),
                  onSetupTap: _openSetupStatusSheet,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: LanguageSelectorBar(
                    selectedLanguage: session.language,
                    onLanguageSelected: (lang) async {
                      await ref
                          .read(shop_repo.shopControllerProvider.notifier)
                          .setPreferredLanguage(lang.localeId);
                      await manager.setLanguage(lang);
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _VoiceStatusBanner(
                    status: session.status,
                    errorMessage: session.errorMessage,
                    lastAssistantMessage: session.lastAssistantMessage,
                    onRetry: manager.resetToIdle,
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: ConversationTimeline(
                    session: session,
                    onSampleTapped: (phrase) {
                      _loadTranscriptForEditing(phrase);
                      _submitManualTranscript();
                    },
                    onCustomerSelected: manager.selectCustomerCandidate,
                    onConfirmTransaction: manager.confirmPendingTransaction,
                    onCancelTransaction: manager.cancelPendingTransaction,
                    onEditTranscript: _loadTranscriptForEditing,
                  ),
                ),
                _ManualTranscriptCard(
                  controller: _transcriptController,
                  focusNode: _inputFocusNode,
                  placeholder: session.language.samplePrompt,
                  isEditing: session.isEditingTranscript,
                  onChanged: manager.updateEditableTranscript,
                  onSubmit: _submitManualTranscript,
                ),
                _HeroVoiceDock(
                  status: session.status,
                  hasReplayableMessage:
                      session.lastAssistantMessage != null &&
                      session.lastAssistantMessage!.isNotEmpty,
                  onMicTap: manager.toggleListening,
                  onReplayTap: manager.replayLastResponse,
                  onCancelTap: () {
                    if (session.status == VoiceStatus.listening) {
                      manager.cancelListening();
                    } else if (session.pendingTransaction != null) {
                      manager.cancelPendingTransaction();
                    } else {
                      manager.resetToIdle();
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({
    required this.isOnline,
    required this.isPreviewMode,
    required this.autoSpeak,
    required this.onToggleAutoSpeak,
    required this.strings,
    required this.onSetupTap,
  });

  final bool isOnline;
  final bool isPreviewMode;
  final bool autoSpeak;
  final VoidCallback onToggleAutoSpeak;
  final AppStrings strings;
  final VoidCallback onSetupTap;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          if (canPop) ...[
            IconButton(
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: VyaparColors.charcoal,
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: 4),
          ],
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              'assets/images/vyapar_voice_logo.jpg',
              width: 46,
              height: 46,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: VyaparColors.forestEmerald,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'VyaparVoice',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18.5,
                    fontWeight: FontWeight.w900,
                    color: VyaparColors.charcoal,
                    letterSpacing: -0.4,
                  ),
                ),
                Text(
                  strings.promise,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: VyaparColors.slateMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: autoSpeak ? 'Mute AI Voice' : 'Enable AI Voice',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
            onPressed: onToggleAutoSpeak,
            icon: Icon(
              autoSpeak ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              size: 20,
              color: autoSpeak
                  ? VyaparColors.forestEmerald
                  : VyaparColors.slateMuted,
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            key: const ValueKey('setup_status_pill'),
            onTap: onSetupTap,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: isOnline
                    ? (isPreviewMode
                          ? VyaparColors.amberSurface
                          : VyaparColors.successSurface)
                    : VyaparColors.errorSurface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isOnline
                      ? (isPreviewMode
                            ? VyaparColors.harvestAmber.withValues(alpha: 0.6)
                            : VyaparColors.successGreen.withValues(alpha: 0.5))
                      : VyaparColors.errorRed.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isOnline
                        ? (isPreviewMode
                              ? Icons.tune_rounded
                              : Icons.cloud_done_rounded)
                        : Icons.cloud_off_rounded,
                    size: 15,
                    color: isOnline
                        ? (isPreviewMode
                              ? VyaparColors.charcoal
                              : VyaparColors.successGreen)
                        : VyaparColors.errorRed,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    isOnline ? (isPreviewMode ? 'Setup' : 'Online') : 'Offline',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: VyaparColors.charcoal,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VoiceStatusBanner extends StatelessWidget {
  const _VoiceStatusBanner({
    required this.status,
    required this.errorMessage,
    required this.lastAssistantMessage,
    required this.onRetry,
  });

  final VoiceStatus status;
  final String? errorMessage;
  final String? lastAssistantMessage;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color accent;
    final IconData icon;

    switch (status) {
      case VoiceStatus.listening:
        bg = VyaparColors.softMint;
        accent = VyaparColors.forestEmeraldDark;
        icon = Icons.graphic_eq_rounded;
      case VoiceStatus.processing:
      case VoiceStatus.saving:
        bg = VyaparColors.amberSurface;
        accent = VyaparColors.charcoal;
        icon = Icons.hourglass_top_rounded;
      case VoiceStatus.clarification:
        bg = VyaparColors.amberSurface;
        accent = VyaparColors.charcoal;
        icon = Icons.help_outline_rounded;
      case VoiceStatus.confirmation:
        bg = VyaparColors.softMintLight;
        accent = VyaparColors.forestEmeraldDark;
        icon = Icons.fact_check_outlined;
      case VoiceStatus.success:
        bg = VyaparColors.successSurface;
        accent = VyaparColors.successGreen;
        icon = Icons.check_circle_outline_rounded;
      case VoiceStatus.error:
      case VoiceStatus.offline:
        bg = VyaparColors.errorSurface;
        accent = VyaparColors.errorRed;
        icon = status == VoiceStatus.offline
            ? Icons.wifi_off_rounded
            : Icons.error_outline_rounded;
      case VoiceStatus.idle:
        bg = VyaparColors.pureWhite;
        accent = VyaparColors.forestEmerald;
        icon = Icons.mic_none_rounded;
    }

    final detail =
        errorMessage ??
        (status == VoiceStatus.listening && lastAssistantMessage != null
            ? lastAssistantMessage!
            : status.description);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: Container(
        key: ValueKey('${status.name}_${errorMessage ?? ''}'),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withValues(alpha: 0.28)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: accent),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status.label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                  Text(
                    detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: VyaparColors.charcoal,
                    ),
                  ),
                ],
              ),
            ),
            if (status == VoiceStatus.error)
              TextButton(onPressed: onRetry, child: const Text('Reset')),
          ],
        ),
      ),
    );
  }
}

class _ManualTranscriptCard extends StatelessWidget {
  const _ManualTranscriptCard({
    required this.controller,
    required this.focusNode,
    required this.placeholder,
    required this.isEditing,
    required this.onChanged,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String placeholder;
  final bool isEditing;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: const ValueKey('manual_transcript_input'),
              controller: controller,
              focusNode: focusNode,
              onChanged: onChanged,
              onSubmitted: (_) => onSubmit(),
              textInputAction: TextInputAction.send,
              style: const TextStyle(
                fontSize: 14.5,
                color: VyaparColors.charcoal,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: placeholder,
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: VyaparColors.slateMuted,
                ),
                prefixIcon: Icon(
                  isEditing
                      ? Icons.edit_note_rounded
                      : Icons.keyboard_alt_outlined,
                  color: VyaparColors.forestEmerald,
                ),
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (_, value, _) {
                    if (value.text.isEmpty) return const SizedBox.shrink();
                    return IconButton(
                      tooltip: 'Clear text',
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        controller.clear();
                        onChanged('');
                      },
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 52,
            width: 56,
            child: ElevatedButton(
              key: const ValueKey('send_transcript_button'),
              onPressed: onSubmit,
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Icon(Icons.send_rounded, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroVoiceDock extends ConsumerWidget {
  const _HeroVoiceDock({
    required this.status,
    required this.hasReplayableMessage,
    required this.onMicTap,
    required this.onReplayTap,
    required this.onCancelTap,
  });

  final VoiceStatus status;
  final bool hasReplayableMessage;
  final VoidCallback onMicTap;
  final VoidCallback onReplayTap;
  final VoidCallback onCancelTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      decoration: const BoxDecoration(color: VyaparColors.warmIvory),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _DockCircleAction(
            icon: Icons.volume_up_rounded,
            label: strings.replayBtn,
            enabled: hasReplayableMessage,
            onTap: onReplayTap,
          ),
          AnimatedMicButton(
            status: status,
            onPressed: onMicTap,
            onLongPressCancel: onCancelTap,
          ),
          _DockCircleAction(
            icon: Icons.close_rounded,
            label: status == VoiceStatus.listening
                ? strings.stopBtn
                : strings.cancelBtn,
            enabled: status != VoiceStatus.idle,
            onTap: onCancelTap,
          ),
        ],
      ),
    );
  }
}

class _DockCircleAction extends StatelessWidget {
  const _DockCircleAction({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.filledTonal(
            onPressed: enabled ? onTap : null,
            style: IconButton.styleFrom(
              backgroundColor: VyaparColors.pureWhite,
              foregroundColor: VyaparColors.charcoal,
              minimumSize: const Size(52, 52),
              side: const BorderSide(color: VyaparColors.cardBorder),
            ),
            icon: Icon(icon),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: VyaparColors.slateMuted,
            ),
          ),
        ],
      ),
    );
  }
}
