import 'package:flutter/material.dart';
import '../../models/product_models.dart';
import '../../services/api_service.dart';
import '../../services/cart_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/google_translate_button.dart';
import '../../widgets/product_card.dart';
import '../../widgets/app_button_content.dart';
import 'cart_screen.dart';
import 'product_detail_screen.dart';

class _PriceRangeOption {
  final String label;
  final double min;
  final double max;

  const _PriceRangeOption({
    required this.label,
    required this.min,
    required this.max,
  });
}

class ProductsScreen extends StatefulWidget {
  final bool showBackButton;

  const ProductsScreen({super.key, this.showBackButton = true});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  static const List<_PriceRangeOption> _priceRanges = [
    _PriceRangeOption(label: 'All Prices', min: 0, max: double.infinity),
    _PriceRangeOption(label: 'Under ₹500', min: 0, max: 500),
    _PriceRangeOption(label: '₹500 - ₹1000', min: 500, max: 1000),
    _PriceRangeOption(label: '₹1000 - ₹3000', min: 1000, max: 3000),
    _PriceRangeOption(label: 'Above ₹3000', min: 3000, max: double.infinity),
  ];

  final TextEditingController _searchController = TextEditingController();

  List<ProductCategory> _categories = const [];
  List<ProductSubcategory> _subcategories = const [];
  List<ProductItem> _products = const [];

  String _selectedCategoryId = 'All';
  String _selectedSubcategoryId = 'All';
  int _selectedPriceIndex = 0;
  String _sortBy = 'featured';
  bool _inStockOnly = false;

