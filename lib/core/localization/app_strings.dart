import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/shop_repository.dart';
import '../../features/voice/domain/models/voice_language.dart';

/// Reactive provider returning the active [AppStrings] for the selected
/// language (`te-IN`, `hi-IN`, `en-IN`). Changing language anywhere updates
/// every screen and voice prompt immediately.
final appStringsProvider = Provider<AppStrings>((ref) {
  final locale = ref.watch(
    shopControllerProvider.select((s) => s.db.preferredLanguageLocale),
  );
  return AppStrings.of(VoiceLanguage.fromLocale(locale));
});

/// Complete Telugu, Hindi, and English UI string catalog for VyaparVoice.
class AppStrings {
  const AppStrings._(this.language);

  factory AppStrings.of(VoiceLanguage language) => AppStrings._(language);

  final VoiceLanguage language;

  bool get _isTe => language == VoiceLanguage.telugu;
  bool get _isHi => language == VoiceLanguage.hindi;

  String tr({required String en, required String hi, required String te}) {
    if (_isTe) return te;
    if (_isHi) return hi;
    return en;
  }

  // Brand & Navigation
  String get appName => 'VyaparVoice';
  String get tagline => 'Bolo • Becho • Badhao';
  String get promise => tr(
    en: 'Your Entire Shop. One Simple Conversation.',
    hi: 'आपकी पूरी दुकान। बस एक आसान बातचीत।',
    te: 'మీ పూర్తి దుకాణం. ఒకే ఒక సులభమైన మాటతో.',
  );

  String get navHome => tr(en: 'Home', hi: 'होम', te: 'హోమ్');
  String get navLedger => tr(en: 'Ledger', hi: 'खाता', te: 'ఖాతా');
  String get navBilling => tr(en: 'Billing', hi: 'बिलिंग', te: 'బిల్లింగ్');
  String get navMore => tr(en: 'More', hi: 'और', te: 'మరిన్ని');
  String get changeLanguage =>
      tr(en: 'Change Language', hi: 'भाषा बदलें', te: 'భాష మార్చండి');
  String get selectLanguageTitle => tr(
    en: 'Select Your Language',
    hi: 'अपनी भाषा चुनें',
    te: 'మీ భాషను ఎంచుకోండి',
  );
  String get selectLanguageSubtitle => tr(
    en: 'The entire app & voice assistant will run in this language',
    hi: 'पूरा ऐप और वॉइस असिस्टेंट इसी भाषा में चलेगा',
    te: 'యాప్ మొత్తం మరియు వాయిస్ అసిస్టెంట్ ఇదే భాషలో పనిచేస్తాయి',
  );
  String get continueBtn =>
      tr(en: 'Continue', hi: 'शुरू करें / आगे बढ़ें', te: 'కొనసాగించండి');

  // Auth & Onboarding
  String get loginTitle => tr(
    en: 'VyaparVoice Login',
    hi: 'व्यापारवॉइस लॉगिन',
    te: 'వ్యాపార్‌వాయిస్ లాగిన్',
  );
  String get namasteDukandar => tr(
    en: 'Namaste Dukandar!',
    hi: 'नमस्ते दुकानदार जी!',
    te: 'నమస్తే వ్యాపారి గారు!',
  );
  String get loginSubtitle => tr(
    en: 'Enter your mobile number to manage your shop with voice & Khata.',
    hi: 'वॉइस और खाता से दुकान चलाने के लिए अपना मोबाइल नंबर डालें।',
    te: 'వాయిస్ మరియు ఖాతాతో మీ దుకాణాన్ని నడపడానికి మొబైల్ నంబర్ నమోదు చేయండి.',
  );
  String get ownerMode =>
      tr(en: 'Shop Owner', hi: 'दुकान मालिक', te: 'దుకాణ యజమాని');
  String get staffMode =>
      tr(en: 'Staff / Munim', hi: 'स्टाफ / मुनीम', te: 'సిబ్బంది / మునీమ్');
  String get mobileNumberLabel =>
      tr(en: 'Mobile Number', hi: 'मोबाइल नंबर', te: 'మొబైల్ నంబర్');
  String get getOtp =>
      tr(en: 'Get OTP', hi: 'ओ.टी.पी भेजें', te: 'OTP పొందండి');
  String get openSampleShop => tr(
    en: 'Open Sample Development Shop (5 Roles)',
    hi: 'सैंपल डेवलपमेंट दुकान खोलें (5 भूमिकाएं)',
    te: 'నమూనా దుకాణం తెరవండి (5 పాత్రలు)',
  );
  String get otpTitle =>
      tr(en: 'OTP Verification', hi: 'ओ.टी.पी सत्यापन', te: 'OTP ధృవీకరణ');
  String get verifyAndProceed => tr(
    en: 'Verify & Proceed',
    hi: 'सत्यापित करें और आगे बढ़ें',
    te: 'ధృవీకరించి కొనసాగండి',
  );
  String get selectRolePrompt => tr(
    en: 'Tap your profile & enter 4-digit PIN',
    hi: 'अपनी भूमिका चुनें और 4 अंकों का पिन डालें',
    te: 'మీ పాత్రను ఎంచుకుని 4 అంకెల PIN నమోదు చేయండి',
  );
  String get registerDukaan => tr(
    en: 'Register Dukaan',
    hi: 'नई दुकान जोड़ें',
    te: 'కొత్త దుకాణం నమోదు',
  );
  String get completeRegistration => tr(
    en: 'Complete Registration & Launch',
    hi: 'पंजीकरण पूरा करें और शुरू करें',
    te: 'నమోదు పూర్తి చేసి ప్రారంభించండి',
  );

