import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:easy_localization/easy_localization.dart';
import '../../models/website_content_models.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/google_translate_button.dart';
import '../../widgets/translated_text.dart';
import '../../widgets/app_button_content.dart';
import '../../widgets/mandala_card.dart';
import '../history/consultation_history_screen.dart';

class AboutUsScreen extends StatefulWidget {
  final bool showBackButton;

  const AboutUsScreen({
    super.key,
    this.showBackButton = true,
  });

  @override
  State<AboutUsScreen> createState() => _AboutUsScreenState();
}

class _AboutUsScreenState extends State<AboutUsScreen> {
  AboutUsData? _aboutData;
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadAboutUs();
  }

  Future<void> _loadAboutUs() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    final data = await ApiService.getAboutUsData();
    if (!mounted) return;

    setState(() {
      _aboutData = data;
      _isLoading = false;
      _hasError = data == null;
    });
  }

  static const _cardIcons = [
    Icons.auto_awesome_rounded,
    Icons.spa_rounded,
    Icons.brightness_7_rounded,
    Icons.local_florist_rounded,
    Icons.self_improvement_rounded,
    Icons.temple_hindu_rounded,
  ];

  /// Section heading: title with a gold ornament underneath.
  Widget _sectionHeading(BuildContext context, String title) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(children: [
          TranslatedText(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.displayMedium?.copyWith(color: AppColors.accent, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const SizedBox(width: 180, child: OrnamentDivider()),
        ]),
      );

  /// Milestones / specialties / values / mission: description on a cream mandala card, then each
  /// item as a colourful card in the "Our Services" palettes (cycled).
  Widget _buildSectionGroup(BuildContext context, AboutSectionGroup group, int groupIndex) {
    if (!group.status) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 26.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (group.title.isNotEmpty) _sectionHeading(context, group.title),
          if (group.description.isNotEmpty) ...[
            MandalaCard(
              palette: CardPalette.cream,
              mandalaOpacity: 0.22,
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
              padding: const EdgeInsets.all(18),
              child: TranslatedText(
                group.description,
                textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(color: AppColors.textPrimary, height: 1.55),
              ),
            ),
            const SizedBox(height: 12),
          ],
          for (var i = 0; i < group.cards.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Builder(builder: (context) {
                final card = group.cards[i];
                final palette = CardPalette.cycle[(groupIndex + i) % CardPalette.cycle.length];
                return MandalaCard(
                  palette: palette,
                  mandalaSize: 150,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconBadge(_cardIcons[(groupIndex + i) % _cardIcons.length], color: palette.mandala, size: 46),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TranslatedText(
                              card.title,
                              style: text.bodyLarge?.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                            ),
                            if (card.description.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              TranslatedText(
                                card.description,
                                style: text.bodySmall?.copyWith(color: AppColors.textPrimary.withValues(alpha: 0.8), height: 1.5),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
        ],
      ),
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
      'en': 'Try Again',
      'hi': 'पुनः प्रयास करें',
    };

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
                        child: TranslatedText(
                          _aboutData?.title ?? 'ಶ್ರೀ ಗಿರಿ ವೈದಿಕ ಜ್ಯೋತಿಷ್ಯ',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.displayMedium,
                        ),
                      ),
                      const GoogleTranslateButton(),
                      const SizedBox(width: 8),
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
                ),

                Expanded(
                  child: _isLoading
                      ? const SkeletonAboutUs()
                      : _hasError || _aboutData == null
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24.0),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Failed to load About Us content.',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge,
                                    ),
                                    const SizedBox(height: 14),
                                    ElevatedButton(
                                      onPressed: _loadAboutUs,
                                      child: AppButtonContent.textOnly(
                                        label: Text(
                                          retryLabels[lang] ?? 'Try Again',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _loadAboutUs,
                              color: AppColors.primary,
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 720),
                                  child: ListView(
                                    // Keep every section built so heights never change while scrolling back up
                                    scrollCacheExtent: const ScrollCacheExtent.pixels(4000),
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18.0,
                                      vertical: 8.0,
                                    ),
                                children: [
                                  // Main Intro Card
                                  if (_aboutData!
                                      .smallDescription.isNotEmpty) ...[
                                    MandalaCard(
                                      palette: CardPalette.panchanga,
                                      gradientBegin: Alignment.topLeft,
                                      gradientEnd: Alignment.bottomRight,
                                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                                      child: Column(children: [
                                        const Icon(Icons.format_quote_rounded, size: 34, color: AppColors.panchangaMandala),
                                        TranslatedText(
                                          _aboutData!.smallDescription,
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                                color: AppColors.textPrimary,
                                                height: 1.6,
                                                fontWeight: FontWeight.w500,
                                              ),
                                        ),
                                      ]),
                                    ),
                                    const SizedBox(height: 20),
                                  ],

                                  // Section One: Founder / Guruji Profile & Photo
                                  if (_aboutData!.sectionOne != null &&
                                      _aboutData!.sectionOne!.status) ...[
                                    MandalaCard(
                                        palette: CardPalette.cream,
                                        mandalaSize: 240,
                                        mandalaOpacity: 0.18,
                                        border: Border.all(color: AppColors.gold, width: 1.5),
                                        padding: const EdgeInsets.all(18.0),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            if (_aboutData!.sectionOne!
                                                .imageUrl.isNotEmpty) ...[
                                              Center(
                                                child: Container(
                                                  constraints: const BoxConstraints(
                                                    maxWidth: 280,
                                                    maxHeight: 280,
                                                  ),
                                                  // Gold gradient frame around the photo
                                                  padding: const EdgeInsets.all(4),
                                                  decoration: BoxDecoration(
                                                    borderRadius: BorderRadius.circular(22),
                                                    gradient: const LinearGradient(
                                                      begin: Alignment.topLeft,
                                                      end: Alignment.bottomRight,
                                                      colors: [AppColors.gold, AppColors.panchangaGradientMid, AppColors.gold],
                                                    ),
                                                    boxShadow: [
                                                      BoxShadow(color: AppColors.gold.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6)),
                                                    ],
                                                  ),
                                                  child: AspectRatio(
                                                    aspectRatio: 1.0,
                                                    child: ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(18),
                                                      child: Image.network(
                                                        _aboutData!
                                                            .sectionOne!.imageUrl,
                                                        fit: BoxFit.cover,
                                                        errorBuilder:
                                                            (ctx, err, st) =>
                                                                const SizedBox.shrink(),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 16),
                                            ],
                                            TranslatedText(
                                              _aboutData!.sectionOne!.title,
                                              textAlign: TextAlign.center,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .displayMedium
                                                  ?.copyWith(
                                                    color: AppColors.accent,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                            ),
                                            const Padding(
                                              padding: EdgeInsets.symmetric(
                                                vertical: 12.0,
                                                horizontal: 30,
                                              ),
                                              child: OrnamentDivider(),
                                            ),
                                            TranslatedText(
                                              _aboutData!
                                                  .sectionOne!.description,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyLarge
                                                  ?.copyWith(
                                                    color:
                                                        AppColors.textPrimary,
                                                    height: 1.6,
                                                  ),
                                            ),
                                          ],
                                        ),
                                    ),
                                    const SizedBox(height: 26),
                                  ],

                                  // Section Two: Milestones
                                  if (_aboutData!.sectionTwo != null)
                                    _buildSectionGroup(
                                      context,
                                      _aboutData!.sectionTwo!,
                                      1,
                                    ),

                                  // Section Three: Specialties
                                  if (_aboutData!.sectionThree != null)
                                    _buildSectionGroup(
                                      context,
                                      _aboutData!.sectionThree!,
                                      2,
                                    ),

                                  // Section Four: Core Values (matches about-section.tsx)
                                  if (_aboutData!.sectionFour != null)
                                    _buildSectionGroup(
                                      context,
                                      _aboutData!.sectionFour!,
                                      3,
                                    ),

                                  // Section Five: Our Mission
                                  if (_aboutData!.sectionFive != null)
                                    _buildSectionGroup(
                                      context,
                                      _aboutData!.sectionFive!,
                                      4,
                                    ),

                                  SizedBox(height: widget.showBackButton ? 20 : 140),
                                ],
                              ),
                            ),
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
