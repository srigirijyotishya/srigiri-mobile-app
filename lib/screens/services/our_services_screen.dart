import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../models/website_content_models.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/google_translate_button.dart';
import '../../widgets/translated_text.dart';
import '../../widgets/service_card.dart';
import '../astrology/chandrodaya_prashna_screen.dart';
import '../astrology/navagraha_questions_screen.dart';
import '../astrology/weekly_horoscope_screen.dart';
import '../history/consultation_history_screen.dart';
import 'service_booking_screen.dart';

// [Chat #19: "1. want same design of card which is in the homescreen our services section in the main service page"]
class OurServicesScreen extends StatefulWidget {
  final bool showBackButton;

  /// Opens this service's details sheet as soon as the list has loaded (tap on a Home card).
  final String? openCardId;

  const OurServicesScreen({
    super.key,
    this.showBackButton = true,
    this.openCardId,
  });

  /// Image / colours of the service card at [index] (same on Home and on this screen).
  static ({String asset, List<Color> gradient, Color mandala}) cardStyle(int index) => (
        asset: _OurServicesScreenState._serviceAssets[index % _OurServicesScreenState._serviceAssets.length],
        gradient: _OurServicesScreenState._serviceGradients[index % _OurServicesScreenState._serviceGradients.length],
        mandala: _OurServicesScreenState._serviceMandalas[index % _OurServicesScreenState._serviceMandalas.length],
      );

  /// "₹500", "From ₹300" (priced options) or null when no fee is shown.
  static String? feeLabel(WebsiteServiceCard service, String lang) {
    final from = {'kn': 'ಇಂದ', 'en': 'From', 'hi': 'से शुरू'}[lang] ?? 'From';
    if (service.hasPricedPoints) {
      final price = _OurServicesScreenState.money(service.startingPrice);
      return lang == 'en' ? '$from ₹$price' : '₹$price $from';
    }
    return service.consultationFeeStatus && service.consultationFee > 0
        ? '₹${_OurServicesScreenState.money(service.consultationFee)}'
        : null;
  }

  @override
  State<OurServicesScreen> createState() => _OurServicesScreenState();
}

class _OurServicesScreenState extends State<OurServicesScreen> {
  WebsiteServicesData? _servicesData;
  bool _isLoading = true;
  bool _hasError = false;

  // [Chat #19: Shared visual pairings matching homescreen service cards]
  static const List<String> _serviceAssets = [
    'assets/images/flower.png',
    'assets/images/glob.png',
    'assets/images/rashi.png',
    'assets/images/book.png',
  ];

  static const List<List<Color>> _serviceGradients = [
    [
      AppColors.serviceChandrodayaGradientStart,
      AppColors.serviceChandrodayaGradientEnd,
    ],
    [
      AppColors.serviceAstrologyGradientStart,
      AppColors.serviceAstrologyGradientEnd,
    ],
    [
      AppColors.serviceRashiGradientStart,
      AppColors.serviceRashiGradientEnd,
    ],
    [
      AppColors.serviceSpiritualGradientStart,
      AppColors.serviceSpiritualGradientEnd,
    ],
  ];

  static const List<Color> _serviceMandalas = [
    AppColors.serviceChandrodayaMandala,
    AppColors.serviceAstrologyMandala,
    AppColors.serviceRashiMandala,
    AppColors.serviceSpiritualMandala,
  ];

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  Future<void> _loadServices() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    final data = await ApiService.getWebsiteServicesData();
    if (!mounted) return;