  // Dashboard
  String get online => tr(en: 'Online', hi: 'ऑनलाइन', te: 'ఆన్‌లైన్');
  String get offline => tr(en: 'Offline', hi: 'ऑफलाइन', te: 'ఆఫ్‌లైన్');
  String get todaysTotalSales => tr(
    en: "Today's Total Sales",
    hi: 'आज की कुल बिक्री',
    te: 'నేటి మొత్తం అమ్మకాలు',
  );
  String get bills => tr(en: 'Bills', hi: 'बिल', te: 'బిల్లులు');
  String get cash => tr(en: 'Cash', hi: 'नकद', te: 'నగదు');
  String get upi => tr(en: 'UPI', hi: 'यूपीआई', te: 'UPI');
  String get credit => tr(en: 'Credit', hi: 'उधार', te: 'ఉధార్');
  String get marketUdhaar => tr(
    en: 'Market Udhaar (Due)',
    hi: 'बाज़ार उधार (बकाया)',
    te: 'మార్కెట్ ఉధార్ (బాకీ)',
  );
  String get quickActions =>
      tr(en: 'Quick Actions', hi: 'त्वरित कार्य', te: 'త్వరిత పనులు');
  String get voiceShortcuts => tr(
    en: 'Quick Voice Shortcuts',
    hi: 'वॉइस शॉर्टकट',
    te: 'త్వరిత వాయిస్ షార్ట్‌కట్లు',
  );
  String get liveDukaanFeed => tr(
    en: 'Live Dukaan Feed',
    hi: 'दुकान की ताज़ा गतिविधियां',
    te: 'దుకాణం తాజా వివరాలు',
  );
  String get qaVoiceSale =>
      tr(en: 'Voice Sale', hi: 'बोलकर बिल', te: 'వాయిస్ బిల్');
  String get qaNewBill => tr(en: 'New Bill', hi: 'नया बिल', te: 'కొత్త బిల్');
  String get qaUdhaarPay =>
      tr(en: 'Udhaar Pay', hi: 'उधार जमा', te: 'బాకీ వసూలు');
  String get qaInventory => tr(en: 'Inventory', hi: 'स्टॉक', te: 'స్టాక్');
  String get qaExpenses => tr(en: 'Expenses', hi: 'खर्च', te: 'ఖర్చులు');
  String get qaSuppliers => tr(en: 'Suppliers', hi: 'सप्लायर', te: 'సప్లయర్లు');
  String get qaMunim => tr(en: 'Munim', hi: 'मुनीम', te: 'మునీమ్');
  String get qaReports => tr(en: 'Reports', hi: 'रिपोर्ट्स', te: 'నివేదికలు');

