import 'package:flutter/widgets.dart';

typedef FeedbackLabels = ({
  String anonymous,
  String missingContact,
  String contactFailed,
  String deletionUnavailable,
  String unknownColor,
  String unavailable,
});

extension FeedbackLocalization on BuildContext {
  FeedbackLabels get feedbackLabels => switch (Localizations.localeOf(this).languageCode) {
    'hi' => (
      anonymous: 'अनाम',
      missingContact: 'आपूर्तिकर्ता का WhatsApp नंबर उपलब्ध नहीं है।',
      contactFailed: 'WhatsApp नहीं खुल सका।',
      deletionUnavailable: 'अभी खाता हटाना संभव नहीं है। आपका खाता हटाया नहीं गया है।',
      unknownColor: 'अज्ञात रंग',
      unavailable: 'उपलब्ध नहीं',
    ),
    'gu' => (
      anonymous: 'અનામી',
      missingContact: 'સપ્લાયરનો WhatsApp નંબર ઉપલબ્ધ નથી.',
      contactFailed: 'WhatsApp ખોલી શકાયું નથી.',
      deletionUnavailable: 'હાલ ખાતું કાઢી શકાતું નથી. તમારું ખાતું કાઢવામાં આવ્યું નથી.',
      unknownColor: 'અજાણ્યો રંગ',
      unavailable: 'ઉપલબ્ધ નથી',
    ),
    'ta' => (
      anonymous: 'பெயர் வெளியிடப்படவில்லை',
      missingContact: 'விற்பனையாளரின் WhatsApp எண் கிடைக்கவில்லை.',
      contactFailed: 'WhatsApp திறக்க முடியவில்லை.',
      deletionUnavailable: 'இப்போது கணக்கை நீக்க முடியாது. உங்கள் கணக்கு நீக்கப்படவில்லை.',
      unknownColor: 'தெரியாத நிறம்',
      unavailable: 'கிடைக்கவில்லை',
    ),
    'te' => (
      anonymous: 'అజ్ఞాత వ్యక్తి',
      missingContact: 'సరఫరాదారు WhatsApp నంబర్ అందుబాటులో లేదు.',
      contactFailed: 'WhatsApp తెరవలేకపోయాము.',
      deletionUnavailable: 'ఇప్పుడు ఖాతాను తొలగించలేము. మీ ఖాతా తొలగించబడలేదు.',
      unknownColor: 'తెలియని రంగు',
      unavailable: 'అందుబాటులో లేదు',
    ),
    'mr' => (
      anonymous: 'अनामिक',
      missingContact: 'पुरवठादाराचा WhatsApp क्रमांक उपलब्ध नाही.',
      contactFailed: 'WhatsApp उघडता आले नाही.',
      deletionUnavailable: 'सध्या खाते हटवता येत नाही. तुमचे खाते हटवलेले नाही.',
      unknownColor: 'अज्ञात रंग',
      unavailable: 'उपलब्ध नाही',
    ),
    'bn' => (
      anonymous: 'নাম প্রকাশ করা হয়নি',
      missingContact: 'সরবরাহকারীর WhatsApp নম্বর পাওয়া যায়নি।',
      contactFailed: 'WhatsApp খোলা যায়নি।',
      deletionUnavailable: 'এখন অ্যাকাউন্ট মুছে ফেলা যাচ্ছে না। আপনার অ্যাকাউন্ট মুছে ফেলা হয়নি।',
      unknownColor: 'অজানা রং',
      unavailable: 'পাওয়া যায়নি',
    ),
    'kn' => (
      anonymous: 'ಅನಾಮಧೇಯ',
      missingContact: 'ಪೂರೈಕೆದಾರರ WhatsApp ಸಂಖ್ಯೆ ಲಭ್ಯವಿಲ್ಲ.',
      contactFailed: 'WhatsApp ತೆರೆಯಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ.',
      deletionUnavailable: 'ಈಗ ಖಾತೆ ಅಳಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ. ನಿಮ್ಮ ಖಾತೆಯನ್ನು ಅಳಿಸಲಾಗಿಲ್ಲ.',
      unknownColor: 'ಅಜ್ಞಾತ ಬಣ್ಣ',
      unavailable: 'ಲಭ್ಯವಿಲ್ಲ',
    ),
    'ml' => (
      anonymous: 'പേര് വെളിപ്പെടുത്തിയിട്ടില്ല',
      missingContact: 'വിതരണക്കാരന്റെ WhatsApp നമ്പർ ലഭ്യമല്ല.',
      contactFailed: 'WhatsApp തുറക്കാനായില്ല.',
      deletionUnavailable: 'ഇപ്പോൾ അക്കൗണ്ട് ഇല്ലാതാക്കാനാകില്ല. നിങ്ങളുടെ അക്കൗണ്ട് ഇല്ലാതാക്കിയിട്ടില്ല.',
      unknownColor: 'അജ്ഞാത നിറം',
      unavailable: 'ലഭ്യമല്ല',
    ),
    'pa' => (
      anonymous: 'ਗੁਮਨਾਮ',
      missingContact: 'ਸਪਲਾਇਰ ਦਾ WhatsApp ਨੰਬਰ ਉਪਲਬਧ ਨਹੀਂ ਹੈ।',
      contactFailed: 'WhatsApp ਖੋਲ੍ਹਿਆ ਨਹੀਂ ਜਾ ਸਕਿਆ।',
      deletionUnavailable: 'ਇਸ ਵੇਲੇ ਖਾਤਾ ਮਿਟਾਉਣਾ ਸੰਭਵ ਨਹੀਂ ਹੈ। ਤੁਹਾਡਾ ਖਾਤਾ ਮਿਟਾਇਆ ਨਹੀਂ ਗਿਆ ਹੈ।',
      unknownColor: 'ਅਣਜਾਣ ਰੰਗ',
      unavailable: 'ਉਪਲਬਧ ਨਹੀਂ',
    ),
    _ => (
      anonymous: 'Anonymous',
      missingContact: 'Supplier WhatsApp number unavailable.',
      contactFailed: 'Could not open WhatsApp.',
      deletionUnavailable: 'Account deletion is unavailable. Your account has not been deleted.',
      unknownColor: 'Unknown color',
      unavailable: 'Unavailable',
    ),
  };
}
