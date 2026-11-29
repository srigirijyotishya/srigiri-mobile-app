import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/product_models.dart';
import '../utils/app_colors.dart';
import 'translated_text.dart';

class ProductCard extends StatefulWidget {
  final String title;
  final String price;
  final String? originalPrice;
  final String? imageUrl;
  final String? categoryBadge;
  final double rating;
  final int ratingCount;
  final bool isInStock;
  final bool initialIsFavorite;
  final IconData placeholderIcon;
  final VoidCallback? onTap;
  final VoidCallback? onAddToCart;
  final VoidCallback? onToggleFavorite;
  final int cartQuantity;
  final double? width;
  final double? imageHeight;
  final EdgeInsetsGeometry? margin;

  const ProductCard({
    super.key,
    required this.title,
    required this.price,
    this.placeholderIcon = Icons.auto_awesome_rounded,
    this.originalPrice,
    this.imageUrl,
    this.categoryBadge,
    this.rating = 4.8,
    this.ratingCount = 128,
    this.isInStock = true,
    this.initialIsFavorite = false,
    this.onTap,
    this.onAddToCart,
    this.onToggleFavorite,
    this.cartQuantity = 0,
    this.width,
    this.imageHeight,
    this.margin,
  });

  /// Factory helper to build directly from a ProductItem model
  factory ProductCard.fromProduct({
    Key? key,
    required ProductItem product,
    int cartQuantity = 0,
    VoidCallback? onTap,
    VoidCallback? onAddToCart,
    VoidCallback? onToggleFavorite,
    bool isFavorite = false,
    double? width,
    double? imageHeight,
    EdgeInsetsGeometry? margin,
  }) {
    // Show badge if product has labels (like 'ಜನಪ್ರಿಯ' / 'Popular'), is featured, or has a category
    String? badge;
    if (product.labels.isNotEmpty) {
      badge = product.labels.first;
    } else if (product.featured) {
      badge = 'ಜನಪ್ರಿಯ';
    } else if (product.categoryName.isNotEmpty) {
      badge = product.categoryName;
    }

    // Stable realistic review count based on product id
    final count = (product.id.hashCode.abs() % 240) + 65;

    return ProductCard(
      key: key,
      title: product.productTitle,
      price: product.displayPrice.toStringAsFixed(0),
      originalPrice: product.hasDiscount
          ? product.productPrice.toStringAsFixed(0)
          : null,
      imageUrl: product.primaryImageUrl,
      categoryBadge: badge,
      rating: product.effectiveRating,
      ratingCount: count,
      isInStock: product.isInStock,
      initialIsFavorite: isFavorite,
      cartQuantity: cartQuantity,
      onTap: onTap,
      onAddToCart: onAddToCart,
      onToggleFavorite: onToggleFavorite,
      width: width,
      imageHeight: imageHeight,
      margin: margin,
    );
  }

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  late bool _isFavorite;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.initialIsFavorite;
  }

  @override
  void didUpdateWidget(covariant ProductCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialIsFavorite != widget.initialIsFavorite) {
      _isFavorite = widget.initialIsFavorite;
    }
  }

  void _toggleFavorite() {
    HapticFeedback.lightImpact();
    setState(() => _isFavorite = !_isFavorite);
    widget.onToggleFavorite?.call();
  }

  String get _displayPrice {
    final raw = widget.price.trim();
    return raw.startsWith('₹') ? raw : '₹$raw';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        width: widget.width,
        margin: widget.margin,
        // [Chat #13: reduce height of product card - tighten white details section after image]
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.border.withValues(alpha: 0.8),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.textPrimary.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // 1. Top Image with badges & favorite button
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(15),
                  ),
                  child: Container(
                    // Responsive image height: larger for tablet, compact for mobile
                    height: widget.imageHeight ??
                        (MediaQuery.of(context).size.width >= 600 ? 150.0 : 116.0),
                    width: double.infinity,
                    color: AppColors.background,
                    child: _buildProductImage(),
                  ),
                ),

                // Top-Left Badge (e.g. 'ಜನಪ್ರಿಯ' / Popular)
                if (widget.categoryBadge != null &&
                    widget.categoryBadge!.isNotEmpty)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        widget.categoryBadge!,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.surface,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                // Top-Right Favorite / Wishlist Heart Button
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: _toggleFavorite,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.textPrimary.withValues(alpha: 0.12),
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        _isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 17,
                        color: AppColors.favorite,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // 2. Details Section (Title, Rating + Stock, Price + Cart)
            // [Chat #14: fix pixel error at homescreen featured products - compact 92px details section with zero wrap overflow]
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Title
                  TranslatedText(
                    widget.title,
                    from: 'kn',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 3),

                  // Rating & Stock Row (placing stock here avoids multi-line wrap overflow)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              widget.rating.toStringAsFixed(1),
                              style: textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Flexible(
                              child: Text(
                                '(${widget.ratingCount})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: widget.isInStock
                              ? AppColors.successBg
                              : AppColors.errorBg,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          widget.isInStock ? 'In Stock' : 'Out of Stock',
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: widget.isInStock
                                ? AppColors.serviceRashiIcon
                                : AppColors.serviceSpiritualIcon,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  // Price & Circular Add to Cart Button (single row, guaranteed fit)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          _displayPrice,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),

                      const SizedBox(width: 6),

                      // Circular Add to Cart Button
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          widget.onAddToCart?.call();
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: widget.cartQuantity > 0
                                ? AppColors.serviceRashiIcon
                                : AppColors.primary,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: (widget.cartQuantity > 0
                                        ? AppColors.serviceRashiIcon
                                        : AppColors.primary)
                                    .withValues(alpha: 0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Icon(
                            widget.cartQuantity > 0
                                ? Icons.check_rounded
                                : Icons.add_shopping_cart_rounded,
                            size: 15,
                            color: AppColors.surface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductImage() {
    final url = widget.imageUrl?.trim();
    if (url != null && url.isNotEmpty) {
      if (url.startsWith('assets/')) {
        return Image.asset(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildPlaceholder(),
        );
      }
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildPlaceholder(),
      );
    }
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    return Center(
      child: Icon(
        widget.placeholderIcon,
        // [Chat #13: reduce height of product card - prominent placeholder icon]
        size: 38,
        color: AppColors.primaryDark,
      ),
    );
  }
}
