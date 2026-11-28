/// Bounded conversation states for the VyaparVoice voice assistant.
enum VoiceStatus {
  idle(
    label: 'Ready',
    description: 'Tap the mic or type to record a transaction',
  ),
  listening(
    label: 'Listening',
    description: 'Speak naturally in Telugu, Hindi, or English',
  ),
  processing(
    label: 'Understanding',
    description: 'Analyzing items, quantities, customer, and amount',
  ),
  clarification(
    label: 'Needs Info',
    description: 'Please answer a quick question to complete the entry',
  ),
  confirmation(
    label: 'Confirm Entry',
    description: 'Review details carefully before saving',
  ),
  saving(
    label: 'Saving',
    description: 'Validating and preparing transaction record',
  ),
  success(
    label: 'Completed',
    description: 'Action completed cleanly',
  ),
  error(
    label: 'Attention Needed',
    description: 'Could not process input — please retry or edit text',
  ),
  offline(
    label: 'Offline',
    description: 'Internet unavailable — cloud operations paused',
  );

  const VoiceStatus({
    required this.label,
    required this.description,
  });

  final String label;
  final String description;

  bool get isBusy => this == processing || this == saving;
  bool get isInteractiveTurn =>
      this == clarification || this == confirmation;
}

