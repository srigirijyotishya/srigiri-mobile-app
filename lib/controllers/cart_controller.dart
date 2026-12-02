import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../services/api_service.dart';
import '../services/cart_service.dart';
import '../services/pending_payment.dart';
import '../utils/payment_security_validator.dart';

// [Chat #20: 1. not satisfied with cart screen ui design 2. add background image 3. cart item should be in one card 4. input tag also not professional, add validation 5. separte ui and logical part 6. add payment gatewaye to purchase instead of whatsapp 7. after payement payment invoice and purchaasing details should be redirect to the admin whatsapp 8. create a table in db & store the purchasing details of this]
class CartController extends ChangeNotifier {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController cityController =
      TextEditingController(text: 'Bengaluru');
  final TextEditingController pincodeController = TextEditingController();

  late final Razorpay _razorpay;
  String? currentRazorpayOrderId;
  String? currentOrderNumber;
  dynamic currentOrderDbId;

  bool isLoading = false;
  bool isPaymentProcessing = false;
  String? errorMessage;
  Map<String, dynamic>? completedOrderData;

  /// Checkout screen, for the full-screen "checking your payment" loader.
  BuildContext? _checkoutContext;

  CartController() {
    _initUserData();
    _initRazorpay();
  }

  void _initUserData() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      if ((user.displayName ?? '').trim().isNotEmpty) {
        nameController.text = user.displayName!.trim();
      }
      if ((user.email ?? '').trim().isNotEmpty) {
        emailController.text = user.email!.trim();
      }
      if ((user.phoneNumber ?? '').trim().isNotEmpty) {
        final digits = user.phoneNumber!.replaceAll(RegExp(r'[^0-9]'), '');
        phoneController.text = digits.length > 10
            ? digits.substring(digits.length - 10)
            : digits;
      }
    }
  }

  void _initRazorpay() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  @override
  void dispose() {
    _razorpay.clear();
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    addressController.dispose();
    cityController.dispose();
    pincodeController.dispose();
    super.dispose();
  }

  // Input Field Validators
  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your full name';
    }
    if (value.trim().length < 2) {
      return 'Name must be at least 2 characters';
    }
    return null;
  }

  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your mobile number';
    }
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(digits)) {
      return 'Enter a valid 10-digit Indian mobile number';
    }
    return null;
  }

  static String? validateAddress(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter complete delivery address';
    }
    if (value.trim().length < 8) {
      return 'Include house/flat, street, and landmark';
    }
    return null;
  }

  static String? validateCity(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter city';
    }
    return null;
  }

  static String? validatePincode(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter PIN code';
    }
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (!RegExp(r'^\d{6}$').hasMatch(digits)) {
      return 'Enter a valid 6-digit PIN code';
    }
    return null;
  }

  /// Initiates Razorpay Payment
  Future<void> initiateCheckout(BuildContext context) async {
    errorMessage = null;

    if (CartService.instance.items.isEmpty) {
      errorMessage = 'Your cart is empty';
      notifyListeners();
      return;
    }

    if (!formKey.currentState!.validate()) {
      return;
    }

    // Security assertion: Prevent SQL injection tokens in checkout fields
    if (!PaymentSecurityValidator.isSqlSafe(nameController.text) ||
        !PaymentSecurityValidator.isSqlSafe(phoneController.text) ||
        !PaymentSecurityValidator.isSqlSafe(emailController.text) ||
        !PaymentSecurityValidator.isSqlSafe(addressController.text) ||
        !PaymentSecurityValidator.isSqlSafe(cityController.text) ||
        !PaymentSecurityValidator.isSqlSafe(pincodeController.text)) {
      errorMessage = 'Forbidden characters or SQL injection tokens detected.';
      notifyListeners();
      return;
    }

    // A previous order that was paid after all (app closed during UPI): show it, don't charge again
    _checkoutContext = context;
    if (await PendingPayment.settleBeforeNewPayment(context, kind: PaymentKind.product)) return;

    isLoading = true;
    notifyListeners();

    try {
      final user = FirebaseAuth.instance.currentUser;
      final cartItems = CartService.instance.items;
      final itemsPayload = cartItems
          .map((i) => {
                'product_id': i.id,
                'product_name': i.name,
                'product_slug': i.slug,
                'quantity': i.quantity,
                'unit_price': i.price,
                'total_price': i.price * i.quantity,
                'image_url': i.image,
              })
          .toList();

      final orderRes = await ApiService.createProductOrder(
        customerName: nameController.text.trim(),
        customerPhone: phoneController.text.trim(),
        customerEmail: emailController.text.trim().isNotEmpty
            ? emailController.text.trim()
            : null,
        shippingAddress: addressController.text.trim(),
        city: cityController.text.trim(),
        state: 'Karnataka',
        pincode: pincodeController.text.trim(),
        userId: user?.uid ?? 'guest_devotee',
        items: itemsPayload,
        deliveryFee: 0.0,
      );

      // Admin / astrologer: the server already created the order as paid (free) — no Razorpay.
      // It appears in the admin panel's Orders to be packed and shipped like any other order.
      if (orderRes?['free'] == true) {
        currentOrderNumber = orderRes!['order_number']?.toString();
        completedOrderData = {
          'order_db_id': orderRes['order_db_id'],
          'order_number': currentOrderNumber,
          'payment_id': 'Free (admin / astrologer)',
          'total_amount': 0,
          'verified': true,
          'customer_name': nameController.text.trim(),
          'customer_phone': phoneController.text.trim(),
          'address':
              '${addressController.text.trim()}, ${cityController.text.trim()} - ${pincodeController.text.trim()}',
        };
        CartService.instance.clearCart();
        return;
      }

      // Everything comes from the server order: the key of the account that created the order,
      // the server-calculated amount and the Razorpay order id. Without a server order there is
      // nothing to pay for (and nothing the backend could verify), so stop here.
      final String razorpayKey = orderRes?['key_id']?.toString() ?? '';
      final String rzpOrderId = orderRes?['razorpay_order_id']?.toString() ?? '';
      final String orderNumber = orderRes?['order_number']?.toString() ?? '';
      final bool isFallback = orderRes?['is_fallback'] == true;
      if (orderRes == null || razorpayKey.isEmpty || orderNumber.isEmpty || (!isFallback && !rzpOrderId.startsWith('order_'))) {
        errorMessage = orderRes?['message']?.toString() ?? 'Could not start the payment. Please check your internet and try again.';
        return;
      }
      final int amountInPaise = int.tryParse(orderRes['amount_paise']?.toString() ?? '') ??
          (CartService.instance.totalPrice * 100).round();

      currentRazorpayOrderId = rzpOrderId;
      currentOrderNumber = orderNumber;
      currentOrderDbId = orderRes['order_db_id'];

      final options = {
        'key': razorpayKey,
        'amount': amountInPaise,
        'name': 'Shrigiri Jyotishya',
        'description': 'Sacred Products Order ($orderNumber)',
        if (rzpOrderId.startsWith('order_')) 'order_id': rzpOrderId,
        'prefill': {
          'contact': phoneController.text.trim(),
          'email': emailController.text.trim().isNotEmpty
              ? emailController.text.trim()
              : (user?.email ?? ''),
          'name': nameController.text.trim(),
        },
        // Phone (and email when given) were already collected in the checkout form:
        // don't ask for them again on Razorpay's "Contact details" page
        'readonly': {
          'contact': phoneController.text.trim().isNotEmpty,
          'email': emailController.text.trim().isNotEmpty,
        },
        'theme': {
          'color': '#C48834',
        },
        'external': {
          'wallets': ['paytm']
        }
      };

      // Kept on the phone until the server confirms it (see PendingPayment)
      if (rzpOrderId.startsWith('order_')) {
        await PendingPayment.saveProduct(
          orderNumber: orderNumber,
          razorpayOrderId: rzpOrderId,
          items: {for (final i in cartItems) i.id: i.quantity},
        );
      }
      _razorpay.open(options);
    } catch (e) {
      errorMessage = 'Failed to initiate payment: $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Handles Payment Success: verifies on the backend and shows the order confirmation
  Future<void> _handlePaymentSuccess(PaymentSuccessResponse response) async {
    isPaymentProcessing = true;
    notifyListeners();

    try {
      final rzpPaymentId = response.paymentId ?? '';
      final rzpOrderId = response.orderId ?? currentRazorpayOrderId ?? '';
      final rzpSignature = response.signature ?? '';

      // Security validation on payment credentials
      if (!PaymentSecurityValidator.isValidPaymentId(rzpPaymentId)) {
        errorMessage = 'Security alert: Invalid Razorpay Payment ID received.';
        isPaymentProcessing = false;
        notifyListeners();
        return;
      }

      if (!PaymentSecurityValidator.isValidOrderId(rzpOrderId)) {
        errorMessage = 'Security alert: Invalid Razorpay Order ID received.';
        isPaymentProcessing = false;
        notifyListeners();
        return;
      }

      // Verify and record purchase in backend database (full-screen loader: don't leave / pay again)
      Future<bool> verifyNow() async {
        final verifyRes = await ApiService.verifyProductPayment(
          razorpayOrderId: rzpOrderId,
          razorpayPaymentId: rzpPaymentId,
          razorpaySignature: rzpSignature,
          orderNumber: currentOrderNumber ?? '',
        );
        if (verifyRes?['success'] == true) return true;
        // Verify did not answer: ask the server twice more whether Razorpay has the money
        for (var i = 0; i < 2; i++) {
          await Future<void>.delayed(const Duration(seconds: 2));
          final r = await ApiService.reconcileProductOrder(orderNumber: currentOrderNumber, razorpayOrderId: rzpOrderId);
          if (r.paid) return true;
        }
        return false;
      }

      final ctx = _checkoutContext;
      final verified = ctx != null && ctx.mounted ? await PendingPayment.withLoader(ctx, verifyNow) : await verifyNow();
      if (verified) {
        await PendingPayment.clear(rzpOrderId);
      } else {
        // Still checked on the next start, but the cart is emptied below: nothing to take out later
        await PendingPayment.saveProduct(orderNumber: currentOrderNumber ?? '', razorpayOrderId: rzpOrderId, items: const {});
      }

      // The order now appears in the admin panel (Orders & Refunds) — no WhatsApp step.
      // If our server could not confirm the payment right now (network), Razorpay's webhook
      // confirms it shortly; the order shows as paid in My Orders once that happens.
      completedOrderData = {
        'order_db_id': currentOrderDbId,
        'order_number': currentOrderNumber,
        'payment_id': rzpPaymentId,
        'total_amount': CartService.instance.totalPrice,
        'verified': verified,
        'customer_name': nameController.text.trim(),
        'customer_phone': phoneController.text.trim(),
        'address':
            '${addressController.text.trim()}, ${cityController.text.trim()} - ${pincodeController.text.trim()}',
      };

      // Clear Cart on successful payment
      CartService.instance.clearCart();
    } catch (e) {
      debugPrint('Error verifying product order payment: $e');
    } finally {
      isPaymentProcessing = false;
      notifyListeners();
    }
  }

  Future<void> _handlePaymentError(PaymentFailureResponse response) async {
    isPaymentProcessing = false;

    // Razorpay can report an error ("Something went wrong") although the UPI payment went through:
    // ask the server (which asks Razorpay) before telling the user it failed.
    final orderId = currentRazorpayOrderId ?? '';
    final ctx = _checkoutContext;
    if (orderId.startsWith('order_') && ctx != null && ctx.mounted) {
      final r = await PendingPayment.confirmWithLoader(ctx, orderId, kind: PaymentKind.product);
      if (r.paid) {
        completedOrderData = {
          'order_db_id': currentOrderDbId,
          'order_number': currentOrderNumber,
          'payment_id': 'Confirmed with Razorpay',
          'total_amount': CartService.instance.totalPrice,
          'verified': true,
          'customer_name': nameController.text.trim(),
          'customer_phone': phoneController.text.trim(),
          'address':
              '${addressController.text.trim()}, ${cityController.text.trim()} - ${pincodeController.text.trim()}',
        };
        CartService.instance.clearCart();
        notifyListeners();
        return;
      }
    }

    errorMessage =
        'Payment cancelled or failed (${response.code}): ${response.message}';
    notifyListeners();
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    debugPrint('External wallet chosen: ${response.walletName}');
  }
}
