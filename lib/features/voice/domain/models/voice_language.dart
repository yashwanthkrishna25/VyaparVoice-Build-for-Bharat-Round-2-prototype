/// Supported initial speech recognition and response languages for VyaparVoice.
enum VoiceLanguage {
  telugu(
    localeId: 'te-IN',
    nativeName: 'తెలుగు',
    englishName: 'Telugu',
    shortCode: 'TE',
    samplePrompt: 'రమేష్ కి 2 కేజీ బియ్యం 120 రూపాయలు ఉధార్ ఇచ్చాను',
    phoneticSample: 'Ramesh ki 2 kilo biyyam 120 rupees udhaar ichanu',
  ),
  hindi(
    localeId: 'hi-IN',
    nativeName: 'हिन्दी',
    englishName: 'Hindi',
    shortCode: 'HI',
    samplePrompt: 'रमेश को 2 किलो चावल 120 रुपये उधार दिया',
    phoneticSample: 'Ramesh ki 2 kilo rice 120 rupees udhaar diya',
  ),
  englishIndia(
    localeId: 'en-IN',
    nativeName: 'English',
    englishName: 'English (India)',
    shortCode: 'EN',
    samplePrompt: 'Add 2 kg rice for 120 rupees credit to Ramesh',
    phoneticSample: 'Add 2 kg rice for 120 rupees credit to Ramesh',
  );

  const VoiceLanguage({
    required this.localeId,
    required this.nativeName,
    required this.englishName,
    required this.shortCode,
    required this.samplePrompt,
    required this.phoneticSample,
  });

  final String localeId;
  final String nativeName;
  final String englishName;
  final String shortCode;
  final String samplePrompt;
  final String phoneticSample;

  static VoiceLanguage fromLocale(String localeId) {
    return VoiceLanguage.values.firstWhere(
      (lang) => lang.localeId == localeId,
      orElse: () => VoiceLanguage.hindi,
    );
  }
}

/// Shopkeeper-friendly translated phrases for core system messages.
///
/// Customer names and money values are interpolated untouched to avoid
/// mistranslating amounts or names.
class VoicePhraseDictionary {
  VoicePhraseDictionary._();

  static String tapToSpeakHint(VoiceLanguage language) {
    switch (language) {
      case VoiceLanguage.telugu:
        return 'మైక్ నొక్కి సహజంగా మాట్లాడండి లేదా కింద టైప్ చేయండి';
      case VoiceLanguage.hindi:
        return 'माइक दबाकर बोलें या नीचे लिखकर भेजें';
      case VoiceLanguage.englishIndia:
        return 'Tap the mic to speak naturally or type below';
    }
  }

  static String manualInputPlaceholder(VoiceLanguage language) {
    switch (language) {
      case VoiceLanguage.telugu:
        return 'ఉదా: రమేష్ కి 2 కేజీ బియ్యం 120 రూపాయలు ఉధార్...';
      case VoiceLanguage.hindi:
        return 'उदा: रमेश की 2 किलो चावल 120 रुपये उधार दिया...';
      case VoiceLanguage.englishIndia:
        return 'e.g. Ramesh ki 2 kilo rice 120 rupees udhaar diya';
    }
  }

  static String offlineBanner(VoiceLanguage language) {
    switch (language) {
      case VoiceLanguage.telugu:
        return 'ఇంటర్నెట్ కనెక్షన్ లేదు. సేవ్ చేసినట్టు తప్పుగా చూపబడదు.';
      case VoiceLanguage.hindi:
        return 'इंटरनेट कनेक्शन नहीं है। ऑफलाइन में क्लाउड सेव नहीं होगा।';
      case VoiceLanguage.englishIndia:
        return 'Your internet connection is unavailable. Cloud saves are paused.';
    }
  }

  static String askRepeatAmount(VoiceLanguage language) {
    switch (language) {
      case VoiceLanguage.telugu:
        return 'దయచేసి మొత్తం రూపాయలలో మళ్లీ చెప్పండి.';
      case VoiceLanguage.hindi:
        return 'कृपया राशि दोबारा बताइए, कितने रुपये हैं?';
      case VoiceLanguage.englishIndia:
        return 'Please repeat the amount in rupees.';
    }
  }

  static String askWhichCustomer(VoiceLanguage language, String name) {
    switch (language) {
      case VoiceLanguage.telugu:
        return '$name పేరుతో ఒకటి కంటే ఎక్కువ ఖాతాలు ఉన్నాయి. ఏ $name కావాలి?';
      case VoiceLanguage.hindi:
        return '$name नाम के कई ग्राहक हैं। आप किस $name की बात कर रहे हैं?';
      case VoiceLanguage.englishIndia:
        return 'Multiple customers match "$name". Which customer do you mean?';
    }
  }

  static String askCustomerName(VoiceLanguage language) {
    switch (language) {
      case VoiceLanguage.telugu:
        return 'ఈ ఎంట్రీ ఏ కస్టమర్ ఖాతాకు సంబంధించినది?';
      case VoiceLanguage.hindi:
        return 'यह एंट्री किस ग्राहक के नाम पर लिखनी है?';
      case VoiceLanguage.englishIndia:
        return 'Which customer is this entry for?';
    }
  }

  static String confirmTransactionPrompt({
    required VoiceLanguage language,
    required String actionLabel,
    required String formattedAmount,
    String? customerName,
  }) {
    final subject = customerName != null && customerName.isNotEmpty
        ? customerName
        : 'Shop';
    switch (language) {
      case VoiceLanguage.telugu:
        return '$subject ఖాతాలో $formattedAmount $actionLabel ఎంట్రీ సేవ్ చేయమంటారా?';
      case VoiceLanguage.hindi:
        return '$subject के खाते में $formattedAmount की $actionLabel एंट्री सेव कर दूं?';
      case VoiceLanguage.englishIndia:
        return 'Save $actionLabel of $formattedAmount for $subject?';
    }
  }

  static String previewSavedMessage({
    required VoiceLanguage language,
    required String formattedAmount,
    String? customerName,
  }) {
    final target = customerName != null && customerName.isNotEmpty
        ? customerName
        : 'your shop';
    switch (language) {
      case VoiceLanguage.telugu:
        return '$target కోసం $formattedAmount ప్రివ్యూ డ్రాఫ్ట్ సిద్ధమైంది (ఫైర్‌బేస్ సేవ్ ఫేజ్ 6లో వస్తుంది).';
      case VoiceLanguage.hindi:
        return '$target की $formattedAmount प्रिव्यू एंट्री तैयार है (क्लाउड सेव फेज़ 6 में जुड़ेगा)।';
      case VoiceLanguage.englishIndia:
        return 'Preview draft prepared for $target ($formattedAmount). Cloud commit activates in Phase 6.';
    }
  }

  static String cancelledMessage(VoiceLanguage language) {
    switch (language) {
      case VoiceLanguage.telugu:
        return 'ఎంట్రీ రద్దు చేయబడింది. ఏ డేటా సేవ్ కాలేదు.';
      case VoiceLanguage.hindi:
        return 'एंट्री रद्द कर दी गई। कोई डेटा सेव नहीं हुआ।';
      case VoiceLanguage.englishIndia:
        return 'Entry cancelled. Nothing was saved.';
    }
  }
}

