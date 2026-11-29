import 'package:flutter/material.dart';
import '../../../models/horoscope_model.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/skeleton_loader.dart';

class HoroscopeZodiacGrid extends StatelessWidget {
  final List<ZodiacSignModel> zodiacSigns;
  final ZodiacSignModel? selectedSign;
  final bool isLoading;
  final String cardTitle;
  final String cardDesc;
  final String lang;
  final ValueChanged<ZodiacSignModel> onSelectSign;

  const HoroscopeZodiacGrid({
    super.key,
    required this.zodiacSigns,
    required this.selectedSign,
    required this.isLoading,
    required this.cardTitle,
    required this.cardDesc,
    required this.lang,
    required this.onSelectSign,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        // color: AppColors.textPrimary.withValues(alpha: 0.05),
        // borderRadius: BorderRadius.circular(22),
        // border: Border.all(
        //   color: AppColors.gold.withValues(alpha: 0.4),
        //   width: 1.4,
        // ),
      ),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Text(
            cardTitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.displayMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            cardDesc,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          if (isLoading)
            const SkeletonHoroscopeGrid()
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: zodiacSigns.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.96,
              ),
              itemBuilder: (context, index) {
                final sign = zodiacSigns[index];
                final isSelected = selectedSign?.id == sign.id;

                return GestureDetector(
                  onTap: () => onSelectSign(sign),
                  child: AnimatedScale(
                    scale: isSelected ? 1.05 : 1.0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary.withValues(alpha: 0.24)
                            : AppColors.surface.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.gold
                              : AppColors.border.withValues(alpha: 0.55),
                          width: isSelected ? 2.0 : 1.0,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: AppColors.gold.withValues(alpha: 0.4),
                                  blurRadius: 10,
                                  spreadRadius: 1,
                                ),
                              ]
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Image.asset(
                              sign.assetImagePath,
                              fit: BoxFit.contain,
                              errorBuilder: (ctx, err, stack) => Center(
                                child: Text(
                                  sign.zodiacIcon,
                                  style: Theme.of(context)
                                      .textTheme
                                      .displayMedium,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            sign.getShortName(lang),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: isSelected
                                          ? AppColors.gold
                                          : AppColors.textPrimary,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.w600,
                                    ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
