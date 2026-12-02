import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../utils/app_colors.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/google_translate_button.dart';
import '../history/consultation_history_screen.dart';
import 'controllers/weekly_horoscope_controller.dart';
import 'widgets/horoscope_zodiac_grid.dart';
import 'widgets/horoscope_detail_card.dart';

class WeeklyHoroscopeScreen extends StatefulWidget {
  const WeeklyHoroscopeScreen({super.key});

  @override
  State<WeeklyHoroscopeScreen> createState() => _WeeklyHoroscopeScreenState();
}

class _WeeklyHoroscopeScreenState extends State<WeeklyHoroscopeScreen> {
  late final WeeklyHoroscopeController _controller;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _resultCardKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _controller = WeeklyHoroscopeController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Initialize controller with current locale once context is available
    if (_controller.zodiacSigns.isEmpty && !_controller.isLoadingSigns) {
      _controller.init(context.locale.languageCode);
    } else if (_controller.zodiacSigns.isEmpty) {
      _controller.init(context.locale.languageCode);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToResult() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _resultCardKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    String lang = context.locale.languageCode;
    if (!['kn', 'en', 'hi'].contains(lang)) {
      lang = 'kn';
    }

    final labels = {
      'header': {
        'kn': 'ದೈವಿಕ ಮಾರ್ಗದರ್ಶನ',
        'en': 'Divine Guidance',
        'hi': 'दैवीय मार्गदर्शन',
      },
      'subtitle': {
        'kn': 'ಇಂದು ನಕ್ಷತ್ರಗಳು ನಿಮಗಾಗಿ ಏನು ಸೂಚಿಸುತ್ತಿವೆ ಎಂಬುದನ್ನು ತಿಳಿದುಕೊಳ್ಳಿ.',
        'en': 'Discover what the stars indicate for your Rashi this week.',
        'hi': 'जानिए इस सप्ताह नक्षत्र आपकी राशि के लिए क्या संकेत दे रहे हैं।',
      },
      'card_title': {
        'kn': 'ವಾರದ ರಾಶಿಭವಿಷ್ಯ',
        'en': 'Weekly Horoscope (Rashi Bhavishya)',
        'hi': 'साप्ताहिक राशिफल (राशि भविष्य)',
      },
      'card_desc': {
        'kn': 'ವೈಯಕ್ತಿಕ ದೈವಿಕ ತಿಳಿವಳಿಕೆಯನ್ನು ಪಡೆಯಲು ನಿಮ್ಮ ರಾಶಿಯನ್ನು ಆಯ್ಕೆಮಾಡಿ.',
        'en': 'Select your Rashi below to view your sacred weekly forecast.',
        'hi': 'अपना साप्ताहिक राशिफल देखने के लिए नीचे अपनी राशि चुनें।',
      },
      'parihara': {
        'kn': 'ಪರಿಹಾರ (Sacred Remedy)',
        'en': 'ಪರಿಹಾರ / Sacred Remedy',
        'hi': 'परिहार / धार्मिक उपाय',
      },
      'share_btn': {
        'kn': 'ಈ ರಾಶಿಭವಿಷ್ಯವನ್ನು ಹಂಚಿಕೊಳ್ಳಿ (Share)',
        'en': 'Share This Horoscope',
        'hi': 'यह राशिफल साझा करें',
      },
      'updating_soon': {
        'kn': 'ವಾರದ ರಾಶಿಭವಿಷ್ಯವನ್ನು ಶೀಘ್ರದಲ್ಲೇ ನವೀಕರಿಸಲಾಗುವುದು.',
        'en': 'We will be updating the weekly horoscope soon.',
        'hi': 'साप्ताहिक राशिफल शीघ्र ही अपडेट किया जाएगा।',
      },
    };

    String getLabel(String key) =>
        labels[key]?[lang] ?? labels[key]?['kn'] ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/navagrahBG.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top Bar (Back, Translator, & History)
                Padding(
                  padding: const EdgeInsets.only(
                    left: 16.0,
                    right: 16.0,
                    top: 16.0,
                    bottom: 8.0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.surface.withValues(alpha: 0.9),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_back_ios_new,
                            size: 20,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          GoogleTranslateButton(
                            onLanguageChanged: (newLang) {
                              _controller.updateTranslation(newLang);
                            },
                          ),
                          const SizedBox(width: 10),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const ConsultationHistoryScreen(),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.surface.withValues(alpha: 0.9),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.history,
                                size: 20,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Main Content
                Expanded(
                  child: ListenableBuilder(
                    listenable: _controller,
                    builder: (context, _) {
                      return SingleChildScrollView(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18.0,
                          vertical: 8.0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            HoroscopeZodiacGrid(
                              zodiacSigns: _controller.zodiacSigns,
                              selectedSign: _controller.selectedSign,
                              isLoading: _controller.isLoadingSigns,
                              cardTitle: getLabel('card_title'),
                              cardDesc: getLabel('card_desc'),
                              lang: lang,
                              onSelectSign: (sign) {
                                _controller.selectZodiac(
                                  sign,
                                  currentLang: lang,
                                  onScrollRequested: _scrollToResult,
                                );
                              },
                            ),

                            const SizedBox(height: 18),

                            // Horoscope Detail Section
                            Container(
                              key: _resultCardKey,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 380),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                transitionBuilder: (child, animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0.0, 0.05),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  );
                                },
                                child: _controller.isLoadingHoroscope
                                    ? const SkeletonHoroscopeDetailCard(
                                        key: ValueKey('loading'),
                                      )
                                    : _controller.horoscopeError != null ||
                                            _controller.horoscopeData == null
                                        ? Card(
                                            key: const ValueKey('empty'),
                                            elevation: 0,
                                            color: AppColors.primary.withValues(alpha: 0.05),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(16),
                                              side: BorderSide(
                                                color: AppColors.primary.withValues(alpha: 0.20),
                                              ),
                                            ),
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 24.0,
                                                vertical: 36.0,
                                              ),
                                              child: Center(
                                                child: Text(
                                                  getLabel('updating_soon'),
                                                  textAlign: TextAlign.center,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodyLarge
                                                      ?.copyWith(
                                                        color: AppColors.textMuted,
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                ),
                                              ),
                                            ),
                                          )
                                        : HoroscopeDetailCard(
                                            data: _controller.horoscopeData!,
                                            selectedOrder: _controller
                                                    .selectedSign?.order ??
                                                0,
                                            startFormatted:
                                                _controller.formatIsoDate(
                                              _controller.horoscopeData!
                                                  .weekStartDate,
                                            ),
                                            endFormatted:
                                                _controller.formatIsoDate(
                                              _controller
                                                  .horoscopeData!.weekEndDate,
                                            ),
                                            displayTitle:
                                                _controller.displayTitle,
                                            displayPrediction:
                                                _controller.displayPrediction,
                                            displayParihara:
                                                _controller.displayParihara,
                                            isTranslating:
                                                _controller.isTranslating,
                                            currentLang: _controller
                                                .currentTranslatedLang,
                                            pariharaLabel: getLabel('parihara'),
                                            shareBtnLabel:
                                                getLabel('share_btn'),
                                            onLanguageSelected: (newCode) {
                                              context.setLocale(
                                                Locale(newCode),
                                              );
                                              _controller
                                                  .updateTranslation(newCode);
                                            },
                                            onShare: () => _controller
                                                .shareHoroscope(context, lang),
                                          ),
                              ),
                            ),

                            const SizedBox(height: 28),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