    setState(() {
      _servicesData = data;
      _isLoading = false;
      _hasError = data == null;
    });
    _openRequestedCard();
  }

  bool _openedRequested = false;

  /// Home → service card: show that service's details sheet right away (once).
  void _openRequestedCard() {
    final id = widget.openCardId;
    final cards = _servicesData?.cards ?? const <WebsiteServiceCard>[];
    if (_openedRequested || id == null) return;
    final index = cards.indexWhere((c) => c.id == id);
    if (index < 0) return;
    _openedRequested = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      var lang = context.locale.languageCode;
      if (!['kn', 'en', 'hi'].contains(lang)) lang = 'kn';
      _openServiceDetailModal(cards[index], index, lang);
    });
  }

  /// Opens step 2: booking summary + the details form configured for this service.
  void _onBookNow(WebsiteServiceCard service, Set<String> selectedPointIds, String lang) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceBookingScreen(
          service: service,
          selectedPointIds: selectedPointIds,
          lang: lang,
        ),
      ),
    );
  }

  static String money(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  // [Chat #19: Bottom sheet modal presenting service details on card tap]
  void _openServiceDetailModal(
    WebsiteServiceCard service,
    int index,
    String lang,
  ) {
    final bookNowLabels = {
      'kn': 'ಈಗಲೇ ಬುಕ್ ಮಾಡಿ (Book Now)',
      'en': 'Book Now',
      'hi': 'अभी बुक करें (Book Now)',
    };
    final chooseLabels = {
      'kn': 'ಆಯ್ಕೆಗಳನ್ನು ಆರಿಸಿ',
      'en': 'Choose options',
      'hi': 'विकल्प चुनें',
    };
    final totalLabels = {'kn': 'ಒಟ್ಟು ಶುಲ್ಕ', 'en': 'Total fee', 'hi': 'कुल शुल्क'};
    final feeLabels = {'kn': 'ಸಮಾಲೋಚನಾ ಶುಲ್ಕ', 'en': 'Consultation Fee', 'hi': 'परामर्श शुल्क'};
    final selectHint = {
      'kn': 'ಮುಂದುವರಿಯಲು ಕನಿಷ್ಠ ಒಂದು ಆಯ್ಕೆಯನ್ನು ಆರಿಸಿ',
      'en': 'Select at least one option to continue',
      'hi': 'आगे बढ़ने के लिए कम से कम एक विकल्प चुनें',
    };
    // Selected paid options; lives as long as this sheet is open
    final selected = <String>{};
    final asset = _serviceAssets[index % _serviceAssets.length];
    final gradient = _serviceGradients[index % _serviceGradients.length];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalCtx) {
        return StatefulBuilder(builder: (context, setSheetState) {
        final total = service.totalFor(selected);
        final needsSelection = service.hasPricedPoints && selected.isEmpty;
        final showAmount = service.hasPricedPoints || service.consultationFeeStatus;
        return DraggableScrollableSheet(
          initialChildSize: 0.68,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (_, scrollController) {
            return Column(
              children: [
                // Handle bar
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                // Modal Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          service.title,
                          style: Theme.of(context).textTheme.displayMedium,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(modalCtx),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: AppColors.background,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),

                // Scrollable Content
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    children: [
                      // Card Banner Preview with 3D Illustration
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: gradient,
                          ),
                        ),
                        child: Row(
                          children: [
                            Image.asset(
                              asset,
                              width: 64,
                              height: 64,
                              fit: BoxFit.contain,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    service.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textPrimary,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Description
                      if (service.description.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text(
                          'About this Service',
                          style: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                        ),
                        const SizedBox(height: 6),
                        TranslatedText(
                          service.description,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.5,
                              ),
                        ),
                      ],

                      // Paid options: devotee picks at least one; total = sum of selected
                      if (service.hasPricedPoints) ...[
                        const SizedBox(height: 20),
                        Text(
                          chooseLabels[lang] ?? chooseLabels['en']!,
                          style: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                        ),
                        const SizedBox(height: 6),
                        ...service.pricedPoints.map(
                          (pt) => CheckboxListTile(
                            value: selected.contains(pt.id),
                            onChanged: (checked) => setSheetState(() {
                              if (checked == true) {
                                selected.add(pt.id);
                              } else {
                                selected.remove(pt.id);
                              }
                            }),
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            activeColor: AppColors.primary,
                            title: TranslatedText(
                              pt.text,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            secondary: Text(
                              '₹${money(pt.price)}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ),
                        ),
                      ],

                      // Key Points (informational, no price)
                      if (service.infoPoints.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text(
                          'Key Highlights',
                          style: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                        ),
                        const SizedBox(height: 8),
                        ...service.infoPoints.map(
                          (pt) => Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 3.0),
                                  child: Icon(
                                    Icons.star_rounded,
                                    size: 16,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TranslatedText(
                                    pt.text,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Fee / total + Book Now (fee moved here from the banner)
                const Divider(height: 1, color: AppColors.border),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (showAmount)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    service.hasPricedPoints
                                        ? (totalLabels[lang] ?? totalLabels['en']!)
                                        : (feeLabels[lang] ?? feeLabels['en']!),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: AppColors.textSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ),
                                Text(
                                  '₹${money(total)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .displayMedium
                                      ?.copyWith(color: AppColors.primaryDark),
                                ),
                              ],
                            ),
                          ),
                        if (needsSelection)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              selectHint[lang] ?? selectHint['en']!,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: AppColors.textMuted),
                            ),
                          ),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: needsSelection
                                ? null
                                : () {
                                    Navigator.pop(modalCtx);
                                    _onBookNow(service, Set<String>.of(selected), lang);
                                  },
                            child: Text(bookNowLabels[lang] ?? 'Book Now'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    String lang = context.locale.languageCode;
    if (!['kn', 'en', 'hi'].contains(lang)) {
      lang = 'kn';
    }

    final retryLabels = {
      'kn': 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ',
      'en': 'Retry',
      'hi': 'पुनः प्रयास करें',
    };

    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth >= 600;
    final isLargeTablet = screenWidth >= 900;
    final serviceCrossAxisCount = isLargeTablet ? 4 : (isTablet ? 3 : 2);
    // Fixed, shorter card height (same as the Home grid), the same on every phone width
    final double cardHeight = isTablet ? 176 : 158;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background Image
          Positioned.fill(
            child: Image.asset(
              'assets/images/navagrahBG.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top Bar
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
                      if (widget.showBackButton)
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: const BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_back_ios_new,
                              size: 20,
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 40),
                      Expanded(
                        child: Text(
                          _servicesData?.title ?? 'our_services'.tr(),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.displayMedium,
                        ),
                      ),
                      Row(
                        children: [
                          const GoogleTranslateButton(),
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
                              decoration: const BoxDecoration(
                                color: AppColors.surface,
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

                Expanded(
                  child: _isLoading
                      ? const SkeletonServicesList()
                      : _hasError || _servicesData == null
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24.0),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Failed to load services. Please try again.',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge,
                                    ),
                                    const SizedBox(height: 14),
                                    ElevatedButton(
                                      onPressed: _loadServices,
                                      child: Text(
                                        retryLabels[lang] ?? 'Retry',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _loadServices,
                              color: AppColors.primary,
                              child: ListView(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16.0,
                                  vertical: 8.0,
                                ),
                                children: [
                                  // Optional Description Banner
                                  if (_servicesData!.description.isNotEmpty) ...[
                                    Card(
                                      child: Padding(
                                        padding: const EdgeInsets.all(16.0),
                                        child: TranslatedText(
                                          _servicesData!.description,
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(
                                                color: AppColors.textSecondary,
                                                height: 1.5,
                                              ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                  ],

                                  // Section 1 Header: Consultations
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4.0,
                                    ),
                                    child: Text(
                                      'Astrological Consultations',
                                      style: Theme.of(context)
                                          .textTheme
                                          .displayMedium
                                          ?.copyWith(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),

                                  // [Chat #19: Grid of ServiceCards matching homescreen design]
                                  GridView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    padding: EdgeInsets.zero,
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: serviceCrossAxisCount,
                                      crossAxisSpacing: 14,
                                      mainAxisSpacing: 14,
                                      mainAxisExtent: cardHeight,
                                    ),
                                    itemCount: _servicesData!.cards.length,
                                    itemBuilder: (context, index) {
                                      final service =
                                          _servicesData!.cards[index];
                                      // Priced by options → "From ₹<cheapest option>"
                                      final feeStr = OurServicesScreen.feeLabel(service, lang);

                                      return ServiceCard(
                                        compact: true,
                                        title: service.title,
                                        subtitle: feeStr,
                                        imageAsset: _serviceAssets[index %
                                            _serviceAssets.length],
                                        gradientColors: _serviceGradients[index %
                                            _serviceGradients.length],
                                        mandalaColor: _serviceMandalas[index %
                                            _serviceMandalas.length],
                                        onTap: () => _openServiceDetailModal(
                                          service,
                                          index,
                                          lang,
                                        ),
                                      );
                                    },
                                  ),

                                  const SizedBox(height: 24),

                                  // Section 2 Header: Interactive Astrological Services
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4.0,
                                    ),
                                    child: Text(
                                      'Astrological Prashna & Tools',
                                      style: Theme.of(context)
                                          .textTheme
                                          .displayMedium
                                          ?.copyWith(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),

                                  // [Chat #19: GridView of interactive service cards]
                                  GridView(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    padding: EdgeInsets.zero,
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: serviceCrossAxisCount,
                                      crossAxisSpacing: 14,
                                      mainAxisSpacing: 14,
                                      mainAxisExtent: cardHeight,
                                    ),
                                    children: [
                                      ServiceCard(
                                        compact: true,
                                        title: "service_chandrodaya".tr(),
                                        imageAsset: 'assets/images/flower.png',
                                        gradientColors: const [
                                          AppColors
                                              .serviceChandrodayaGradientStart,
                                          AppColors
                                              .serviceChandrodayaGradientEnd,
                                        ],
                                        mandalaColor: AppColors
                                            .serviceChandrodayaMandala,
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  const ChandrodayaPrashnaScreen(),
                                            ),
                                          );
                                        },
                                      ),
                                      ServiceCard(
                                        compact: true,
                                        title: "service_astrology".tr(),
                                        imageAsset: 'assets/images/glob.png',
                                        gradientColors: const [
                                          AppColors
                                              .serviceAstrologyGradientStart,
                                          AppColors
                                              .serviceAstrologyGradientEnd,
                                        ],
                                        mandalaColor: AppColors
                                            .serviceAstrologyMandala,
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  const NavagrahaQuestionsScreen(),
                                            ),
                                          );
                                        },
                                      ),
                                      ServiceCard(
                                        compact: true,
                                        title: "service_rashi".tr(),
                                        imageAsset: 'assets/images/rashi.png',
                                        gradientColors: const [
                                          AppColors.serviceRashiGradientStart,
                                          AppColors.serviceRashiGradientEnd,
                                        ],
                                        mandalaColor:
                                            AppColors.serviceRashiMandala,
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  const WeeklyHoroscopeScreen(),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),

                                  SizedBox(height: widget.showBackButton ? 32 : 140),
                                ],
                              ),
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
