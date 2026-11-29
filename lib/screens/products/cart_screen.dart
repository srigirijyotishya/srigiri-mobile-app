import 'package:flutter/material.dart';
import '../../models/product_models.dart';
import '../../services/cart_service.dart';
import '../../controllers/cart_controller.dart';
import '../../utils/app_colors.dart';
import '../../widgets/google_translate_button.dart';
import '../orders/my_orders_screen.dart';

// [Chat #20: 1. not satisfied with cart screen ui design 2. add background image 3. cart item should be in one card 4. input tag also not professional, add validation 5. separte ui and logical part 6. add payment gatewaye to purchase instead of whatsapp 7. after payement payment invoice and purchaasing details should be redirect to the admin whatsapp 8. create a table in db & store the purchasing details of this]
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late final CartController _controller;

  @override
  void initState() {
    super.initState();
    _controller = CartController();
    _controller.addListener(_onControllerChanged);
    CartService.instance.addListener(_onCartChanged);
  }

  @override
  void dispose() {
    CartService.instance.removeListener(_onCartChanged);
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  void _onCartChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final cartItems = CartService.instance.items;
    final totalItems = CartService.instance.totalItems;
    final totalPrice = CartService.instance.totalPrice;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // 1. Full-screen Sacred Background Image
          Positioned.fill(
            child: Image.asset(
              'assets/images/navagrahBG.png',
              fit: BoxFit.cover,
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // 2. Transparent Header Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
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
                      ),
                      Text(
                        'Sacred Cart',
                        style: textTheme.displayMedium,
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const GoogleTranslateButton(),
                          if (cartItems.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () => _confirmClearCart(context),
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: const BoxDecoration(
                                  color: AppColors.surface,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: AppColors.accent,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // 3. Body Content
                Expanded(
                  child: _controller.completedOrderData != null
                      ? _buildOrderSuccessView(context, textTheme)
                      : cartItems.isEmpty
                          ? _buildEmptyCartView(context, textTheme)
                          : SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Error Banner if payment/checkout error occurred
                                  if (_controller.errorMessage != null) ...[
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      margin: const EdgeInsets.only(bottom: 14),
                                      decoration: BoxDecoration(
                                        color: AppColors.errorBg,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: AppColors.accent
                                              .withValues(alpha: 0.4),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.error_outline_rounded,
                                            color: AppColors.accent,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              _controller.errorMessage!,
                                              style: textTheme.bodySmall
                                                  ?.copyWith(
                                                color: AppColors.accent,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],

                                  // [Chat #20: All Cart items consolidated into ONE card]
                                  _buildSingleCartItemsCard(
                                    cartItems,
                                    totalItems,
                                    textTheme,
                                  ),

                                  const SizedBox(height: 16),

                                  // [Chat #20: Professional Input Form with Validation]
                                  _buildCustomerDetailsFormCard(textTheme),

                                  const SizedBox(height: 16),

                                  // Order Summary Card
                                  _buildOrderSummaryCard(
                                    totalItems,
                                    totalPrice,
                                    textTheme,
                                  ),

                                  const SizedBox(height: 18),

                                  // [Chat #20: Razorpay Checkout Button]
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: (_controller.isLoading ||
                                              _controller.isPaymentProcessing)
                                          ? null
                                          : () => _controller
                                              .initiateCheckout(context),
                                      child: _controller.isLoading ||
                                              _controller.isPaymentProcessing
                                          ? Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                const SizedBox(
                                                  width: 18,
                                                  height: 18,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: AppColors.surface,
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Text(
                                                  _controller.isPaymentProcessing
                                                      ? 'Processing Payment...'
                                                      : 'Opening Payment...',
                                                ),
                                              ],
                                            )
                                          : Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                const Icon(
                                                  Icons.lock_outline_rounded,
                                                  size: 18,
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  'Pay ₹${totalPrice.toStringAsFixed(0)} with Razorpay',
                                                ),
                                              ],
                                            ),
                                    ),
                                  ),

                                  const SizedBox(height: 12),

                                  // Security Badges Note
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.security_rounded,
                                        size: 15,
                                        color: AppColors.textMuted,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '100% Secure Razorpay Payment Gateway',
                                        style: textTheme.bodySmall?.copyWith(
                                          color: AppColors.textMuted,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // [Chat #20: Single Consolidated Card for all cart items]
  Widget _buildSingleCartItemsCard(
    List<CartItemModel> items,
    int totalItems,
    TextTheme textTheme,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.shopping_bag_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Cart Items ($totalItems)',
                      style: textTheme.displayMedium?.copyWith(fontSize: 17),
                    ),
                  ],
                ),
                Text(
                  '${items.length} ${items.length == 1 ? 'Product' : 'Products'}',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(color: AppColors.border, height: 1),

            // Item Rows separated by subtle dividers
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: items.length,
              separatorBuilder: (context, index) =>
                  const Divider(color: AppColors.border, height: 16),
              itemBuilder: (context, index) {
                final item = items[index];
                final itemSubtotal = item.price * item.quantity;

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Product Image Thumbnail
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 68,
                        height: 68,
                        color: AppColors.background,
                        child: item.image.isNotEmpty
                            ? Image.network(
                                item.image,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(
                                  Icons.spa_rounded,
                                  color: AppColors.primary,
                                  size: 28,
                                ),
                              )
                            : const Icon(
                                Icons.spa_rounded,
                                color: AppColors.primary,
                                size: 28,
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '₹${item.price.toStringAsFixed(0)} each',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '₹${itemSubtotal.toStringAsFixed(0)}',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Stepper Controls
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildStepButton(
                          icon: Icons.remove,
                          onTap: () {
                            if (item.quantity > 1) {
                              CartService.instance
                                  .updateQuantity(item.id, item.quantity - 1);
                            } else {
                              CartService.instance.removeFromCart(item.id);
                            }
                          },
                        ),
                        Container(
                          width: 32,
                          alignment: Alignment.center,
                          child: Text(
                            '${item.quantity}',
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        _buildStepButton(
                          icon: Icons.add,
                          onTap: () {
                            CartService.instance
                                .updateQuantity(item.id, item.quantity + 1);
                          },
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(
          icon,
          size: 16,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  // [Chat #20: Professional Customer Form with real-time validators]
  Widget _buildCustomerDetailsFormCard(TextTheme textTheme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _controller.formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.local_shipping_outlined,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Delivery & Contact Details',
                    style: textTheme.displayMedium?.copyWith(fontSize: 17),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Enter recipient details for delivery updates',
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 16),

              // Full Name
              _buildTextFormField(
                controller: _controller.nameController,
                label: 'Full Name *',
                hint: 'Enter recipient full name',
                icon: Icons.person_outline_rounded,
                validator: CartController.validateName,
              ),
              const SizedBox(height: 14),

              // Phone Number
              _buildTextFormField(
                controller: _controller.phoneController,
                label: 'Mobile Number *',
                hint: '10-digit mobile number',
                icon: Icons.phone_android_rounded,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                validator: CartController.validatePhone,
              ),
              const SizedBox(height: 14),

              // Email (Optional)
              _buildTextFormField(
                controller: _controller.emailController,
                label: 'Email Address (Optional)',
                hint: 'For invoice receipt email',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 14),

              // Address
              _buildTextFormField(
                controller: _controller.addressController,
                label: 'Complete Delivery Address *',
                hint: 'Flat/House no, building, street, landmark',
                icon: Icons.home_outlined,
                maxLines: 2,
                validator: CartController.validateAddress,
              ),
              const SizedBox(height: 14),

              // City & PIN Code Row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildTextFormField(
                      controller: _controller.cityController,
                      label: 'City *',
                      hint: 'City/Town',
                      icon: Icons.location_city_rounded,
                      validator: CartController.validateCity,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildTextFormField(
                      controller: _controller.pincodeController,
                      label: 'PIN Code *',
                      hint: '6-digit PIN',
                      icon: Icons.pin_drop_outlined,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      validator: CartController.validatePincode,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextFormField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    int? maxLength,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          maxLength: maxLength,
          validator: validator,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textPrimary,
              ),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: AppColors.background,
            hintText: hint,
            hintStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
            counterText: '',
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            prefixIcon: Icon(icon, color: AppColors.primaryDark, size: 20),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.accent),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrderSummaryCard(
    int totalItems,
    double totalPrice,
    TextTheme textTheme,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.receipt_long_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Order Summary',
                  style: textTheme.displayMedium?.copyWith(fontSize: 17),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Subtotal ($totalItems items)',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '₹${totalPrice.toStringAsFixed(0)}',
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Delivery Fee',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.serviceAstrologyBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.gold),
                  ),
                  child: Text(
                    'FREE',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(color: AppColors.border, height: 1),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Amount to Pay',
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '₹${totalPrice.toStringAsFixed(0)}',
                  style: textTheme.displayMedium?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Order success view (the order goes to the admin panel's Orders & Refunds page)
  Widget _buildOrderSuccessView(BuildContext context, TextTheme textTheme) {
    final order = _controller.completedOrderData!;
    final orderNum = order['order_number'] ?? '';
    final paymentId = order['payment_id'] ?? '';
    final total = order['total_amount'] ?? 0;
    final address = order['address'] ?? '';

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(
                color: AppColors.serviceAstrologyBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                size: 48,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Order Placed Successfully!',
              style: textTheme.displayMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              order['verified'] == true
                  ? 'Payment received. We will pack and ship your order soon — track it in My Orders.'
                  : 'Payment received. We are confirming it with the bank; your order will show as paid in My Orders in a few minutes.',
              style: textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),

            // Order Invoice Receipt Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Order Number:', style: textTheme.bodySmall),
                        Text(
                          '$orderNum',
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Payment ID:', style: textTheme.bodySmall),
                        Text(
                          '$paymentId',
                          style: textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total Amount Paid:', style: textTheme.bodySmall),
                        Text(
                          '₹${total is num ? total.toStringAsFixed(0) : total}',
                          style: textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                    if (address.isNotEmpty) ...[
                      const Divider(color: AppColors.border, height: 18),
                      Text(
                        'Delivery Address:',
                        style: textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        address,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 22),

            // Button to View Order Details & Track
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  _controller.completedOrderData = null;
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MyOrdersScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.receipt_long_rounded, size: 20),
                label: const Text('View My Orders & Track'),
              ),
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () {
                  _controller.completedOrderData = null;
                  Navigator.pop(context);
                },
                child: const Text('Continue Shopping'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCartView(BuildContext context, TextTheme textTheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(
                color: AppColors.serviceAstrologyBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                size: 40,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Your Sacred Cart is Empty',
              style: textTheme.displayMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Explore our collection of authentic, consecrated spiritual items and add them to your cart.',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Explore Sacred Products'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmClearCart(BuildContext context) {
    showDialog(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          'Clear Cart?',
          style: Theme.of(context).textTheme.displayMedium,
        ),
        content: Text(
          'Are you sure you want to remove all items from your cart?',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dlgCtx);
              CartService.instance.clearCart();
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }
}