  // Ledger
  String get khataTitle =>
      tr(en: 'Khata Ledger', hi: 'खाता बही', te: 'ఖాతా పుస్తకం');
  String get lenaBaaki => tr(
    en: 'Lena Baaki (Receivable)',
    hi: 'लेना बाकी (ग्राहकों से)',
    te: 'రావలసిన బాకీ',
  );
  String get denaBaaki => tr(
    en: 'Dena Baaki (Suppliers)',
    hi: 'देना बाकी (सप्लायर)',
    te: 'చెల్లించవలసిన బాకీ',
  );
  String get searchCustomersHint => tr(
    en: 'Search customer name or phone...',
    hi: 'ग्राहक का नाम या फोन खोजें...',
    te: 'కస్టమర్ పేరు లేదా ఫోన్ వెతకండి...',
  );
  String get filterAll => tr(en: 'All', hi: 'सभी', te: 'అన్నీ');
  String get filterDue => tr(en: 'Due Balance', hi: 'बकाया', te: 'బాకీ ఉన్నవి');
  String get filterOverdue =>
      tr(en: 'Overdue > 7d', hi: '7 दिन से बाकी', te: '7 రోజులు దాటినవి');
  String get statement =>
      tr(en: 'Statement', hi: 'खाता विवरण', te: 'ఖాతా వివరాలు');
  String get receivePay =>
      tr(en: 'Receive Pay', hi: 'भुगतान लें', te: 'డబ్బు తీసుకోండి');
  String get copyReminder => tr(en: 'Remind', hi: 'रिमाइंडर', te: 'రిమైండర్');

  // POS Billing
  String get posTitle => tr(
    en: 'Voice POS & Billing',
    hi: 'वॉइस पी.ओ.एस व बिलिंग',
    te: 'వాయిస్ POS & బిల్లింగ్',
  );
  String get searchProductsHint => tr(
    en: 'Search products by name or SKU...',
    hi: 'सामान का नाम या कोड खोजें...',
    te: 'వస్తువు పేరు లేదా SKU వెతకండి...',
  );
  String get currentCart => tr(
    en: 'Current Order Cart',
    hi: 'वर्तमान बिल कार्ट',
    te: 'ప్రస్తుత ఆర్డర్ కార్ట్',
  );
  String get discountLabel =>
      tr(en: 'Discount (₹)', hi: 'छूट (₹)', te: 'డిస్కౌంట్ (₹)');
  String get grandTotal =>
      tr(en: 'Grand Total', hi: 'कुल राशि', te: 'మొత్తం బిల్');
  String get paymentOptions =>
      tr(en: 'Payment Options', hi: 'भुगतान का तरीका', te: 'చెల్లింపు విధానం');
  String get generateBill => tr(
    en: 'Generate Bill & Save Entry',
    hi: 'बिल बनाएं और सेव करें',
    te: 'బిల్ తయారు చేసి సేవ్ చేయండి',
  );

  // More & Reports
  String get reportsTitle => tr(
    en: 'Reports & Shop Modules',
    hi: 'रिपोर्ट्स व दुकान मॉड्यूल',
    te: 'నివేదికలు & దుకాణం విభాగాలు',
  );
  String get businessSummary => tr(
    en: 'Business Performance Summary',
    hi: 'व्यापार प्रदर्शन सारांश',
    te: 'వ్యాపార పనితీరు సారాంశం',
  );
  String get shopModules =>
      tr(en: 'Shop Modules', hi: 'दुकान के विभाग', te: 'దుకాణం విభాగాలు');
  String get switchRole =>
      tr(en: 'Switch Role', hi: 'भूमिका बदलें', te: 'పాత్ర మార్చండి');
  String get signOut => tr(en: 'Sign Out', hi: 'लॉग आउट', te: 'లాగ్ అవుట్');

  // Voice Assistant UI
  String get confirmBtn =>
      tr(en: 'Confirm', hi: 'पुष्टि करें', te: 'నిర్ధారించండి');
  String get cancelBtn => tr(en: 'Cancel', hi: 'रद्द करें', te: 'రద్దు చేయండి');
  String get replayBtn =>
      tr(en: 'Replay', hi: 'दोबारा सुनें', te: 'మళ్ళీ వినండి');
  String get stopBtn => tr(en: 'Stop', hi: 'रोकें', te: 'ఆపండి');
  String get tryNaturalPhrase => tr(
    en: 'Try a natural shopkeeper phrase:',
    hi: 'बोलने या लिखने के लिए उदाहरण चुनें:',
    te: 'మాట్లాడటానికి లేదా టైప్ చేయడానికి ఉదాహరణ ఎంచుకోండి:',
  );
}
