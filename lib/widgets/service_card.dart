import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

// [Chat #16: redesign our services - center elements, enlarge image, text & icon, enhance mandala visibility & config]
enum ServiceIconType {
  crystalBall,
  lotus,
  rashiWheel,
  sacredBook,
}

/// ============================================================================
/// [Chat #16: Mandala Watermark Easy Configuration]
/// You can easily customize the mandala's size, opacity, and position right here!
/// - defaultMandalaSize: Increase or decrease the size (width & height in px).
/// - defaultMandalaOpacity: 0.0 (invisible) to 1.0 (fully solid). 0.48 is clear & subtle.
/// - defaultMandalaOffsetLeft: Negative shifts it towards the left corner edge.
/// - defaultMandalaOffsetBottom: Negative shifts it towards the bottom corner edge.
/// ============================================================================
class ServiceCardConfig {
  static const double defaultMandalaSize = 185.0;
  static const double defaultMandalaOpacity = 0.48;
  static const double defaultMandalaOffsetLeft = -35.0;
  static const double defaultMandalaOffsetBottom = -35.0;
}

// [Chat #19: "1. want same design of card which is in the homescreen our services section in the main service page"]
class ServiceCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? imageAsset;
  final ServiceIconType? iconType;
  final IconData? icon;
  final List<Color>? gradientColors;
  final Color? bgColor;
  final Color? mandalaColor;
  final Color? iconColor;
  final Color? glowColor;
  final VoidCallback? onTap;

  // Optional overrides for mandala customization per card
  final double? mandalaSize;
  final double? mandalaOpacity;
  final double? mandalaOffsetLeft;
  final double? mandalaOffsetBottom;

  final double? width;
  final EdgeInsetsGeometry? margin;

  /// Shorter card: smaller picture, arrow button and padding (Home grid).
  final bool compact;

  const ServiceCard({
    super.key,
    required this.title,
    this.subtitle,
    this.imageAsset,
    this.iconType,
    this.icon,
    this.gradientColors,
    this.bgColor,
    this.mandalaColor,
    this.iconColor,
    this.glowColor,
    this.onTap,
    this.mandalaSize,
    this.mandalaOpacity,
    this.mandalaOffsetLeft,
    this.mandalaOffsetBottom,
    this.width,
    this.margin,
    this.compact = false,
  });

  /// Map legacy enum icon types to the 3D asset illustrations
  static String? mapIconTypeToAsset(ServiceIconType? type) {
    if (type == null) return null;
    switch (type) {
      case ServiceIconType.lotus:
        return 'assets/images/flower.png';
      case ServiceIconType.crystalBall:
        return 'assets/images/glob.png';
      case ServiceIconType.rashiWheel:
        return 'assets/images/rashi.png';
      case ServiceIconType.sacredBook:
        return 'assets/images/book.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolvedAsset = imageAsset ?? mapIconTypeToAsset(iconType);

    // Default gradient colors or fallback to bgColor
    final colors = gradientColors ??
        (bgColor != null
            ? [bgColor!, bgColor!]
            : const [
                AppColors.serviceAstrologyGradientStart,
                AppColors.serviceAstrologyGradientEnd,
              ]);

    final isTablet = MediaQuery.of(context).size.width >= 600;
    final double assetSize = compact ? (isTablet ? 60.0 : 50.0) : (isTablet ? 72.0 : 64.0);
    final double buttonSize = compact ? (isTablet ? 32.0 : 28.0) : (isTablet ? 38.0 : 34.0);
    final double buttonIconSize = compact ? (isTablet ? 16.0 : 15.0) : (isTablet ? 19.0 : 17.0);

    // Resolve mandala watermark color & customizable attributes
    final resolvedMandalaColor =
        mandalaColor ?? iconColor ?? AppColors.primaryDark;
    final resolvedMandalaSize =
        mandalaSize ?? (isTablet ? 220.0 : ServiceCardConfig.defaultMandalaSize);
    final resolvedMandalaOpacity =
        mandalaOpacity ?? ServiceCardConfig.defaultMandalaOpacity;
    final resolvedMandalaOffsetLeft =
        mandalaOffsetLeft ?? ServiceCardConfig.defaultMandalaOffsetLeft;
    final resolvedMandalaOffsetBottom =
        mandalaOffsetBottom ?? ServiceCardConfig.defaultMandalaOffsetBottom;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        margin: margin ?? EdgeInsets.zero,
        // [Chat #16: rounded card with subtle gradient & shadow]
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.textPrimary.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 1. Bottom-Left Mandala Watermark (Large & Vividly Visible)
            Positioned(
              left: resolvedMandalaOffsetLeft,
              bottom: resolvedMandalaOffsetBottom,
              child: IgnorePointer(
                child: Image.asset(
                  'assets/images/mandal.png',
                  width: resolvedMandalaSize,
                  height: resolvedMandalaSize,
                  color: resolvedMandalaColor.withValues(
                    alpha: resolvedMandalaOpacity,
                  ),
                  colorBlendMode: BlendMode.srcIn,
                  fit: BoxFit.contain,
                ),
              ),
            ),

            // 2. Card Content (Positioned.fill ensures 100% true horizontal & vertical centering)
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: compact ? 8 : 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Top 3D Asset Illustration
                    if (resolvedAsset != null)
                      Image.asset(
                        resolvedAsset,
                        width: assetSize,
                        height: assetSize,
                        fit: BoxFit.contain,
                      )
                    else if (icon != null)
                      Icon(
                        icon,
                        color: resolvedMandalaColor,
                        size: assetSize * 0.75,
                      ),

                    // Service Title & optional Subtitle Badge (Centered)
                    SizedBox(
                      width: double.infinity,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  height: 1.25,
                                ),
                          ),
                          if (subtitle != null && subtitle!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: AppColors.primary.withValues(alpha: 0.3),
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                subtitle!,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppColors.primaryDark,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Bottom Circular Arrow Button
                    Container(
                      width: buttonSize,
                      height: buttonSize,
                      decoration: BoxDecoration(
                        color: AppColors.serviceCardButtonBg,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.serviceCardButtonBorder,
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.textPrimary.withValues(alpha: 0.08),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: buttonIconSize,
                          color: AppColors.serviceCardButtonIcon,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-width variant of [ServiceCard] (same gradient, mandala watermark and arrow button) for a
/// featured service shown above the grid — e.g. Navagraha Chintamani.
class WideServiceCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? imageAsset;
  final IconData? icon;
  final List<Color> gradientColors;
  final Color mandalaColor;
  final VoidCallback? onTap;

  const WideServiceCard({
    super.key,
    required this.title,
    this.subtitle,
    this.imageAsset,
    this.icon,
    required this.gradientColors,
    required this.mandalaColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isTablet = MediaQuery.of(context).size.width >= 600;
    final double badge = isTablet ? 72 : 62;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: gradientColors),
          boxShadow: [BoxShadow(color: AppColors.textPrimary.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          // Mandala watermark in the bottom-left corner, as on the grid service cards
          Positioned(
            left: ServiceCardConfig.defaultMandalaOffsetLeft,
            bottom: ServiceCardConfig.defaultMandalaOffsetBottom - 40,
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/mandal.png',
                width: ServiceCardConfig.defaultMandalaSize,
                height: ServiceCardConfig.defaultMandalaSize,
                color: mandalaColor.withValues(alpha: ServiceCardConfig.defaultMandalaOpacity),
                colorBlendMode: BlendMode.srcIn,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
            child: Row(children: [
              if (imageAsset != null)
                Image.asset(imageAsset!, width: badge, height: badge, fit: BoxFit.contain)
              else
                Container(
                  width: badge,
                  height: badge,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(colors: [AppColors.gold, AppColors.primary]),
                    boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 12)],
                  ),
                  child: Icon(icon ?? Icons.wb_sunny, color: AppColors.surface, size: badge * 0.55),
                ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary, height: 1.25),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ]),
              ),
              const SizedBox(width: 10),
              Container(
                width: isTablet ? 38 : 34,
                height: isTablet ? 38 : 34,
                decoration: BoxDecoration(
                  color: AppColors.serviceCardButtonBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.serviceCardButtonBorder, width: 1.2),
                ),
                child: Icon(Icons.arrow_forward_rounded, size: isTablet ? 19 : 17, color: AppColors.serviceCardButtonIcon),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