  int _page = 1;
  int _totalPages = 1;
  int _totalCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    CartService.instance.addListener(_onCartChanged);
    _initData();
  }

  @override
  void dispose() {
    CartService.instance.removeListener(_onCartChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onCartChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _initData() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      ApiService.getCategories(),
      ApiService.getSubcategories(),
      _fetchProductsPage(1),
    ]);
    if (!mounted) return;
    setState(() {
      _categories = results[0] as List<ProductCategory>;
      _subcategories = results[1] as List<ProductSubcategory>;
      _loading = false;
    });
  }

  Future<void> _fetchProductsPage(int targetPage) async {
    setState(() {
      _loading = true;
      _page = targetPage;
    });

    final range = _priceRanges[_selectedPriceIndex];
    final res = await ApiService.getProducts(
      page: targetPage,
      limit: 10,
      categoryId: _selectedCategoryId != 'All' ? _selectedCategoryId : null,
      subcategoryId: _selectedSubcategoryId != 'All'
          ? _selectedSubcategoryId
          : null,
      search: _searchController.text.trim(),
      minPrice: range.min > 0 ? range.min : null,
      maxPrice: range.max.isFinite ? range.max : null,
      inStock: _inStockOnly ? true : null,
      sortBy: _sortBy,
    );

    if (!mounted) return;
    setState(() {
      _products = res.products;
      _totalPages = res.pages > 0 ? res.pages : 1;
      _totalCount = res.total;
      _loading = false;
    });
  }

  // Filter helpers
  int get _activeFilterCount {
    int count = 0;
    if (_selectedCategoryId != 'All') count++;
    if (_selectedSubcategoryId != 'All') count++;
    if (_selectedPriceIndex != 0) count++;
    if (_sortBy != 'featured') count++;
    if (_inStockOnly) count++;
    return count;
  }

  bool get _hasActiveFilters => _activeFilterCount > 0;

  void _resetFilters() {
    setState(() {
      _selectedCategoryId = 'All';
      _selectedSubcategoryId = 'All';
      _selectedPriceIndex = 0;
      _sortBy = 'featured';
      _inStockOnly = false;
    });
    _fetchProductsPage(1);
  }

  String _getCategoryName(String id) {
    if (id == 'All') return 'All Categories';
    final match = _categories.where((c) => c.id == id);
    return match.isNotEmpty ? match.first.catName : id;
  }

  String _getSubcategoryName(String id) {
    if (id == 'All') return 'All Types';
    final match = _subcategories.where((s) => s.id == id);
    return match.isNotEmpty ? match.first.subcatName : id;
  }

  // [Chat #17: "1. in this product page header is not transperent, because you are not used services or about page background image. 2. in image we have filtration, i need these all in filtration modal which popup from bottom, instead of these all add single filtration icon"]
  void _openFilterModal(TextTheme textTheme) {
    String tempCatId = _selectedCategoryId;
    String tempSubId = _selectedSubcategoryId;
    int tempPriceIdx = _selectedPriceIndex;
    String tempSort = _sortBy;
    bool tempInStock = _inStockOnly;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final tempFilteredSubs = tempCatId == 'All'
                ? <ProductSubcategory>[]
                : _subcategories
                    .where((s) => s.categoryId == tempCatId)
                    .toList();

            return DraggableScrollableSheet(
              initialChildSize: 0.75,
              minChildSize: 0.5,
              maxChildSize: 0.9,
              expand: false,
              builder: (_, scrollController) {
                return Column(
                  children: [
                    // Handle Bar & Header
                    Container(
                      margin: const EdgeInsets.only(top: 10, bottom: 6),
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Filters & Sorting',
                            style: textTheme.displayMedium,
                          ),
                          TextButton(
                            onPressed: () {
                              setModalState(() {
                                tempCatId = 'All';
                                tempSubId = 'All';
                                tempPriceIdx = 0;
                                tempSort = 'featured';
                                tempInStock = false;
                              });
                            },
                            child: Text(
                              'Reset All',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.border),

                    // Filter Options List
                    Expanded(
                      child: ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                        children: [
                          // 1. Categories
                          Text(
                            'Categories',
                            style: textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _buildChip(
                                label: 'All Categories',
                                selected: tempCatId == 'All',
                                onTap: () {
                                  setModalState(() {
                                    tempCatId = 'All';
                                    tempSubId = 'All';
                                  });
                                },
                                textTheme: textTheme,
                              ),
                              ..._categories.map(
                                (c) => _buildChip(
                                  label: c.catName,
                                  selected: tempCatId == c.id,
                                  onTap: () {
                                    setModalState(() {
                                      tempCatId = c.id;
                                      tempSubId = 'All';
                                    });
                                  },
                                  textTheme: textTheme,
                                ),
                              ),
                            ],
                          ),

                          // 2. Subcategories
                          if (tempFilteredSubs.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            Text(
                              'Subcategories',
                              style: textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _buildChip(
                                  label: 'All Types',
                                  selected: tempSubId == 'All',
                                  onTap: () {
                                    setModalState(() => tempSubId = 'All');
                                  },
                                  textTheme: textTheme,
                                ),
                                ...tempFilteredSubs.map(
                                  (s) => _buildChip(
                                    label: s.subcatName,
                                    selected: tempSubId == s.id,
                                    onTap: () {
                                      setModalState(() => tempSubId = s.id);
                                    },
                                    textTheme: textTheme,
                                  ),
                                ),
                              ],
                            ),
                          ],

                          const SizedBox(height: 20),

                          // 3. Price Range
                          Text(
                            'Price Range',
                            style: textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: List.generate(_priceRanges.length, (i) {
                              return _buildChip(
                                label: _priceRanges[i].label,
                                selected: tempPriceIdx == i,
                                onTap: () {
                                  setModalState(() => tempPriceIdx = i);
                                },
                                textTheme: textTheme,
                              );
                            }),
                          ),

                          const SizedBox(height: 20),

                          // 4. Sort By
                          Text(
                            'Sort By',
                            style: textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _buildChip(
                                label: 'Featured',
                                selected: tempSort == 'featured',
                                onTap: () =>
                                    setModalState(() => tempSort = 'featured'),
                                textTheme: textTheme,
                              ),
                              _buildChip(
                                label: 'Price: Low to High',
                                selected: tempSort == 'price-low',
                                onTap: () =>
                                    setModalState(() => tempSort = 'price-low'),
                                textTheme: textTheme,
                              ),
                              _buildChip(
                                label: 'Price: High to Low',
                                selected: tempSort == 'price-high',
                                onTap: () => setModalState(
                                    () => tempSort = 'price-high'),
                                textTheme: textTheme,
                              ),
                              _buildChip(
                                label: 'Highest Rated',
                                selected: tempSort == 'rating',
                                onTap: () =>
                                    setModalState(() => tempSort = 'rating'),
                                textTheme: textTheme,
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // 5. In Stock Only
                          GestureDetector(
                            onTap: () {
                              setModalState(() => tempInStock = !tempInStock);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: tempInStock
                                    ? AppColors.serviceAstrologyBg
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: tempInStock
                                      ? AppColors.primary
                                      : AppColors.border,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    tempInStock
                                        ? Icons.check_box_rounded
                                        : Icons.check_box_outline_blank_rounded,
                                    size: 20,
                                    color: tempInStock
                                        ? AppColors.primaryDark
                                        : AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'In Stock Only',
                                    style: textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: tempInStock
                                          ? AppColors.primaryDark
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Apply Button
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(modalCtx);
                              setState(() {
                                _selectedCategoryId = tempCatId;
                                _selectedSubcategoryId = tempSubId;
                                _selectedPriceIndex = tempPriceIdx;
                                _sortBy = tempSort;
                                _inStockOnly = tempInStock;
                              });
                              _fetchProductsPage(1);
                            },
                            child: const Text('Apply Filters'),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    required TextTheme textTheme,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: textTheme.bodySmall?.copyWith(
            color: selected ? AppColors.surface : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildActiveTag({
    required String label,
    required VoidCallback onRemove,
    required TextTheme textTheme,
  }) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.serviceAstrologyBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(
              Icons.close_rounded,
              size: 14,
              color: AppColors.primaryDark,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final totalCartItems = CartService.instance.totalItems;
    final totalCartPrice = CartService.instance.totalPrice;

    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth >= 600;
    final isLargeTablet = screenWidth >= 900;
    final productCrossAxisCount = isLargeTablet ? 4 : (isTablet ? 3 : 2);
    final productAspectRatio = isLargeTablet ? 0.92 : (isTablet ? 0.90 : 0.77);
    final productImageHeight = isTablet ? 140.0 : 116.0;

    // [Chat #17: "1. in this product page header is not transperent, because you are not used services or about page background image. 2. in image we have filtration, i need these all in filtration modal which popup from bottom, instead of these all add single filtration icon"]
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background Image (matches Our Services & About Us screens)
          Positioned.fill(
            child: Image.asset(
              'assets/images/navagrahBG.png',
              fit: BoxFit.cover,
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // 1. Transparent Header Top Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (widget.showBackButton)
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: const BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 18,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 38),

                      Text(
                        'Sacred Products',
                        style: textTheme.displayMedium,
                      ),

                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const GoogleTranslateButton(),
                          const SizedBox(width: 8),
                          // Cart Button with Counter Badge
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const CartScreen(),
                                ),
                              );
                            },
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: const BoxDecoration(
                                    color: AppColors.surface,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.shopping_cart_outlined,
                                    color: AppColors.textPrimary,
                                    size: 20,
                                  ),
                                ),
                                if (totalCartItems > 0)
                                  Positioned(
                                    right: 0,
                                    top: 0,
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
                                          fontSize: 9,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // 2. Main Scrollable Content
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () => _fetchProductsPage(1),
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        6,
                        16,
                        widget.showBackButton ? 32 : 140,
                      ),
                      children: [
                        // Search Bar + Single Filter Icon Row
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                textInputAction: TextInputAction.search,
                                onSubmitted: (_) => _fetchProductsPage(1),
                                textAlignVertical: TextAlignVertical.center,
                                decoration: InputDecoration(
                                  hintText: 'Search sacred products...',
                                  isDense: true,
                                  filled: true,
                                  fillColor: AppColors.surface,
                                  contentPadding: const EdgeInsets.only(
                                    left: 0,
                                    right: 12,
                                    top: 13,
                                    bottom: 9,
                                  ),
                                  prefixIconConstraints: const BoxConstraints(
                                    minWidth: 44,
                                    minHeight: 44,
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.search_rounded,
                                    color: AppColors.textMuted,
                                    size: 20,
                                  ),
                                  suffixIconConstraints: const BoxConstraints(
                                    minWidth: 44,
                                    minHeight: 44,
                                  ),
                                  suffixIcon: _searchController.text.isNotEmpty
                                      ? GestureDetector(
                                          onTap: () {
                                            _searchController.clear();
                                            _fetchProductsPage(1);
                                          },
                                          child: const Icon(
                                            Icons.close_rounded,
                                            color: AppColors.textMuted,
                                            size: 18,
                                          ),
                                        )
                                      : null,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: AppColors.border,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),

                            // [Chat #17: single filter icon button]
                            GestureDetector(
                              onTap: () => _openFilterModal(textTheme),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: _hasActiveFilters
                                          ? AppColors.primary
                                          : AppColors.surface,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: _hasActiveFilters
                                            ? AppColors.primary
                                            : AppColors.border,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.textPrimary
                                              .withValues(alpha: 0.04),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      Icons.tune_rounded,
                                      color: _hasActiveFilters
                                          ? AppColors.surface
                                          : AppColors.textPrimary,
                                      size: 22,
                                    ),
                                  ),
                                  if (_activeFilterCount > 0)
                                    Positioned(
                                      right: -3,
                                      top: -3,
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: const BoxDecoration(
                                          color: AppColors.primaryDark,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text(
                                          '$_activeFilterCount',
                                          style: textTheme.bodySmall?.copyWith(
                                            color: AppColors.surface,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        // Active Filter Pills (if any filter is selected)
                        if (_hasActiveFilters) ...[
                          const SizedBox(height: 10),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                if (_selectedCategoryId != 'All')
                                  _buildActiveTag(
                                    label:
                                        _getCategoryName(_selectedCategoryId),
                                    onRemove: () {
                                      setState(() {
                                        _selectedCategoryId = 'All';
                                        _selectedSubcategoryId = 'All';
                                      });
                                      _fetchProductsPage(1);
                                    },
                                    textTheme: textTheme,
                                  ),
                                if (_selectedSubcategoryId != 'All')
                                  _buildActiveTag(
                                    label: _getSubcategoryName(
                                        _selectedSubcategoryId),
                                    onRemove: () {
                                      setState(() =>
                                          _selectedSubcategoryId = 'All');
                                      _fetchProductsPage(1);
                                    },
                                    textTheme: textTheme,
                                  ),
                                if (_selectedPriceIndex != 0)
                                  _buildActiveTag(
                                    label: _priceRanges[_selectedPriceIndex]
                                        .label,
                                    onRemove: () {
                                      setState(
                                          () => _selectedPriceIndex = 0);
                                      _fetchProductsPage(1);
                                    },
                                    textTheme: textTheme,
                                  ),
                                if (_inStockOnly)
                                  _buildActiveTag(
                                    label: 'In Stock Only',
                                    onRemove: () {
                                      setState(() => _inStockOnly = false);
                                      _fetchProductsPage(1);
                                    },
                                    textTheme: textTheme,
                                  ),
                                TextButton(
                                  onPressed: _resetFilters,
                                  child: Text(
                                    'Clear all',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.primaryDark,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 14),

                        if (!_loading)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              'Showing ${_products.length} of $_totalCount products',
                              style: textTheme.bodySmall,
                            ),
                          ),

                        if (_loading)
                          const SkeletonProductCatalogList(count: 4)
                        else if (_products.isEmpty)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(28),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.inventory_2_outlined,
                                    size: 44,
                                    color: AppColors.textMuted,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No products found',
                                    style: textTheme.displayMedium,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Try adjusting your search or filter options.',
                                    style: textTheme.bodySmall,
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          )
                        else ...[
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            // [Chat #14: fix pixel error at homescreen featured products - safe aspect ratio 0.77 preventing overflow]
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: productCrossAxisCount,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 14,
                              childAspectRatio: productAspectRatio,
                            ),
                            itemCount: _products.length,
                            itemBuilder: (context, index) {
                              final product = _products[index];
                              final existingCartItem =
                                  CartService.instance.findItem(product.id);
                              final cartQty =
                                  existingCartItem?.quantity ?? 0;

                              return ProductCard.fromProduct(
                                product: product,
                                cartQuantity: cartQty,
                                imageHeight: productImageHeight,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ProductDetailScreen(
                                        initialProduct: product,
                                      ),
                                    ),
                                  );
                                },
                                onAddToCart: () {
                                  if (product.isInStock) {
                                    CartService.instance.addToCart(product);
                                  }
                                },
                              );
                            },
                          ),

                          // Pagination Controls
                          if (_totalPages > 1) ...[
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                OutlinedButton(
                                  onPressed: _page > 1
                                      ? () => _fetchProductsPage(_page - 1)
                                      : null,
                                  child: const Text('Previous'),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: Text(
                                    'Page $_page of $_totalPages',
                                    style: textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                OutlinedButton(
                                  onPressed: _page < _totalPages
                                      ? () => _fetchProductsPage(_page + 1)
                                      : null,
                                  child: const Text('Next'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: (widget.showBackButton && totalCartItems > 0)
          ? Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$totalCartItems item${totalCartItems > 1 ? 's' : ''} in Cart',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            '₹${totalCartPrice.toStringAsFixed(0)}',
                            style: textTheme.displayMedium?.copyWith(
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CartScreen(),
                          ),
                        );
                      },
                      child: const AppButtonContent(
                        icon: Icon(Icons.shopping_cart_checkout, size: 18),
                        label: Text('View Cart'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}
