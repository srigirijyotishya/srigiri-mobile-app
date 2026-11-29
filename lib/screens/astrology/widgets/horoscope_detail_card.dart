import 'package:flutter/material.dart';
import '../../../models/horoscope_model.dart';
import '../../../widgets/app_button_content.dart';
import '../../../utils/app_colors.dart';

class HoroscopeDetailCard extends StatelessWidget {
  final WeeklyHoroscopeModel data;
  final int selectedOrder;
  final String startFormatted;
  final String endFormatted;
  final String displayTitle;
  final String displayPrediction;
  final String? displayParihara;
  final bool isTranslating;
  final String currentLang;
  final String pariharaLabel;
  final String shareBtnLabel;
  final ValueChanged<String> onLanguageSelected;
  final VoidCallback onShare;

  const HoroscopeDetailCard({
    super.key,
    required this.data,
    required this.selectedOrder,
    required this.startFormatted,
    required this.endFormatted,
    required this.displayTitle,
    required this.displayPrediction,
    required this.displayParihara,
    required this.isTranslating,
    required this.currentLang,
    required this.pariharaLabel,
    required this.shareBtnLabel,
    required this.onLanguageSelected,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.gold, width: 1.8),
        ),
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Sign Header Row
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 52,
                  height: 52,
                  child: Image.asset(
                    'assets/images/rashi_${selectedOrder.clamp(0, 11)}.png',
                    fit: BoxFit.contain,
                    errorBuilder: (ctx, err, stack) => Center(
                      child: Text(
                        data.zodiacIcon,
                        style: Theme.of(context).textTheme.displayMedium,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data.zodiacSignName,
                        style:
                            Theme.of(context).textTheme.displayMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      if (startFormatted.isNotEmpty && endFormatted.isNotEmpty)
                        Text(
                          '$startFormatted - $endFormatted',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Real-Time Language Selector Bar (KN / EN / HI)
            // currently i dont needed, that why i commented, but in feature it may required, so i commented 
            // Container(
            //   padding: const EdgeInsets.all(4),
            //   decoration: BoxDecoration(
            //     color: AppColors.background,
            //     borderRadius: BorderRadius.circular(10),
            //     border: Border.all(color: AppColors.border),
            //   ),
            //   child: Row(
            //     children: [
            //       _buildLangTab(
            //         context: context,
            //         code: 'kn',
            //         label: 'ಕನ್ನಡ',
            //         isSelected: currentLang == 'kn',
            //       ),
            //       _buildLangTab(
            //         context: context,
            //         code: 'en',
            //         label: 'English',
            //         isSelected: currentLang == 'en',
            //       ),
            //       _buildLangTab(
            //         context: context,
            //         code: 'hi',
            //         label: 'हिंदी',
            //         isSelected: currentLang == 'hi',
            //       ),
            //     ],
            //   ),
            // ),

            if (isTranslating) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    currentLang == 'hi'
                        ? 'हिंदी में अनुवाद हो रहा है...'
                        : 'Translating to English...',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ],

            if (displayTitle.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                displayTitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14.0),
              child: Divider(color: AppColors.border, thickness: 1.2),
            ),

            // Main Prediction Text
            Text(
              displayPrediction,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.65,
                  ),
            ),

            // Parihara (Sacred Remedy) Box if available
            if (displayParihara != null && displayParihara!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14.0),
                decoration: BoxDecoration(
                  color: AppColors.serviceRashiBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.serviceRashiIcon,
                    width: 1.2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome,
                          size: 18,
                          color: AppColors.serviceRashiIcon,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            pariharaLabel,
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(
                                  color: AppColors.serviceRashiIcon,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      displayParihara!,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: AppColors.textPrimary,
                            height: 1.5,
                          ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 18),

            // Share Horoscope Button
            ElevatedButton(
              onPressed: onShare,
              child: AppButtonContent(
                icon: const Icon(Icons.share_rounded, size: 18),
                label: Text(shareBtnLabel, textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ignore: unused_element
  Widget _buildLangTab({
    required BuildContext context,
    required String code,
    required String label,
    required bool isSelected,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (!isSelected) {
            onLanguageSelected(code);
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : AppColors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: isSelected ? AppColors.surface : AppColors.textPrimary,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                ),
          ),
        ),
      ),
    );
  }
}
