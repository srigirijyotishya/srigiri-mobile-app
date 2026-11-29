import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../utils/app_colors.dart';
import '../../widgets/google_translate_button.dart';

/// Full-screen, non-dismissible maintenance screen shown when the app is undergoing
/// updates or improvements. Strictly prevents access to any other page in the app.
/// Adheres strictly to strict_styling_rules.md:
/// - Colors only from AppColors
/// - Typography from Theme.of(context).textTheme
/// - Native theme for ElevatedButton & OutlinedButton
class MaintenanceScreen extends StatefulWidget {
  final VoidCallback? onCheckStatus;

  const MaintenanceScreen({super.key, this.onCheckStatus});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen>
    with SingleTickerProviderStateMixin {
  bool _isChecking = false;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.94, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _handleCheckStatus() async {
    setState(() => _isChecking = true);

    // Call optional callback (e.g. to re-check API or reload)
    widget.onCheckStatus?.call();

    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;

    setState(() => _isChecking = false);

    final lang = context.locale.languageCode;
    final message = lang == 'kn'
        ? 'ಸುಧಾರಣಾ ಕಾರ್ಯ ಇನ್ನೂ ಪ್ರಗತಿಯಲ್ಲಿದೆ. ದಯವಿಟ್ಟು ಶೀಘ್ರದಲ್ಲೇ ಮತ್ತೆ ಪರಿಶೀಲಿಸಿ.'
        : (lang == 'hi'
            ? 'सुधार कार्य अभी भी जारी है। कृपया कुछ समय बाद पुनः जाँचें।'
            : 'Maintenance is still in progress. We will be back online shortly!');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.primaryDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        content: Text(
          message,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.surface,
                fontWeight: FontWeight.bold,
              ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth >= 600;
    final lang = context.locale.languageCode;

    // Multilingual texts
    final statusBadge = lang == 'kn'
        ? 'ತಾತ್ಕಾಲಿಕ ನಿರ್ವಹಣೆ'
        : (lang == 'hi' ? 'अस्थायी रखरखाव' : 'Under Maintenance');

    final mainTitle = lang == 'kn'
        ? 'ಸುಧಾರಣಾ ಕಾರ್ಯ ಪ್ರಗತಿಯಲ್ಲಿದೆ'
        : (lang == 'hi'
            ? 'हम सुधार कार्य कर रहे हैं'
            : "We're Working On Improvements");

    final highlightPill = lang == 'kn'
        ? 'ಶೀಘ್ರದಲ್ಲೇ ಲಭ್ಯವಾಗಲಿದ್ದೇವೆ!'
        : (lang == 'hi' ? 'हम जल्द ही वापस आएंगे!' : 'We will be on soon!');

    final description = lang == 'kn'
        ? 'ಶ್ರೀಗಿರಿ ಜ್ಯೋತಿಷ್ಯ ಅಪ್ಲಿಕೇಶನ್‌ನಲ್ಲಿ ಕೆಲವು ತಾಂತ್ರಿಕ ಹಾಗೂ ಆಧ್ಯಾತ್ಮಿಕ ಸೇವಾ ಸುಧಾರಣೆಗಳು ನಡೆಯುತ್ತಿವೆ. ಶೀಘ್ರದಲ್ಲೇ ನಿಮ್ಮ ಸೇವೆಗೆ ನಾವು ಸಿದ್ಧರಾಗಲಿದ್ದೇವೆ. ನಿಮ್ಮ ತಾಳ್ಮೆ ಮತ್ತು ಸಹಕಾರಕ್ಕೆ ಧನ್ಯವಾದಗಳು.'
        : (lang == 'hi'
            ? 'श्रीगिरि ज्योतिष ऐप में कुछ तकनीकी एवं सेवा सुधार कार्य चल रहे हैं। हम बहुत जल्द आपकी सेवा में पुनः उपस्थित होंगे। आपके धैर्य और सहयोग के लिए धन्यवाद।'
            : 'Dear Devotee, we are currently upgrading our technical systems and divine consultations to serve you with an improved, seamless astrological experience. Shrigiri Jyotishya will be back online very soon.');

    final checkButtonText = lang == 'kn'
        ? 'ಸ್ಥಿತಿ ಪರಿಶೀಲಿಸಿ'
        : (lang == 'hi' ? 'स्थिति जांचें' : 'Check Status');

    return PopScope(
      canPop: false, // Strictly non-dismissible: no exit or navigation allowed
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            // 1. Sacred Mandala Wallpaper Background
            Positioned.fill(
              child: Image.asset(
                'assets/images/navagrahBG.png',
                fit: BoxFit.cover,
              ),
            ),

            // 2. Safe Area Content
            SafeArea(
              child: Column(
                children: [
                  // Top Navigation Bar with Language Switcher
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20.0,
                      vertical: 12.0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Divine Temple / Lotus Symbol
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.gold.withValues(alpha: 0.6),
                              width: 1.2,
                            ),
                          ),
                          child: const Icon(
                            Icons.spa_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),

                        // Language Switcher
                        const GoogleTranslateButton(),
                      ],
                    ),
                  ),

                  // Main Scrollable Center Content
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isTablet ? 560 : 440,
                        ),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24.0,
                            vertical: 8.0,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Temple Logo
                              Image.asset(
                                'assets/logo/logo.png',
                                width: isTablet ? 120 : 100,
                                height: isTablet ? 120 : 100,
                                fit: BoxFit.contain,
                              ),
                              const SizedBox(height: 6),

                              // Sacred Subtitle
                              Text(
                                'app_subtitle'.tr(),
                                textAlign: TextAlign.center,
                                style: textTheme.bodySmall?.copyWith(
                                  letterSpacing: 2.0,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 22),

                              // Pulsing Golden Maintenance Badge
                              ScaleTransition(
                                scale: _pulseAnimation,
                                child: Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.gold,
                                      width: 2.2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.22),
                                        blurRadius: 24,
                                        spreadRadius: 4,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.hourglass_top_rounded,
                                    size: 48,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Status Pill
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.serviceAstrologyBg,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: AppColors.gold,
                                    width: 1.2,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.construction_rounded,
                                      size: 15,
                                      color: AppColors.primaryDark,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      statusBadge,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.primaryDark,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Main Title
                              Text(
                                mainTitle,
                                textAlign: TextAlign.center,
                                style: textTheme.displayLarge?.copyWith(
                                  fontSize: isTablet ? 25 : 21,
                                  height: 1.25,
                                ),
                              ),
                              const SizedBox(height: 10),

                              // Highlight Pill ("We will be on soon!")
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      AppColors.primary,
                                      AppColors.primaryDark,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.3),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  highlightPill,
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyLarge?.copyWith(
                                    color: AppColors.surface,
                                    fontWeight: FontWeight.bold,
                                    fontSize: isTablet ? 16 : 14,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),

                              // Explanatory Card
                              Card(
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Column(
                                    children: [
                                      Text(
                                        description,
                                        textAlign: TextAlign.center,
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: AppColors.textSecondary,
                                          height: 1.55,
                                          fontSize: isTablet ? 15 : 13,
                                        ),
                                      ),
                                      const Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical: 12.0,
                                        ),
                                        child: Divider(
                                          color: AppColors.border,
                                        ),
                                      ),

                                      // 3 Trust & Coming Soon Badges
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceAround,
                                        children: [
                                          _buildBadgeItem(
                                            context,
                                            Icons.auto_awesome,
                                            lang == 'kn'
                                                ? 'ನಿಖರ ಜ್ಯೋತಿಷ್ಯ'
                                                : (lang == 'hi'
                                                    ? 'सटीक ज्योतिष'
                                                    : 'Vedic Wisdom'),
                                          ),
                                          _buildBadgeItem(
                                            context,
                                            Icons.security_rounded,
                                            lang == 'kn'
                                                ? 'ಸುರಕ್ಷಿತ'
                                                : (lang == 'hi'
                                                    ? 'सुरक्षित'
                                                    : 'High Security'),
                                          ),
                                          _buildBadgeItem(
                                            context,
                                            Icons.bolt_rounded,
                                            lang == 'kn'
                                                ? 'ವೇಗದ ಸೇವೆ'
                                                : (lang == 'hi'
                                                    ? 'तेज सेवा'
                                                    : 'Fast Response'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Check Status Action Button
                              SizedBox(
                                width: double.infinity,
                                height: isTablet ? 54 : 48,
                                child: ElevatedButton(
                                  onPressed:
                                      _isChecking ? null : _handleCheckStatus,
                                  child: _isChecking
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            color: AppColors.surface,
                                            strokeWidth: 2.5,
                                          ),
                                        )
                                      : Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const Icon(
                                              Icons.refresh_rounded,
                                              size: 20,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              checkButtonText,
                                              style: textTheme.labelLarge,
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                              const SizedBox(height: 32),

                              // Sri Sailam Location Footer
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 24,
                                    height: 1,
                                    color: AppColors.textMuted,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'location'.tr(),
                                    style: textTheme.bodySmall?.copyWith(
                                      letterSpacing: 2.5,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    width: 24,
                                    height: 1,
                                    color: AppColors.textMuted,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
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
      ),
    );
  }

  Widget _buildBadgeItem(BuildContext context, IconData icon, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
        ),
      ],
    );
  }
}
