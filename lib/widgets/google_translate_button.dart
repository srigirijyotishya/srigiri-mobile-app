import 'package:flutter/material.dart';
import '../services/translation_service.dart';
import '../utils/app_colors.dart';

/// Reusable Google Translate Header & Action Button
/// Features the official Google Translate PNG asset, current language indicator,
/// and instant language switching that persists across the session.
class GoogleTranslateButton extends StatelessWidget {
  final ValueChanged<String>? onLanguageChanged;
  final bool compact;

  const GoogleTranslateButton({
    super.key,
    this.onLanguageChanged,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: TranslationService.activeLanguageNotifier,
      builder: (context, currentLang, _) {
        final currentMeta = TranslationService.supportedLanguages.firstWhere(
          (l) => l['code'] == currentLang,
          orElse: () => TranslationService.supportedLanguages.first,
        );

        return PopupMenuButton<String>(
          tooltip: 'Google Translate',
          initialValue: currentLang,
          color: AppColors.surface,
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(
              color: AppColors.gold,
              width: 1.4,
            ),
          ),
          onSelected: (String newCode) async {
            if (newCode != currentLang) {
              await TranslationService.setLanguage(newCode, context: context);
              onLanguageChanged?.call(newCode);
            }
          },
          itemBuilder: (context) {
            return TranslationService.supportedLanguages.map((langItem) {
              final isSelected = langItem['code'] == currentLang;
              return PopupMenuItem<String>(
                value: langItem['code'],
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary.withValues(alpha: 0.18)
                            : AppColors.surface,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? AppColors.gold : AppColors.border,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        langItem['badge'] ?? '',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isSelected
                                  ? AppColors.primaryDark
                                  : AppColors.textSecondary,
                            ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            langItem['name'] ?? '',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? AppColors.primaryDark
                                      : AppColors.textPrimary,
                                ),
                          ),
                          Text(
                            langItem['label'] ?? '',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppColors.textMuted,
                                      fontSize: 11,
                                    ),
                          ),
                        ],
                      ),
                    ),
                    if (isSelected)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.primary,
                        size: 18,
                      ),
                  ],
                ),
              );
            }).toList();
          },
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 12,
              vertical: compact ? 6 : 7,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.gold,
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.25),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Google Translate Image Asset
                Image.asset(
                  'assets/images/google.png',
                  width: 20,
                  height: 20,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 6),
                Container(
                  width: 1,
                  height: 14,
                  color: AppColors.border,
                ),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(top: 3.5),
                  child: Text(
                    currentMeta['badge'] ?? 'KN',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                          letterSpacing: 0.5,
                          height: 1.0,
                        ),
                  ),
                ),
                const SizedBox(width: 2),
                const Padding(
                  padding: EdgeInsets.only(top: 1.0),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
