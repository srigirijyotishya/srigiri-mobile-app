import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

/// Shimmer gradient controller that animates a soft divine light sweep
/// across placeholder widgets. Strictly adheres to AppColors.
class ShimmerLoading extends StatefulWidget {
  final Widget child;
  final Duration duration;

  const ShimmerLoading({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1400),
  });

  @override
  State<ShimmerLoading> createState() => _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            final double progress = _controller.value;
            // Sweep from left (-1.0) to right (+2.0)
            final double startX = (progress * 3.0) - 1.0;
            return LinearGradient(
              begin: Alignment(startX, -0.3),
              end: Alignment(startX + 1.0, 0.3),
              colors: [
                AppColors.border.withValues(alpha: 0.35),
                AppColors.surface.withValues(alpha: 0.75),
                AppColors.gold.withValues(alpha: 0.18),
                AppColors.surface.withValues(alpha: 0.75),
                AppColors.border.withValues(alpha: 0.35),
              ],
              stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Generic Skeleton Box with rounded corners
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double? height;
  final double borderRadius;
  final BoxShape shape;
  final EdgeInsetsGeometry? margin;
  final Border? border;

  const SkeletonBox({
    super.key,
    this.width,
    this.height,
    this.borderRadius = 8,
    this.shape = BoxShape.rectangle,
    this.margin,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        color: AppColors.border.withValues(alpha: 0.45),
        shape: shape,
        borderRadius:
            shape == BoxShape.rectangle ? BorderRadius.circular(borderRadius) : null,
        border: border,
      ),
    );
  }
}

