import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import 'service_card.dart';

/// Colour sets shared by the "Our Services" cards, reused across the app for a consistent look.
class CardPalette {
  final List<Color> colors;
  final Color mandala;
  const CardPalette(this.colors, this.mandala);

  static const astrology = CardPalette(
      [AppColors.serviceAstrologyGradientStart, AppColors.serviceAstrologyGradientEnd], AppColors.serviceAstrologyMandala);
  static const chandrodaya = CardPalette(
      [AppColors.serviceChandrodayaGradientStart, AppColors.serviceChandrodayaGradientEnd], AppColors.serviceChandrodayaMandala);
  static const rashi =
      CardPalette([AppColors.serviceRashiGradientStart, AppColors.serviceRashiGradientEnd], AppColors.serviceRashiMandala);
  static const spiritual = CardPalette(
      [AppColors.serviceSpiritualGradientStart, AppColors.serviceSpiritualGradientEnd], AppColors.serviceSpiritualMandala);
  static const navagraha = CardPalette(
      [AppColors.serviceNavagrahaGradientStart, AppColors.serviceNavagrahaGradientEnd], AppColors.serviceNavagrahaMandala);
  static const panchanga = CardPalette(
      [AppColors.panchangaGradientStart, AppColors.panchangaGradientMid, AppColors.panchangaGradientEnd], AppColors.panchangaMandala);

  /// Soft cream card (white-ish) with a gold mandala — for long reading content.
  static const cream = CardPalette([Color(0xFFFFFCF6), Color(0xFFFFF1DA)], AppColors.gold);

  static const cycle = [astrology, chandrodaya, rashi, spiritual, navagraha];
}

/// A rounded gradient card with the mandala watermark in the bottom-left corner — the same
/// treatment as [ServiceCard], for any content.
class MandalaCard extends StatelessWidget {
  final Widget child;
  final CardPalette palette;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double? mandalaSize;
  final double? mandalaOpacity;
  final Border? border;
  final VoidCallback? onTap;
  final Alignment gradientBegin;
  final Alignment gradientEnd;

  const MandalaCard({
    super.key,
    required this.child,
    this.palette = CardPalette.astrology,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
    this.mandalaSize,
    this.mandalaOpacity,
    this.border,
    this.onTap,
    this.gradientBegin = Alignment.topCenter,
    this.gradientEnd = Alignment.bottomCenter,
  });

  @override
  Widget build(BuildContext context) {
    final size = mandalaSize ?? ServiceCardConfig.defaultMandalaSize;
    final card = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(begin: gradientBegin, end: gradientEnd, colors: palette.colors),
        border: border,
        boxShadow: [BoxShadow(color: AppColors.textPrimary.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        Positioned(
          left: ServiceCardConfig.defaultMandalaOffsetLeft,
          bottom: ServiceCardConfig.defaultMandalaOffsetBottom,
          child: IgnorePointer(
            child: Image.asset(
              'assets/images/mandal.png',
              width: size,
              height: size,
              color: palette.mandala.withValues(alpha: mandalaOpacity ?? ServiceCardConfig.defaultMandalaOpacity),
              colorBlendMode: BlendMode.srcIn,
              fit: BoxFit.contain,
            ),
          ),
        ),
        Padding(padding: padding, child: child),
      ]),
    );
    return onTap == null ? card : GestureDetector(onTap: onTap, child: card);
  }
}

/// Small coloured circle with an icon, used as a section/tile leading badge.
class IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const IconBadge(this.icon, {super.key, required this.color, this.size = 40});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surface.withValues(alpha: 0.9),
          border: Border.all(color: color.withValues(alpha: 0.35)),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.18), blurRadius: 6)],
        ),
        child: Icon(icon, color: color, size: size * 0.55),
      );
}

/// "── ✦ ──" ornamental divider in gold.
class OrnamentDivider extends StatelessWidget {
  final Color color;
  const OrnamentDivider({super.key, this.color = AppColors.gold});

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Container(height: 1.2, decoration: BoxDecoration(gradient: LinearGradient(colors: [color.withValues(alpha: 0), color])))),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.auto_awesome, size: 14, color: color)),
        Expanded(child: Container(height: 1.2, decoration: BoxDecoration(gradient: LinearGradient(colors: [color, color.withValues(alpha: 0)])))),
      ]);
}
