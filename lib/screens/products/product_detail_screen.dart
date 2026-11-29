import 'package:flutter/material.dart';
import '../../models/product_models.dart';
import '../../services/api_service.dart';
import '../../services/cart_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_button_content.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/google_translate_button.dart';
import '../../widgets/translated_text.dart';
import 'cart_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final ProductItem initialProduct;

  const ProductDetailScreen({super.key, required this.initialProduct});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late ProductItem _product;
  bool _isLoading = false;
  int _selectedImageIndex = 0;
  int _quantity = 1;
  bool _justAdded = false;

  @override
  void initState() {
    super.initState();
    _product = widget.initialProduct;
    CartService.instance.addListener(_onCartChanged);
    _refreshBySlug();
  }

  @override
  void dispose() {
    CartService.instance.removeListener(_onCartChanged);
    super.dispose();
  }

  void _onCartChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _refreshBySlug() async {
    if (_product.slug.isEmpty) return;
    setState(() => _isLoading = true);
    final fresh = await ApiService.getProductBySlug(_product.slug);
    if (!mounted) return;
    setState(() {
      if (fresh != null) _product = fresh;
      _isLoading = false;
    });
  }

  Future<void> _handleAddToCart() async {
    await CartService.instance.addToCart(_product, quantity: _quantity);
    if (!mounted) return;
    setState(() => _justAdded = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _justAdded = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.transparent,
          elevation: 0,
          title: Text(
            'Product Details',
            style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        body: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/navagrahBG.png',
                fit: BoxFit.cover,
              ),
            ),
            const SkeletonProductDetail(),
          ],
        ),
      );
    }

    final images = _product.productImages.map((e) => e.url).toList();
    final currentImage = images.isNotEmpty
        ? images[_selectedImageIndex.clamp(0, images.length - 1)]
        : '';
    final existingCartItem = CartService.instance.findItem(_product.id);
    final totalCartItems = CartService.instance.totalItems;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.transparent,
        elevation: 0,
        title: TranslatedText(
          _product.productTitle,
          style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          const GoogleTranslateButton(),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CartScreen()),
                );
              },
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: Icon(
                      Icons.shopping_cart_outlined,
                      color: AppColors.textPrimary,
                      size: 24,
                    ),
                  ),
                  if (totalCartItems > 0)
                    Positioned(
                      right: 2,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$totalCartItems',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.surface,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/navagrahBG.png',
              fit: BoxFit.cover,
            ),
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Main Product Image
            Card(
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      height: 280,
                      width: double.infinity,
                      color: AppColors.background,
                      child: currentImage.isNotEmpty
                          ? Image.network(
                              currentImage,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Center(
                                child: Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 64,
                                  color: AppColors.primary,
                                ),
                              ),
                            )
                          : const Center(
                              child: Icon(
                                Icons.auto_awesome_rounded,
                                size: 64,
                                color: AppColors.primary,
                              ),
                            ),
                    ),
                  ),
                  if (images.length > 1)
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: SizedBox(
                        height: 64,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: images.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final isSelected = index == _selectedImageIndex;
                            return GestureDetector(
                              onTap: () => setState(
                                () => _selectedImageIndex = index,
                              ),
                              child: Container(
                                width: 64,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.border,
                                    width: isSelected ? 2 : 1,
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    images[index],
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.image_outlined,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Category & Title & Price Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (_product.categoryName.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.serviceAstrologyBg,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.gold),
                            ),
                            child: TranslatedText(
                              _product.categoryName,
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        if (_product.subcategoryName.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: TranslatedText(
                              _product.subcategoryName,
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _product.isInStock
                                ? AppColors.successBg
                                : AppColors.errorBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _product.isInStock
                                  ? AppColors.serviceRashiIcon
                                  : AppColors.accent,
                            ),
                          ),
                          child: Text(
                            _product.isInStock ? 'In Stock' : 'Out of Stock',
                            style: textTheme.bodySmall?.copyWith(
                              color: _product.isInStock
                                  ? AppColors.serviceRashiIcon
                                  : AppColors.accent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    TranslatedText(
                      _product.productTitle,
                      style: textTheme.displayLarge,
                    ),

                    const SizedBox(height: 8),

                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _product.effectiveRating.toStringAsFixed(1),
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Authentic & Blessed',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          '₹${_product.displayPrice.toStringAsFixed(0)}',
                          style: textTheme.displayLarge?.copyWith(
                            color: AppColors.primaryDark,
                          ),
                        ),
                        if (_product.hasDiscount) ...[
                          const SizedBox(width: 10),
                          Text(
                            '₹${_product.productPrice.toStringAsFixed(0)}',
                            style: textTheme.bodyLarge?.copyWith(
                              color: AppColors.textMuted,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Save ₹${_product.discountAmount.toStringAsFixed(0)}',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.surface,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),

                    if (_product.productDescription.isNotEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Divider(color: AppColors.border, height: 1),
                      ),
                      TranslatedText(
                        _product.productDescription,
                        style: textTheme.bodyLarge?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.6,
                        ),
                      ),
                    ],

                    if (_product.productPoints.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      ..._product.productPoints.map(
                        (point) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 4),
                                child: Icon(
                                  Icons.star_rounded,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TranslatedText(
                                  point,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textPrimary,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Divider(color: AppColors.border, height: 1),
                    ),

                    // Quantity Selector
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Quantity',
                          style: textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  if (_quantity > 1) {
                                    setState(() => _quantity--);
                                  }
                                },
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  child: Icon(
                                    Icons.remove_rounded,
                                    size: 18,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 12,
                                  right: 12,
                                  top: 3.5,
                                ),
                                child: Text(
                                  '$_quantity',
                                  style: textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () => setState(() => _quantity++),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  child: Icon(
                                    Icons.add_rounded,
                                    size: 18,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // Add to Cart Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed:
                            (!_product.isInStock || _justAdded)
                                ? null
                                : _handleAddToCart,
                        child: AppButtonContent(
                          icon: Icon(
                            _justAdded
                                ? Icons.check_rounded
                                : Icons.shopping_cart_outlined,
                            size: 20,
                          ),
                          label: Text(
                            _justAdded
                                ? 'Added to Cart!'
                                : !_product.isInStock
                                    ? 'Out of Stock'
                                    : existingCartItem != null
                                        ? 'Add More (${existingCartItem.quantity} in cart)'
                                        : 'Add to Cart',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Buy Now / Go to Cart Button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () async {
                          if (existingCartItem == null && _product.isInStock) {
                            await CartService.instance.addToCart(
                              _product,
                              quantity: _quantity,
                            );
                          }
                          if (!context.mounted) return;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CartScreen(),
                            ),
                          );
                        },
                        child: const AppButtonContent(
                          icon: Icon(
                            Icons.shopping_bag_outlined,
                            size: 18,
                          ),
                          label: Text(
                            'Proceed to Cart & Order',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (_product.tags.isNotEmpty) ...[
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sacred Benefits & Tags',
                        style: textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _product.tags
                            .map(
                              (t) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Text(t, style: textTheme.bodySmall),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  ),
);
  }
}