/// Generic Skeleton Line for text representations
class SkeletonText extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry? margin;

  const SkeletonText({
    super.key,
    this.width,
    this.height = 12,
    this.borderRadius = 4,
    this.margin = const EdgeInsets.symmetric(vertical: 3),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        color: AppColors.border.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Generic Skeleton Circle for avatars and circular icons
class SkeletonCircle extends StatelessWidget {
  final double size;
  final EdgeInsetsGeometry? margin;

  const SkeletonCircle({
    super.key,
    this.size = 44,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      margin: margin,
      decoration: BoxDecoration(
        color: AppColors.border.withValues(alpha: 0.5),
        shape: BoxShape.circle,
      ),
    );
  }
}

// ============================================================================
// DOMAIN-SPECIFIC PRESET SKELETONS
// ============================================================================

/// 1. Home Screen Featured Products Horizontal Skeleton
class SkeletonHorizontalProducts extends StatelessWidget {
  final int count;

  const SkeletonHorizontalProducts({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width >= 600;
    final cardWidth = isTablet ? 230.0 : 172.0;
    final imgHeight = isTablet ? 145.0 : 116.0;

    return ShimmerLoading(
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: count,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, _) => Container(
          width: cardWidth,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.border.withValues(alpha: 0.8),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(
                width: double.infinity,
                height: imgHeight,
                borderRadius: 16,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    SkeletonText(width: double.infinity, height: 14),
                    SizedBox(height: 5),
                    SkeletonText(width: 65, height: 11),
                    SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        SkeletonText(width: 50, height: 16),
                        SkeletonBox(width: 30, height: 30, borderRadius: 8),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 2. Products Catalog Screen Skeleton Grid
class SkeletonProductGrid extends StatelessWidget {
  final int count;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  const SkeletonProductGrid({
    super.key,
    this.count = 4,
    this.shrinkWrap = true,
    this.physics = const NeverScrollableScrollPhysics(),
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth >= 600;
    final isLargeTablet = screenWidth >= 900;
    final crossAxisCount = isLargeTablet ? 4 : (isTablet ? 3 : 2);
    final childAspectRatio = isLargeTablet ? 0.92 : (isTablet ? 0.90 : 0.77);
    final imgHeight = isTablet ? 140.0 : 116.0;

    return ShimmerLoading(
      child: GridView.builder(
        shrinkWrap: shrinkWrap,
        physics: physics,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 12,
          mainAxisSpacing: 14,
          childAspectRatio: childAspectRatio,
        ),
        itemCount: count,
        itemBuilder: (context, index) {
          return Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(
                  width: double.infinity,
                  height: imgHeight,
                  borderRadius: 16,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      SkeletonText(width: double.infinity, height: 14),
                      SizedBox(height: 5),
                      SkeletonText(width: 75, height: 11),
                      SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SkeletonText(width: 55, height: 16),
                          SkeletonBox(width: 30, height: 30, borderRadius: 8),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Backward compatible alias for catalog
class SkeletonProductCatalogList extends StatelessWidget {
  final int count;

  const SkeletonProductCatalogList({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return SkeletonProductGrid(count: count);
  }
}

/// 3. Product Detail Screen Skeleton
class SkeletonProductDetail extends StatelessWidget {
  const SkeletonProductDetail({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Big Hero Image
            const SkeletonBox(
              width: double.infinity,
              height: 280,
              borderRadius: 16,
            ),
            const SizedBox(height: 14),

            // Image Thumbnails Row
            Row(
              children: List.generate(
                4,
                (_) => const Padding(
                  padding: EdgeInsets.only(right: 10),
                  child: SkeletonBox(width: 60, height: 60, borderRadius: 8),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Category & Title
            const SkeletonText(width: 100, height: 12),
            const SizedBox(height: 8),
            const SkeletonText(width: double.infinity, height: 22),
            const SizedBox(height: 6),
            const SkeletonText(width: 200, height: 18),
            const SizedBox(height: 16),

            // Price Row & Badges
            Row(
              children: const [
                SkeletonText(width: 110, height: 24),
                SizedBox(width: 12),
                SkeletonText(width: 70, height: 16),
                Spacer(),
                SkeletonBox(width: 80, height: 28, borderRadius: 14),
              ],
            ),
            const SizedBox(height: 20),

            // Card with Description Lines
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    SkeletonText(width: 120, height: 16),
                    SizedBox(height: 12),
                    SkeletonText(width: double.infinity, height: 12),
                    SkeletonText(width: double.infinity, height: 12),
                    SkeletonText(width: double.infinity, height: 12),
                    SkeletonText(width: 180, height: 12),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Quantity & Add to Cart Action
            Row(
              children: const [
                SkeletonBox(width: 120, height: 46, borderRadius: 8),
                SizedBox(width: 12),
                Expanded(
                  child: SkeletonBox(height: 46, borderRadius: 8),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 4. Cart Screen Skeleton
class SkeletonCart extends StatelessWidget {
  const SkeletonCart({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Cart Items
            ...List.generate(
              2,
              (index) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const SkeletonBox(
                          width: 72,
                          height: 72,
                          borderRadius: 10,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              SkeletonText(width: 140, height: 14),
                              SizedBox(height: 6),
                              SkeletonText(width: 70, height: 14),
                              SizedBox(height: 10),
                              SkeletonBox(
                                width: 96,
                                height: 30,
                                borderRadius: 6,
                              ),
                            ],
                          ),
                        ),
                        const SkeletonCircle(size: 32),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Order Summary Box
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: const [
                    SkeletonText(width: double.infinity, height: 14),
                    SizedBox(height: 8),
                    SkeletonText(width: double.infinity, height: 14),
                    Divider(),
                    SkeletonText(width: double.infinity, height: 18),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Checkout Form Placeholders
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    SkeletonText(width: 120, height: 16),
                    SizedBox(height: 14),
                    SkeletonBox(width: double.infinity, height: 44, borderRadius: 8),
                    SizedBox(height: 12),
                    SkeletonBox(width: double.infinity, height: 44, borderRadius: 8),
                    SizedBox(height: 12),
                    SkeletonBox(width: double.infinity, height: 74, borderRadius: 8),
                    SizedBox(height: 16),
                    SkeletonBox(width: double.infinity, height: 48, borderRadius: 8),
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

/// 5. Services Screen Skeleton
class SkeletonServicesList extends StatelessWidget {
  final int count;

  const SkeletonServicesList({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        children: [
          // Banner Skeleton
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: const [
                  SkeletonText(width: 220, height: 14),
                  SizedBox(height: 6),
                  SkeletonText(width: 180, height: 12),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Grid skeleton matching service cards
          Builder(
            builder: (context) {
              final screenWidth = MediaQuery.of(context).size.width;
              final isTablet = screenWidth >= 600;
              final isLargeTablet = screenWidth >= 900;
              final crossAxisCount = isLargeTablet ? 4 : (isTablet ? 3 : 2);
              final childAspectRatio = isLargeTablet ? 1.0 : (isTablet ? 0.96 : 0.88);

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: childAspectRatio,
                ),
                itemCount: count,
                itemBuilder: (context, index) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  SkeletonCircle(size: 56),
                  SkeletonText(width: 90, height: 14),
                  SkeletonCircle(size: 32),
                ],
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

/// 6. About Us Screen Skeleton
class SkeletonAboutUs extends StatelessWidget {
  const SkeletonAboutUs({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        children: [
          // Hero Title Box
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: const [
                  SkeletonText(width: 180, height: 20),
                  SizedBox(height: 10),
                  SkeletonText(width: double.infinity, height: 13),
                  SkeletonText(width: double.infinity, height: 13),
                  SkeletonText(width: 150, height: 13),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Core Cards
          ...List.generate(
            3,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SkeletonCircle(size: 42),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            SkeletonText(width: 140, height: 15),
                            SizedBox(height: 6),
                            SkeletonText(width: double.infinity, height: 12),
                            SkeletonText(width: double.infinity, height: 12),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 7. Horoscope Zodiac Signs Grid Skeleton (12 items)
class SkeletonHoroscopeGrid extends StatelessWidget {
  const SkeletonHoroscopeGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 12,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 0.96,
        ),
        itemBuilder: (context, index) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.border.withValues(alpha: 0.55),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                SkeletonCircle(size: 40),
                SizedBox(height: 8),
                SkeletonText(width: 48, height: 11),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// 8. Horoscope Detail Prediction Card Skeleton
class SkeletonHoroscopeDetailCard extends StatelessWidget {
  const SkeletonHoroscopeDetailCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: Card(
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.gold, width: 1.8),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SkeletonCircle(size: 52),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      SkeletonText(width: 120, height: 16),
                      SizedBox(height: 6),
                      SkeletonText(width: 80, height: 12),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Title line
              const Center(child: SkeletonText(width: 200, height: 18)),
              const SizedBox(height: 16),

              // Prediction Paragraph lines
              const SkeletonText(width: double.infinity, height: 13),
              const SkeletonText(width: double.infinity, height: 13),
              const SkeletonText(width: double.infinity, height: 13),
              const SkeletonText(width: 240, height: 13),
              const SizedBox(height: 20),

              // Parihara Sacred Box Skeleton
              Container(
                decoration: BoxDecoration(
                  color: AppColors.serviceAstrologyBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.gold, width: 1.2),
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    SkeletonText(width: 100, height: 14),
                    SizedBox(height: 8),
                    SkeletonText(width: double.infinity, height: 12),
                    SkeletonText(width: 200, height: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 9. History / Invoice Screen Skeleton
class SkeletonHistoryList extends StatelessWidget {
  final int count;

  const SkeletonHistoryList({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        itemCount: count,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        SkeletonText(width: 140, height: 16),
                        SkeletonBox(width: 70, height: 22, borderRadius: 12),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const SkeletonText(width: 100, height: 12),
                    const SizedBox(height: 4),
                    const SkeletonText(width: 180, height: 12),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        SkeletonText(width: 80, height: 16),
                        SkeletonBox(width: 100, height: 32, borderRadius: 6),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 10. Navagraha Question List Skeleton
class SkeletonQuestionList extends StatelessWidget {
  final int count;

  const SkeletonQuestionList({super.key, this.count = 6});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        itemCount: count,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: const [
                  SkeletonCircle(size: 42),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonText(width: double.infinity, height: 14),
                        SizedBox(height: 6),
                        SkeletonText(width: 180, height: 12),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 11. Chandrodaya Prashnavali Yantra Skeleton
class SkeletonChandrodayaYantra extends StatelessWidget {
  const SkeletonChandrodayaYantra({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          children: [
            // Invocation Text Placeholder
            const Center(child: SkeletonText(width: 220, height: 13)),
            const SizedBox(height: 12),

            // Framed Title Box Placeholder
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.border, width: 1.8),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const SkeletonText(width: 240, height: 22),
              ),
            ),
            const SizedBox(height: 16),

            // Instructions Card Placeholder
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: const [
                    SkeletonCircle(size: 36),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonText(width: double.infinity, height: 12),
                          SkeletonText(width: double.infinity, height: 12),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // 4x4 Sacred Yantra Grid Skeleton
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.border, width: 2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Column(
                children: List.generate(
                  4,
                  (r) => Container(
                    decoration: BoxDecoration(
                      border: r < 3
                          ? const Border(
                              bottom: BorderSide(
                                color: AppColors.border,
                                width: 1.2,
                              ),
                            )
                          : null,
                    ),
                    child: Row(
                      children: List.generate(
                        4,
                        (c) => Expanded(
                          child: Container(
                            height: 64,
                            decoration: BoxDecoration(
                              border: c < 3
                                  ? const Border(
                                      right: BorderSide(
                                        color: AppColors.border,
                                        width: 1.2,
                                      ),
                                    )
                                  : null,
                            ),
                            child: const Center(
                              child: SkeletonBox(
                                width: 28,
                                height: 28,
                                borderRadius: 4,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
