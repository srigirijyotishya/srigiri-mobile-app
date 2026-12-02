import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

/// "Coming soon" bottom sheet for Astrology Consultation (live chat with astrologers).
/// Same look as the service details sheet in Our Services: handle bar, title + close,
/// gradient banner with the service illustration.
Future<void> showConsultationComingSoon(BuildContext context) {
  const t = <String, Map<String, String>>{
    'title': {'en': 'Astrology Consultation', 'kn': 'ಜ್ಯೋತಿಷ್ಯ ಸಮಾಲೋಚನೆ', 'hi': 'ज्योतिष परामर्श'},
    'badge': {'en': 'Coming soon', 'kn': 'ಶೀಘ್ರದಲ್ಲೇ ಬರಲಿದೆ', 'hi': 'जल्द आ रहा है'},
    'headline': {
      'en': 'Talk to our astrologers live',
      'kn': 'ನಮ್ಮ ಜ್ಯೋತಿಷಿಗಳೊಂದಿಗೆ ನೇರವಾಗಿ ಮಾತನಾಡಿ',
      'hi': 'हमारे ज्योतिषियों से सीधे बात करें',
    },
    'body': {
      'en': 'Soon you can chat live with experienced Vedic astrologers of Shrigiri Jyotishya, ask about your '
          'career, marriage, health, family or finances, and get guidance and remedies for your problems.',
      'kn': 'ಶೀಘ್ರದಲ್ಲೇ ಶ್ರೀಗಿರಿ ಜ್ಯೋತಿಷ್ಯದ ಅನುಭವಿ ವೈದಿಕ ಜ್ಯೋತಿಷಿಗಳೊಂದಿಗೆ ನೇರ ಚಾಟ್ ಮಾಡಿ, ನಿಮ್ಮ ಉದ್ಯೋಗ, ವಿವಾಹ, ಆರೋಗ್ಯ, '
          'ಕುಟುಂಬ ಅಥವಾ ಹಣಕಾಸಿನ ಬಗ್ಗೆ ಕೇಳಿ, ನಿಮ್ಮ ಸಮಸ್ಯೆಗಳಿಗೆ ಮಾರ್ಗದರ್ಶನ ಮತ್ತು ಪರಿಹಾರ ಪಡೆಯಿರಿ.',
      'hi': 'जल्द ही श्रीगिरि ज्योतिष्य के अनुभवी वैदिक ज्योतिषियों से लाइव चैट करें, अपने करियर, विवाह, स्वास्थ्य, '
          'परिवार या धन के बारे में पूछें और अपनी समस्याओं के लिए मार्गदर्शन व उपाय पाएं।',
    },
    'f1': {'en': 'Live one-to-one chat', 'kn': 'ನೇರ ಒಬ್ಬರಿಗೊಬ್ಬರ ಚಾಟ್', 'hi': 'लाइव वन-टू-वन चैट'},
    'f2': {'en': 'Experienced Vedic astrologers', 'kn': 'ಅನುಭವಿ ವೈದಿಕ ಜ್ಯೋತಿಷಿಗಳು', 'hi': 'अनुभवी वैदिक ज्योतिषी'},
    'f3': {'en': 'Remedies (parihara) for your problems', 'kn': 'ನಿಮ್ಮ ಸಮಸ್ಯೆಗಳಿಗೆ ಪರಿಹಾರ', 'hi': 'आपकी समस्याओं के उपाय'},
    'f4': {'en': 'Private and confidential', 'kn': 'ಖಾಸಗಿ ಮತ್ತು ಗೌಪ್ಯ', 'hi': 'निजी और गोपनीय'},
    'meanwhile': {
      'en': 'Meanwhile, you can book a consultation from Our Services and chat with the astrologer inside your booking.',
      'kn': 'ಅಲ್ಲಿಯವರೆಗೆ, ನಮ್ಮ ಸೇವೆಗಳಿಂದ ಸಮಾಲೋಚನೆ ಬುಕ್ ಮಾಡಿ ಬುಕಿಂಗ್‌ನಲ್ಲೇ ಜ್ಯೋತಿಷಿಗಳೊಂದಿಗೆ ಚಾಟ್ ಮಾಡಬಹುದು.',
      'hi': 'तब तक आप हमारी सेवाओं से परामर्श बुक करके बुकिंग में ही ज्योतिषी से चैट कर सकते हैं।',
    },
    'ok': {'en': 'Okay', 'kn': 'ಸರಿ', 'hi': 'ठीक है'},
  };

  final lang = ['en', 'kn', 'hi'].contains(context.locale.languageCode) ? context.locale.languageCode : 'en';
  String tr(String k) => t[k]?[lang] ?? t[k]!['en']!;

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (sheetCtx) {
      final text = Theme.of(sheetCtx).textTheme;
      Widget feature(IconData icon, String label) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: AppColors.serviceAstrologyBg, borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 18, color: AppColors.serviceAstrologyMandala),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: text.bodyMedium?.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600))),
            ]),
          );

      return DraggableScrollableSheet(
        initialChildSize: 0.68,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, scrollController) => Column(children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 6),
            width: 42,
            height: 4,
            decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 16, 12),
            child: Row(children: [
              Expanded(child: Text(tr('title'), style: text.displayMedium)),
              GestureDetector(
                onTap: () => Navigator.pop(sheetCtx),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(color: AppColors.background, shape: BoxShape.circle),
                  child: const Icon(Icons.close_rounded, size: 20, color: AppColors.textSecondary),
                ),
              ),
            ]),
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              children: [
                // Banner with the service illustration and the "Coming soon" badge
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.serviceAstrologyGradientStart, AppColors.serviceAstrologyGradientEnd],
                    ),
                  ),
                  child: Row(children: [
                    Image.asset('assets/images/glob.png', width: 64, height: 64, fit: BoxFit.contain),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(color: AppColors.serviceAstrologyMandala, borderRadius: BorderRadius.circular(12)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.schedule_rounded, size: 13, color: AppColors.surface),
                            const SizedBox(width: 4),
                            Text(tr('badge'), style: text.bodySmall?.copyWith(color: AppColors.surface, fontWeight: FontWeight.bold)),
                          ]),
                        ),
                        const SizedBox(height: 8),
                        Text(tr('headline'), style: text.bodyLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(height: 18),
                Text(tr('body'), style: text.bodyMedium?.copyWith(color: AppColors.textSecondary, height: 1.5)),
                const SizedBox(height: 14),
                feature(Icons.forum_rounded, tr('f1')),
                feature(Icons.auto_awesome_rounded, tr('f2')),
                feature(Icons.spa_rounded, tr('f3')),
                feature(Icons.lock_rounded, tr('f4')),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.statusAcceptedBg, borderRadius: BorderRadius.circular(12)),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.primaryDark),
                    const SizedBox(width: 8),
                    Expanded(child: Text(tr('meanwhile'), style: text.bodySmall?.copyWith(color: AppColors.textPrimary, height: 1.4))),
                  ]),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(onPressed: () => Navigator.pop(sheetCtx), child: Text(tr('ok'))),
                ),
              ],
            ),
          ),
        ]),
      );
    },
  );
}
