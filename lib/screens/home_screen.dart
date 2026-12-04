import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:easy_localization/easy_localization.dart';

import '../models/product_models.dart';
import '../models/website_content_models.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/cart_service.dart';
import '../services/panchanga_notifications.dart';
import '../services/pending_payment.dart';
import '../services/panchanga_repository.dart';
import '../utils/app_colors.dart';
import 'login_screen.dart';
import 'astrology/navagraha_questions_screen.dart';
import 'astrology/chandrodaya_prashna_screen.dart';
import 'astrology/weekly_horoscope_screen.dart';
import 'services/our_services_screen.dart';
import 'about/about_us_screen.dart';
import 'profile/profile_screen.dart';
import 'products/products_screen.dart';
import 'products/product_detail_screen.dart';
import 'products/cart_screen.dart';
import 'history/consultation_history_screen.dart';
import '../widgets/custom_bottom_navigation.dart';
import '../widgets/service_card.dart';
import '../widgets/panchanga_home_card.dart';
import '../widgets/product_card.dart';
import '../widgets/skeleton_loader.dart';
import '../widgets/google_translate_button.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  List<ProductItem> _featuredProducts = const [];
  bool _isLoadingFeatured = true;
  // Bookable services (admin panel → Services), in the admin's order, visible ones only
  List<WebsiteServiceCard> _serviceCards = const [];
  // Mode for Play Store screenshots: set true to show a clean dummy devotee name
  static bool usePlayStoreDummy = false;

  @override
  void initState() {
    super.initState();
    CartService.instance.addListener(_onCartChanged);
    _syncCurrentUser();
    _loadFeaturedProducts();
    _loadServiceCards();
    // Panchanga reminders: ask for the notification permission once, the first time Home opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        PanchangaNotifications.askOnFirstLaunch(context.locale.languageCode);
      }
      // A consultation paid while Android had closed the app (UPI): confirm it and save the answer
      if (mounted) PendingPayment.resumeOnLaunch(context);
    });
  }

  @override
  void dispose() {
    CartService.instance.removeListener(_onCartChanged);
    super.dispose();
  }

  void _onCartChanged() {
    if (mounted) setState(() {});
  }

  /// Pull down on Home: reload the services, featured products and Panchanga.
  Future<void> _refreshHome() async {
    await Future.wait([
      _loadServiceCards(),
      _loadFeaturedProducts(),
      PanchangaRepository.sync(force: true),
    ]);
  }

  Future<void> _loadServiceCards() async {
    final data = await ApiService.getWebsiteServicesData();
    if (!mounted || data == null) return;
    setState(() => _serviceCards = data.cards);
  }

  /// Home grid (under the full-width Navagraha Chintamani card): Chandrodaya Prashna, then the bookable
  /// services in the order (and on/off) set in the admin panel, then Rashi & Nakshatra.
  List<Widget> _homeServiceCards(String lang) => [
    ServiceCard(
      compact: true,
      title: "service_chandrodaya".tr(),
      imageAsset: 'assets/images/flower.png',
      gradientColors: const [
        AppColors.serviceChandrodayaGradientStart,
        AppColors.serviceChandrodayaGradientEnd,
      ],
      mandalaColor: AppColors.serviceChandrodayaMandala,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const ChandrodayaPrashnaScreen(),
        ),
      ),
    ),
    for (var i = 0; i < _serviceCards.length; i++)
      Builder(
        builder: (_) {
          final service = _serviceCards[i];
          final style = OurServicesScreen.cardStyle(i);
          return ServiceCard(
            compact: true,
            title: service.title,
            subtitle: OurServicesScreen.feeLabel(service, lang),
            imageAsset: style.asset,
            gradientColors: style.gradient,
            mandalaColor: style.mandala,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => OurServicesScreen(openCardId: service.id),
              ),
            ),
          );
        },
      ),
    ServiceCard(
      compact: true,
      title: "service_rashi".tr(),
      imageAsset: 'assets/images/rashi.png',
      gradientColors: const [
        AppColors.serviceRashiGradientStart,
        AppColors.serviceRashiGradientEnd,
      ],
      mandalaColor: AppColors.serviceRashiMandala,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const WeeklyHoroscopeScreen()),
      ),
    ),
  ];

  Future<void> _loadFeaturedProducts() async {
    setState(() => _isLoadingFeatured = true);
    final featured = await ApiService.getProductsFeatured(page: 1, limit: 4);
    if (!mounted) return;
    if (featured.isNotEmpty) {
      setState(() {
        _featuredProducts = featured;
        _isLoadingFeatured = false;
      });
    } else {
      final fallback = await ApiService.getProducts(page: 1, limit: 4);
      if (!mounted) return;
      setState(() {
        _featuredProducts = fallback.products;
        _isLoadingFeatured = false;
      });
    }
  }

  void _syncCurrentUser() {
    final fbUser = FirebaseAuth.instance.currentUser;
    if (fbUser != null && fbUser.email != null && fbUser.email!.isNotEmpty) {
      String? googleProviderUid;
      for (final info in fbUser.providerData) {
        if (info.providerId == 'google.com') {
          googleProviderUid = info.uid;
          break;
        }
      }
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final lang = context.locale.languageCode;
        final res = await ApiService.syncUserWithBackend(
          firebaseUid: fbUser.uid,
          googleId: googleProviderUid,
          name: fbUser.displayName ?? 'Devotee',
          email: fbUser.email!,
          emailVerified: fbUser.emailVerified,
          phone: fbUser.phoneNumber,
          photoUrl: fbUser.photoURL,
          preferredLang: lang,
        );
        debugPrint("HomeScreen: Auto-sync current user result: $res");
      });
    }
  }

  void _handleLogout(BuildContext context) async {
    await AuthService().signOut();
    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  String _getGreetingKey() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 12) {
      return "greeting_morning";
    } else if (hour >= 12 && hour < 17) {
      return "greeting_afternoon";
    } else if (hour >= 17 && hour < 22) {
      return "greeting_evening";
    } else {
      return "greeting_night";
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final userName = usePlayStoreDummy
        ? "Ananya Sharma"
        : (user?.displayName ?? "Devotee");
    final totalCartItems = CartService.instance.totalItems;
    final isTablet = MediaQuery.of(context).size.width >= 600;
    final productCardWidth = isTablet ? 230.0 : 172.0;
    final productCardHeight = isTablet ? 285.0 : 224.0;
    final productImageHeight = isTablet ? 145.0 : 116.0;
    final panchangaCardHeight = PanchangaHomeCard.heightFor(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true, // Transparent floating bottom nav bar floats seamlessly over content and sacred background
      body: _selectedIndex == 1
          ? const OurServicesScreen(showBackButton: false)
          : _selectedIndex == 2
          ? const ProductsScreen(showBackButton: false)
          : _selectedIndex == 3
          ? const AboutUsScreen(showBackButton: false)
          : _selectedIndex == 4
          ? const ProfileScreen(showBackButton: false)
          : Stack(
              children: [
                // 1. Background Image fixed at top
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 450,
                  child: Image.asset(
                    'assets/images/homescreen.png',
                    fit: BoxFit.cover,
                  ),
                ),

                // 2. Scrolling Content (White Curve and Banner)
                Positioned.fill(
                  child: RefreshIndicator(
                    onRefresh: _refreshHome,
                    color: AppColors.primary,
                    child: SingleChildScrollView(
                      // Scrollable even when the content is short, so pull-to-refresh always works
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Column(
                        children: [
                          // Transparent space to show the background image
                          const SizedBox(height: 320),

                          // Stack for Banner and White Container
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              // White Curved Container with sacred mandala background
                              Container(
                                // The floating Panchanga card overlaps the sheet by half its height
                                margin: EdgeInsets.only(
                                  top: panchangaCardHeight / 2,
                                ),
                                decoration: const BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(30),
                                  ),
                                  image: DecorationImage(
                                    image: AssetImage(
                                      'assets/images/navagrahBG.png',
                                    ),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                padding: EdgeInsets.only(
                                  top: panchangaCardHeight / 2 + 28,
                                  bottom: 140,
                                ),
                                child: Column(
                                  children: [
                                    // --- SECTION: Our Services ---
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20.0,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            "our_services".tr(),
                                            style: Theme.of(context)
                                                .textTheme
                                                .displayMedium,
                                          ),
                                          GestureDetector(
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) =>
                                                      const OurServicesScreen(),
                                                ),
                                              );
                                            },
                                            child: Text(
                                              "view_all"
                                                  .tr()
                                                  .replaceAll(
                                                    RegExp(r'[>›»→➜➤]+'),
                                                    '',
                                                  )
                                                  .trim(),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyMedium
                                                  ?.copyWith(
                                                    color:
                                                        AppColors.primaryDark,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    // Featured service on top: Navagraha Chintamani (full-width card)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        0,
                                        16,
                                        14,
                                      ),
                                      child: WideServiceCard(
                                        title: "navagraha_title".tr(),
                                        subtitle: "navagraha_subtitle".tr(),
                                        icon: Icons.wb_sunny,
                                        gradientColors: const [
                                          AppColors
                                              .serviceNavagrahaGradientStart,
                                          AppColors.serviceNavagrahaGradientEnd,
                                        ],
                                        mandalaColor:
                                            AppColors.serviceNavagrahaMandala,
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  const NavagrahaQuestionsScreen(),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      // Fixed card height (shorter than before), the same on every phone width
                                      child: GridView(
                                        padding: EdgeInsets.zero,
                                        gridDelegate:
                                            SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: isTablet ? 4 : 2,
                                              crossAxisSpacing: 14,
                                              mainAxisSpacing: 14,
                                              mainAxisExtent: isTablet
                                                  ? 176
                                                  : 158,
                                            ),
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        children: _homeServiceCards(
                                          ['kn', 'en', 'hi'].contains(
                                                context.locale.languageCode,
                                              )
                                              ? context.locale.languageCode
                                              : 'kn',
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 32),

                                    // --- SECTION: Featured Products ---
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20.0,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            "featured_products".tr(),
                                            style: Theme.of(context)
                                                .textTheme
                                                .displayMedium,
                                          ),
                                          GestureDetector(
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) =>
                                                      const ProductsScreen(),
                                                ),
                                              );
                                            },
                                            child: Text(
                                              "view_all"
                                                  .tr()
                                                  .replaceAll(
                                                    RegExp(r'[>›»→➜➤]+'),
                                                    '',
                                                  )
                                                  .trim(),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyMedium
                                                  ?.copyWith(
                                                    color:
                                                        AppColors.primaryDark,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    // [Chat #14: fix pixel error at homescreen featured products - optimal height 224 preventing overflow while keeping white details compact]
                                    SizedBox(
                                      height: productCardHeight,
                                      child: _isLoadingFeatured
                                          ? const SkeletonHorizontalProducts(
                                              count: 4,
                                            )
                                          : _featuredProducts.isEmpty
                                          ? ListView(
                                              scrollDirection: Axis.horizontal,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                  ),
                                              children: [
                                                ProductCard(
                                                  width: productCardWidth,
                                                  imageHeight:
                                                      productImageHeight,
                                                  margin: const EdgeInsets.only(
                                                    right: 12,
                                                  ),
                                                  title: "ಬೃಹಸ್ಪತಿ ಯಂತ್ರ (ಗುರು ಯಂತ್ರ)",
                                                  price: "1100",
                                                  categoryBadge: "ಜನಪ್ರಿಯ",
                                                  rating: 4.8,
                                                  ratingCount: 128,
                                                  isInStock: true,
                                                  placeholderIcon:
                                                      Icons.grid_goldenratio,
                                                  onTap: () => Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (_) =>
                                                          const ProductsScreen(),
                                                    ),
                                                  ),
                                                ),
                                                ProductCard(
                                                  width: productCardWidth,
                                                  imageHeight:
                                                      productImageHeight,
                                                  margin: const EdgeInsets.only(
                                                    right: 12,
                                                  ),
                                                  title: "ಶನಿ ಯಂತ್ರ",
                                                  price: "900",
                                                  rating: 4.6,
                                                  ratingCount: 89,
                                                  isInStock: true,
                                                  placeholderIcon:
                                                      Icons.shield_outlined,
                                                  onTap: () => Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (_) =>
                                                          const ProductsScreen(),
                                                    ),
                                                  ),
                                                ),
                                                ProductCard(
                                                  width: productCardWidth,
                                                  imageHeight:
                                                      productImageHeight,
                                                  margin: const EdgeInsets.only(
                                                    right: 12,
                                                  ),
                                                  title: "ಶ್ರೀ ಯಂತ್ರ",
                                                  price: "1500",
                                                  rating: 4.9,
                                                  ratingCount: 245,
                                                  isInStock: true,
                                                  placeholderIcon:
                                                      Icons.grid_3x3,
                                                  onTap: () => Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (_) =>
                                                          const ProductsScreen(),
                                                    ),
                                                  ),
                                                ),
                                                ProductCard(
                                                  width: productCardWidth,
                                                  imageHeight:
                                                      productImageHeight,
                                                  title: "ರುದ್ರಾಕ್ಷಿ ಮಾಲೆ",
                                                  price: "650",
                                                  rating: 4.7,
                                                  ratingCount: 312,
                                                  isInStock: true,
                                                  placeholderIcon:
                                                      Icons.cookie_outlined,
                                                  onTap: () => Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (_) =>
                                                          const ProductsScreen(),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            )
                                          : ListView.separated(
                                              scrollDirection: Axis.horizontal,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                  ),
                                              itemCount:
                                                  _featuredProducts.length,
                                              separatorBuilder: (_, _) =>
                                                  const SizedBox(width: 12),
                                              itemBuilder: (context, index) {
                                                final p =
                                                    _featuredProducts[index];
                                                final cartQty =
                                                    CartService.instance
                                                        .findItem(p.id)
                                                        ?.quantity ??
                                                    0;
                                                return ProductCard.fromProduct(
                                                  product: p,
                                                  width: productCardWidth,
                                                  imageHeight:
                                                      productImageHeight,
                                                  cartQuantity: cartQty,
                                                  onTap: () {
                                                    Navigator.push(
                                                      context,
                                                      MaterialPageRoute(
                                                        builder: (_) =>
                                                            ProductDetailScreen(
                                                              initialProduct: p,
                                                            ),
                                                      ),
                                                    );
                                                  },
                                                  onAddToCart: () => CartService
                                                      .instance
                                                      .addToCart(p),
                                                );
                                              },
                                            ),
                                    ),
                                  ],
                                ),
                              ),

                              // Floating "Today's Panchanga" card (Gowri now, next Rahu Kala, next muhurta)
                              const Positioned(
                                top: 0,
                                left: 20,
                                right: 20,
                                child: PanchangaHomeCard(),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // 3. Profile and Icons (Fixed at top) - MUST BE LAST TO RECEIVE CLICKS
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20.0,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                GestureDetector(
                                  onTap: () =>
                                      setState(() => _selectedIndex = 4),
                                  child: CircleAvatar(
                                    radius: 20,
                                    backgroundColor: Colors.white,
                                    backgroundImage:
                                        (!usePlayStoreDummy &&
                                            user?.photoURL != null)
                                        ? NetworkImage(user!.photoURL!)
                                        : null,
                                    child:
                                        (usePlayStoreDummy ||
                                            user?.photoURL == null)
                                        ? const Icon(
                                            Icons.person,
                                            color: AppColors.primary,
                                          )
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _getGreetingKey().tr(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: Colors.white70,
                                              shadows: [
                                                const Shadow(
                                                  color: Colors.black45,
                                                  blurRadius: 4,
                                                ),
                                              ],
                                            ),
                                      ),
                                      Text(
                                        userName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                              shadows: [
                                                const Shadow(
                                                  color: Colors.black45,
                                                  blurRadius: 4,
                                                ),
                                              ],
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const GoogleTranslateButton(),
                              const SizedBox(width: 14),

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
                                  clipBehavior: Clip.none,
                                  children: [
                                    const Icon(
                                      Icons.shopping_cart_outlined,
                                      size: 26,
                                      color: AppColors.surface,
                                    ),
                                    if (totalCartItems > 0)
                                      Positioned(
                                        right: -4,
                                        top: -4,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary,
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: Text(
                                            '$totalCartItems',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color: AppColors.surface,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 14),
                              GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const ConsultationHistoryScreen(),
                                    ),
                                  );
                                },
                                child: const Icon(
                                  Icons.history,
                                  size: 26,
                                  color: AppColors.surface,
                                ),
                              ),
                              const SizedBox(width: 14),
                              GestureDetector(
                                onTap: () => _handleLogout(context),
                                child: const Icon(
                                  Icons.logout,
                                  size: 24,
                                  color: AppColors.surface,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
      bottomNavigationBar: CustomBottomNavigation(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
      ),
    );
  }
}
