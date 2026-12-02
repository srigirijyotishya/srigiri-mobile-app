import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/force_update_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_version_checker.dart';

/// Full screen UI displayed when app version does not match backend version.
/// Strictly adheres to strict_styling_rules.md:
/// - Colors only from AppColors
/// - Typography only from Theme.of(context).textTheme
/// - Native theme for ElevatedButton & OutlinedButton
class ForceUpdateScreen extends StatefulWidget {
  final ForceUpdateModel config;

  const ForceUpdateScreen({
    super.key,
    required this.config,
  });

  @override
  State<ForceUpdateScreen> createState() => _ForceUpdateScreenState();
}

class _ForceUpdateScreenState extends State<ForceUpdateScreen> {
  bool _isOpeningUrl = false;
  String? _errorMessage;

  Future<void> _openUpdateUrl() async {
    setState(() {
      _isOpeningUrl = true;
      _errorMessage = null;
    });

    try {
      final uri = Uri.parse(widget.config.updateUrl);
      final canLaunch = await canLaunchUrl(uri);
      if (canLaunch) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Could not open update link. Please visit Google Play Store manually.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isOpeningUrl = false;
        });
      }
    }
  }

  Future<void> _checkAgain() async {
    setState(() {
      _isOpeningUrl = true;
      _errorMessage = null;
    });

    final isStillRequired = await AppVersionChecker.checkIfUpdateStillRequired();
    if (!mounted) return;

    setState(() {
      _isOpeningUrl = false;
    });

    if (!isStillRequired) {
      // Opened as its own page → close it. Shown by AppVersionGate (no page to close) → ask the
      // gate to re-check, which then shows the app again. Popping there would close the app's only page.
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        AppVersionChecker.recheckRequests.value++;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final localeCode = Localizations.localeOf(context).languageCode;

    final title = widget.config.getLocalizedTitle(localeCode);
    final message = widget.config.getLocalizedMessage(localeCode);

    // Localized button and header texts
    final String updateButtonText = localeCode == 'kn'
        ? 'ಅಪ್ಲಿಕೇಶನ್ ನವೀಕರಿಸಿ'
        : (localeCode == 'hi' ? 'ऐप अपडेट करें' : 'Update App Now');

    final String checkAgainText = localeCode == 'kn'
        ? 'ಮತ್ತೆ ಪರಿಶೀಲಿಸಿ'
        : (localeCode == 'hi' ? 'पुನಃ जाँचें' : 'Check Again');

    final String installedLabel = localeCode == 'kn'
        ? 'ಸ್ಥಾಪಿತ ಆವೃತ್ತಿ'
        : (localeCode == 'hi' ? 'स्थापित संस्करण' : 'Installed');

    final String latestLabel = localeCode == 'kn'
        ? 'ಹೊಸ ಆವೃತ್ತಿ'
        : (localeCode == 'hi' ? 'नवीनतम संस्करण' : 'Available');

    return PopScope(
      canPop: !widget.config.isForceUpdate,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // App Sacred Emblem / Logo
                  Container(
                    width: 110,
                    height: 110,
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.border,
                          blurRadius: 16,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(12),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/logo/logo.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => const Icon(
                          Icons.system_update_rounded,
                          size: 54,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Update Title
                  Text(
                    title,
                    style: textTheme.displayMedium,
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 12),

                  // Update Message
                  Text(
                    message,
                    style: textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 24),

                  // Version Comparison Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              Text(
                                installedLabel,
                                style: textTheme.bodySmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'v${AppVersionChecker.currentAppVersion}',
                                style: textTheme.bodyMedium,
                              ),
                            ],
                          ),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: AppColors.primary,
                            size: 24,
                          ),
                          Column(
                            children: [
                              Text(
                                latestLabel,
                                style: textTheme.bodySmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'v${widget.config.currentVersion}',
                                style: textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _errorMessage!,
                      style: textTheme.bodySmall?.copyWith(color: AppColors.favorite),
                      textAlign: TextAlign.center,
                    ),
                  ],

                  const SizedBox(height: 32),

                  // Primary Update Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _isOpeningUrl ? null : _openUpdateUrl,
                      icon: _isOpeningUrl
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.surface,
                              ),
                            )
                          : const Icon(Icons.download_rounded, color: AppColors.surface),
                      label: Text(
                        updateButtonText,
                        style: textTheme.labelLarge,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Check Again secondary button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _isOpeningUrl ? null : _checkAgain,
                      icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
                      label: Text(
                        checkAgainText,
                        style: textTheme.bodyMedium,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
