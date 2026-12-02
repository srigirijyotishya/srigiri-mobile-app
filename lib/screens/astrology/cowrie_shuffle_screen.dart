import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/invoice_model.dart';
import '../../services/api_service.dart';
import '../../services/pending_payment.dart';
import '../../utils/payment_contact.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_button_content.dart';
import '../../widgets/google_translate_button.dart';
import '../../utils/payment_security_validator.dart';
import '../history/consultation_history_screen.dart';
import 'navagraha_result_screen.dart';

class CowrieShuffleScreen extends StatefulWidget {
  final Map<String, dynamic> questionData;

  const CowrieShuffleScreen({
    super.key,
    required this.questionData,
  });

  @override
  State<CowrieShuffleScreen> createState() => _CowrieShuffleScreenState();
}

class _CowrieShuffleScreenState extends State<CowrieShuffleScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _shuffleController;
  late Animation<double> _animation;

  // 9 Shell states (true = open / mukha, false = close / angata)
  // Initially set a realistic mix of open and closed shells like in the reference image
  List<bool> _shellIsOpen = [
    true, false, true,
    false, true, false,
    true, false, true,
  ];

  // Shell rotations (angles in radians)
  List<double> _shellRotations = List.filled(9, 0.0);

  bool _isShuffling = false;
  bool _hasShuffled = false;
  int _openCount = 5;

  // Dynamic price & Razorpay key fetched from backend
  double _dynamicPrice = 10.0;
  String? _backendKeyId;
  String _currentRazorpayOrderId = '';
  bool _isProcessingPayment = false;

  final Random _random = Random();
  late Razorpay _razorpay;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);

    _fetchDynamicPricing();

    // Clear image cache so newly swapped assets are decoded freshly
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();

    _shuffleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _animation = CurvedAnimation(
      parent: _shuffleController,
      curve: Curves.easeInOutCubic,
    );

    _shuffleController.addListener(() {
      if (_isShuffling) {
        // While shuffling, periodically jitter shell orientations
        if ((_shuffleController.value * 20).floor() % 2 == 0) {
          // Rapid haptic vibration ticks
          if (_shuffleController.value > 0.1 && _shuffleController.value < 0.9) {
            HapticFeedback.selectionClick();
          }
        }
      }
    });

    _shuffleController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _onShuffleComplete();
      }
    });
  }

  Future<void> _fetchDynamicPricing() async {
    final service = await ApiService.getServiceBySlug('navagraha_chintamani');
    if (service != null && mounted) {
      setState(() {
        _dynamicPrice = service.price;
        if (service.keyId.isNotEmpty) {
          _backendKeyId = service.keyId;
        }
      });
    }
  }

  @override
  void dispose() {
    _razorpay.clear();
    _shuffleController.dispose();
    super.dispose();
  }

  Future<void> _initiatePayment() async {
    if (_isProcessingPayment) return;
    HapticFeedback.selectionClick();

    // A previous payment that went through after all: show it instead of charging again
    if (await PendingPayment.settleBeforeNewPayment(context)) return;
    if (!mounted) return;

    setState(() => _isProcessingPayment = true);

    // Mobile number first (asked once, saved on the account; '' for admin / astrologer), so that
    // cancelling it leaves no unpaid order behind and the order carries the number.
    final phone = await PaymentContact.ensurePhone(context);
    if (!mounted) return;
    if (phone == null) {
      setState(() => _isProcessingPayment = false);
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    final userId = user?.uid ?? 'guest_user';
    final userName = user?.displayName ?? 'Devotee';
    final userPhone = phone.isEmpty ? user?.phoneNumber : phone;

    // 1. Create Order on Backend (fetches live dynamic price & Razorpay Order ID)
    final orderRes = await ApiService.createRazorpayOrder(
      serviceSlug: 'navagraha_chintamani',
      userId: userId,
      userName: userName,
      userEmail: user?.email,
      userPhone: userPhone,
      consultation: ApiService.consultationPayload(
        razorpayOrderId: '',
        serviceSlug: 'navagraha_chintamani',
        userId: userId,
        userName: userName,
        questionData: widget.questionData,
        selectedAnswerId: _finalAnswerId(),
      ),
    );

    if (mounted) {
      setState(() => _isProcessingPayment = false);
    }

    // Admin / astrologer: the server made a free order — no Razorpay, show the answer directly
    if (orderRes?['free'] == true) {
      await _completeConsultation(orderId: orderRes!['razorpay_order_id'].toString(), paymentId: '', signature: '', free: true);
      return;
    }

    if (!mounted) return;

    // Pay only against a server order, with the key of the account that created it
    // (no client-side key / amount fallbacks: the backend could not verify such a payment).
    final String keyId = orderRes?['key_id']?.toString() ?? _backendKeyId ?? '';
    if (orderRes == null || keyId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(orderRes?['message']?.toString() ?? 'Could not start the payment. Please check your internet and try again.')),
        );
      }
      return;
    }

    final int amountPaise = orderRes['amount_paise'] != null
        ? (int.tryParse(orderRes['amount_paise'].toString()) ?? (_dynamicPrice * 100).round())
        : (_dynamicPrice * 100).round();

    if (orderRes['amount'] != null) {
      _dynamicPrice = double.tryParse(orderRes['amount'].toString()) ?? _dynamicPrice;
    }

    final String rzpOrderId = orderRes['razorpay_order_id']?.toString() ?? '';
    final bool isFallbackOrder = orderRes['is_fallback'] == true;
    _currentRazorpayOrderId = rzpOrderId;

    var options = <String, dynamic>{
      'key': keyId,
      'amount': amountPaise,
      'name': 'Shrigiri Jyotishya',
      'description': 'Navagraha Chintamani Divine Guidance',
      'timeout': 300,
      ...PaymentContact.checkoutOptions(phone),
      'theme': {
        'color': '#FFA500',
      },
      'external': {
        'wallets': ['paytm']
      }
    };

    // Pass official Razorpay order_id when created via Razorpay server API
    if (rzpOrderId.isNotEmpty && !isFallbackOrder && rzpOrderId.startsWith('order_')) {
      options['order_id'] = rzpOrderId;
      // Kept on the phone until the server confirms it: if Android closes the app during UPI,
      // the answer is still saved / shown once the payment is confirmed with Razorpay.
      await PendingPayment.save(ApiService.consultationPayload(
        razorpayOrderId: rzpOrderId,
        serviceSlug: 'navagraha_chintamani',
        userId: userId,
        userName: userName,
        userEmail: user?.email,
        userPhone: userPhone,
        questionData: widget.questionData,
        selectedAnswerId: _finalAnswerId(),
      ));
    }

    try {
      _razorpay.open(options);
    } catch (e) {
      debugPrint('Error opening Razorpay: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment Error: $e')),
        );
      }
    }
  }

  Future<void> _handlePaymentSuccess(PaymentSuccessResponse response) => _completeConsultation(
        orderId: response.orderId ?? _currentRazorpayOrderId,
        paymentId: response.paymentId ?? '',
        signature: response.signature ?? '',
        free: false,
      );

  /// After a Razorpay payment, or straight away for admin / astrologer (free): save the question,
  /// answer and invoice on the server, then show the result.
  Future<void> _completeConsultation({
    required String orderId,
    required String paymentId,
    required String signature,
    required bool free,
  }) async {
    HapticFeedback.heavyImpact();

    final rzpPaymentId = paymentId;
    final rzpOrderId = orderId;

    if (!free && !PaymentSecurityValidator.isValidPaymentId(rzpPaymentId)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Security alert: Invalid Payment ID format.')),
        );
      }
      return;
    }

    final finalAnswerId = _finalAnswerId();

    final user = FirebaseAuth.instance.currentUser;
    final verify = ApiService.verifyPaymentAndSave(
      razorpayOrderId: rzpOrderId,
      razorpayPaymentId: rzpPaymentId,
      razorpaySignature: signature,
      serviceSlug: 'navagraha_chintamani',
      userId: user?.uid ?? 'guest_user',
      userName: user?.displayName ?? 'Devotee',
      userEmail: user?.email,
      userPhone: user?.phoneNumber,
      questionData: widget.questionData,
      selectedAnswerId: finalAnswerId,
    );
    // Paid: a full-screen loader while the server confirms (the user must not leave or pay again)
    final invoice = free || !mounted ? await verify : await PendingPayment.withLoader(context, () => verify);

    if (mounted && invoice == null) {
      // Not confirmed by the server: never claim "verified". The order stays pending on the phone.
      await PendingPayment.showNotConfirmed(context, free: free);
      return;
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(free ? 'No payment needed (admin / astrologer). Answer saved.' : 'Payment Verified! Question, Answer & Invoice Saved.'),
        ),
      );
      _navigateToResult(invoice: invoice);
    }
  }

  /// Answer for the number of open shells (wrapped into the available answers).
  int _finalAnswerId() {
    final answers = (widget.questionData['answers'] as List<dynamic>?) ?? [];
    var id = _openCount;
    if (answers.isNotEmpty && id > answers.length) {
      id = ((id - 1) % answers.length) + 1;
    }
    return id;
  }

  Future<void> _handlePaymentError(PaymentFailureResponse response) async {
    HapticFeedback.vibrate();
    if (!mounted) return;

    // Razorpay can report an error ("Something went wrong") although the UPI payment went through.
    // Ask the server (which asks Razorpay) before telling the user it failed.
    final orderId = _currentRazorpayOrderId;
    if (orderId.startsWith('order_')) {
      final r = await PendingPayment.confirmWithLoader(context, orderId);
      if (!mounted) return;
      if (r.paid) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment received! Question, Answer & Invoice Saved.')),
        );
        _navigateToResult(invoice: r.invoice);
        return;
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment Failed: ${response.message ?? "Cancelled"}'),
        ),
      );
    }
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('External Wallet: ${response.walletName}')),
      );
    }
  }

  void _startShuffle() {
    if (_isShuffling) return;

    HapticFeedback.mediumImpact();
    setState(() {
      _isShuffling = true;
    });

    _shuffleController.forward(from: 0.0);
  }

  void _onShuffleComplete() {
    final answers = (widget.questionData['answers'] as List<dynamic>?) ?? [];
    final maxAnswers = answers.isNotEmpty ? answers.length : 9;

    // Organic authentic cowrie toss:
    // In Vedic divination (Navagraha Chintamani), cowrie shells tossed onto a platter
    // follow a natural binomial distribution where a balanced mix (3 to 6 open) is most common.
    int targetOpenCount;
    if (maxAnswers < 8) {
      targetOpenCount = _random.nextInt(maxAnswers) + 1;
    } else {
      // Natural binomial toss for 8-9 shells
      final roll = List.generate(9, (_) => _random.nextBool()).where((s) => s).length;
      targetOpenCount = roll == 0 ? (_random.nextInt(3) + 1) : min(roll, maxAnswers);
    }

    // Distribute the open shells randomly across the 9 board slots
    List<bool> newStates = List.filled(9, false);
    List<int> indices = List.generate(9, (i) => i)..shuffle(_random);

    for (int i = 0; i < targetOpenCount; i++) {
      newStates[indices[i]] = true;
    }

    // Set subtle organic tilt angles for natural settled look (-15 to +15 deg)
    List<double> newRotations = List.generate(
      9,
      (_) => (_random.nextDouble() - 0.5) * 0.45,
    );

    HapticFeedback.heavyImpact();

    setState(() {
      _shellIsOpen = newStates;
      _shellRotations = newRotations;
      _openCount = targetOpenCount;
      _isShuffling = false;
      _hasShuffled = true;
    });
  }

  void _navigateToResult({InvoiceModel? invoice}) {
    HapticFeedback.selectionClick();
    final finalAnswerId = _finalAnswerId();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NavagrahaResultScreen(
          questionData: widget.questionData,
          selectedAnswerId: finalAnswerId,
          invoice: invoice,
          orderId: invoice?.orderId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String lang = context.locale.languageCode;
    if (!['kn', 'en', 'hi'].contains(lang)) {
      lang = 'kn';
    }

    // Localized texts matching reference design
    final titleTexts = {
      'kn': 'ನವಗ್ರಹ ಚಿಂತಾಮಣಿ',
      'en': 'Navagraha Chintamani',
      'hi': 'नवग्रह चिंतामणि',
    };
    final subtitleTexts = {
      'kn': 'ಪವಿತ್ರ ಕವಡೆಗಳ ಮೂಲಕ ದೈವಿಕ ಮಾರ್ಗದರ್ಶನ ಪಡೆಯಿರಿ',
      'en': 'Seek divine guidance through sacred cowrie shells',
      'hi': 'पवित्र कौड़ियों के माध्यम से दैवीय मार्गदर्शन प्राप्त करें',
    };
    final initialInstruction = {
      'kn': 'ಕವಡೆಗಳನ್ನು ಕಲೆಸಿ ನಿಮ್ಮ ಮಾರ್ಗದರ್ಶನ ಪಡೆಯಲು ಗುಂಡಿಯನ್ನು ಒತ್ತಿ.',
      'en': 'Tap the button to shuffle the cowrie shells and receive your guidance.',
      'hi': 'कौड़ियों को मिलाने और मार्गदर्शन प्राप्त करने के लिए बटन दबाएँ।',
    };
    final shufflingInstruction = {
      'kn': 'ಪವಿತ್ರ ಕವಡೆಗಳನ್ನು ಕಲೆಸಲಾಗುತ್ತಿದೆ...',
      'en': 'The sacred shells are being shuffled...',
      'hi': 'पवित्र कौड़ियों को मिलाया जा रहा है...',
    };
    final settledInstruction = {
      'kn': '$_openCount ಕವಡೆಗಳು ತೆರೆದಿವೆ! ಫಲಿತಾಂಶ ನೋಡಲು ಕವಡೆಯನ್ನು ಮುಟ್ಟಿ.',
      'en': '$_openCount shells opened! Select a shell to reveal your guidance.',
      'hi': '$_openCount कौड़ियाँ खुली हैं! फलादेश देखने के लिए किसी कौड़ी को छुएँ।',
    };
    final shuffleBtnText = {
      'kn': _hasShuffled ? 'ಮತ್ತೆ ಕಲೆಸಿ' : 'ಕವಡೆಗಳನ್ನು ಕಲೆಸಿ',
      'en': _hasShuffled ? 'Shuffle Again' : 'Shuffle Shells',
      'hi': _hasShuffled ? 'फिर से मिलाएँ' : 'कौड़ियों को मिलाएँ',
    };
    final priceStr = _dynamicPrice.toStringAsFixed(
      _dynamicPrice == _dynamicPrice.roundToDouble() ? 0 : 2,
    );
    final viewResultBtnText = {
      'kn': 'ದೈವಿಕ ಫಲಿತಾಂಶ ನೋಡಿ (₹$priceStr)',
      'en': 'Reveal Guidance (₹$priceStr)',
      'hi': 'फलादेश देखें (₹$priceStr)',
    };

    return Scaffold(
      body: Stack(
        children: [
          // Background Image
          Positioned.fill(
            child: Image.asset(
              'assets/images/navagrahBG.png',
              fit: BoxFit.cover,
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Top App Bar
                Padding(
                  padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 8.0),
                  child: Row(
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
                            Icons.arrow_back_ios_new,
                            size: 18,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const GoogleTranslateButton(),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const ConsultationHistoryScreen(),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: const BoxDecoration(
                                color: AppColors.surface,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.history,
                                size: 20,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: Column(
                    children: [
                      // Header Section (— ॐ —)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(width: 24, height: 1.2, color: AppColors.primary),
                          const SizedBox(width: 8),
                          const Text(
                            "ॐ",
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(width: 24, height: 1.2, color: AppColors.primary),
                        ],
                      ),
                      const SizedBox(height: 4),

                      Text(
                        titleTexts[lang] ?? titleTexts['kn']!,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.displayLarge?.copyWith(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDark,
                            ),
                      ),
                      const SizedBox(height: 2),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Text(
                          subtitleTexts[lang] ?? subtitleTexts['kn']!,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Instruction Pill Card (with lotus icon)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFBF4E7),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFEEDAC0), width: 1),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.local_florist,
                                color: AppColors.gold,
                                size: 18,
                              ),
                              const SizedBox(height: 6),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                child: Text(
                                  _isShuffling
                                      ? (shufflingInstruction[lang] ?? shufflingInstruction['kn']!)
                                      : (_hasShuffled
                                          ? (settledInstruction[lang] ?? settledInstruction['kn']!)
                                          : (initialInstruction[lang] ?? initialInstruction['kn']!)),
                                  key: ValueKey<String>(
                                    _isShuffling
                                        ? 'shuffling'
                                        : (_hasShuffled ? 'settled' : 'initial'),
                                  ),
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        height: 1.3,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Wooden Plate with 9 Cowries (Interactive Canvas)
                      Expanded(
                        child: Center(
                          child: _buildWoodenCowriePlatter(),
                        ),
                      ),

                      // Bottom Action Buttons
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_hasShuffled) ...[
                              // Reveal Result Button
                              SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: ElevatedButton(
                                  onPressed: _initiatePayment,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                  ),
                                  child: AppButtonContent(
                                    icon: const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
                                    label: Text(
                                      viewResultBtnText[lang] ?? viewResultBtnText['kn']!,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                            ],

                            // Shuffle Button
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: _hasShuffled
                                  ? OutlinedButton(
                                      onPressed: _isShuffling ? null : _startShuffle,
                                      style: OutlinedButton.styleFrom(
                                        alignment: Alignment.center,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(30),
                                        ),
                                      ),
                                      child: AppButtonContent(
                                        icon: const Icon(
                                          Icons.sync,
                                          color: AppColors.primary,
                                          size: 20,
                                        ),
                                        label: Text(
                                          shuffleBtnText[lang] ?? shuffleBtnText['kn']!,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                        ),
                                      ),
                                    )
                                  : Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(30),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.primary.withValues(alpha: 0.35),
                                            blurRadius: 14,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: ElevatedButton(
                                        onPressed: _isShuffling ? null : _startShuffle,
                                        style: ElevatedButton.styleFrom(
                                          alignment: Alignment.center,
                                          backgroundColor: AppColors.primary,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(30),
                                          ),
                                        ),
                                        child: AppButtonContent(
                                          icon: const Icon(Icons.sync, color: Colors.white, size: 22),
                                          label: Text(
                                            shuffleBtnText[lang] ?? shuffleBtnText['kn']!,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                          ),
                                        ),
                                      ),
                                    ),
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
        ],
      ),
    );
  }

  Widget _buildWoodenCowriePlatter() {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Platter size based on available screen width & height
        final platterSize = min(constraints.maxWidth - 24, constraints.maxHeight - 10);

        return Container(
          width: platterSize,
          height: platterSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            // Rich circular wooden grain gradient
            gradient: const RadialGradient(
              center: Alignment(0.0, -0.1),
              radius: 0.9,
              colors: [
                Color(0xFF8B5328), // Warm cedar/walnut center
                Color(0xFF6B3A17),
                Color(0xFF4E250A),
                Color(0xFF331504), // Dark burnished rim
              ],
              stops: [0.0, 0.45, 0.8, 1.0],
            ),
            border: Border.all(color: const Color(0xFF281003), width: 6),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.15),
                blurRadius: 16,
                spreadRadius: 2,
              ),
            ],
          ),
          child: ClipOval(
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Inner wood ring border
                Container(
                  width: platterSize - 20,
                  height: platterSize - 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF9E653A).withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                  ),
                ),

                // Animated Golden Swirl & Sparkle Painter (Active during shuffle)
                if (_isShuffling)
                  AnimatedBuilder(
                    animation: _shuffleController,
                    builder: (context, child) {
                      return CustomPaint(
                        size: Size(platterSize, platterSize),
                        painter: _SwirlSparksPainter(
                          progress: _shuffleController.value,
                        ),
                      );
                    },
                  ),

                // 9 Cowrie Shells
                AnimatedBuilder(
                  animation: _animation,
                  builder: (context, child) {
                    return SizedBox(
                      width: platterSize,
                      height: platterSize,
                      child: Stack(
                        children: List.generate(9, (index) {
                          return _buildCowrieShellWidget(index, platterSize);
                        }),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCowrieShellWidget(int index, double platterSize) {
    // 3x3 Grid center positions (relative to platter center)
    final row = index ~/ 3;
    final col = index % 3;

    // Grid spacing (centered on board)
    final double stepX = platterSize * 0.28;
    final double stepY = platterSize * 0.27;
    final double gridStartX = (platterSize / 2) - stepX;
    final double gridStartY = (platterSize / 2) - stepY;

    final targetX = gridStartX + (col * stepX);
    final targetY = gridStartY + (row * stepY);

    double currentX = targetX;
    double currentY = targetY;
    double currentAngle = _shellRotations[index];
    bool currentOpen = _shellIsOpen[index];

    if (_isShuffling) {
      final t = _shuffleController.value;
      // Swirling trajectory around the center
      final centerX = platterSize / 2;
      final centerY = platterSize / 2;

      // Each shell has a unique orbital radius and phase offset
      final orbitRadius = (platterSize * 0.22) + ((index % 3) * 16.0);
      final speedMultiplier = 2.5 + (index * 0.2);
      final phase = index * (2 * pi / 9);

      final swirlAngle = phase + (t * speedMultiplier * 2 * pi);

      // Interpolate between grid position and swirling orbit
      final swirlX = centerX + orbitRadius * cos(swirlAngle);
      final swirlY = centerY + orbitRadius * sin(swirlAngle) * 0.75; // Elliptical perspective

      // Swirl blend in & out
      final blend = sin(t * pi);
      currentX = targetX * (1 - blend) + swirlX * blend;
      currentY = targetY * (1 - blend) + swirlY * blend;

      // Dynamic tumbling rotation
      currentAngle = swirlAngle + (t * 4 * pi);

      // Rapid open/close flipping while in mid-air
      currentOpen = ((t * 12 + index).floor() % 2 == 0);
    }

    final shellWidth = platterSize * 0.21;
    final shellHeight = platterSize * 0.26;

    final imagePath = currentOpen
        ? 'assets/images/cowrie_open.png'
        : 'assets/images/cowrie_close.png';

    return Positioned(
      left: currentX - (shellWidth / 2),
      top: currentY - (shellHeight / 2),
      child: GestureDetector(
        onTap: () {
          if (_hasShuffled && !_isShuffling) {
            _initiatePayment();
          } else if (!_isShuffling) {
            _startShuffle();
          }
        },
        child: Transform.rotate(
          angle: currentAngle,
          child: Container(
            width: shellWidth,
            height: shellHeight,
            alignment: Alignment.center,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Soft contact shadow on the wooden board
                Positioned(
                  bottom: 2,
                  child: Container(
                    width: shellWidth * 0.75,
                    height: shellHeight * 0.25,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(shellWidth),
                    ),
                  ),
                ),
                // Crisp Cowrie PNG image
                Image.asset(
                  imagePath,
                  width: shellWidth,
                  height: shellHeight,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Custom painter to draw the glowing golden swirl light trail and sparks
class _SwirlSparksPainter extends CustomPainter {
  final double progress;

  _SwirlSparksPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.32;

    final paintSwirl = Paint()
      ..color = const Color(0xFFFFD54F).withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 4);

    final paintGlow = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    // Draw elliptical swirling trails
    for (int i = 0; i < 3; i++) {
      final startAngle = (progress * 4 * pi) + (i * 2 * pi / 3);
      final sweepAngle = pi * 0.8;

      final rect = Rect.fromCenter(
        center: center,
        width: radius * 2 - (i * 24),
        height: (radius * 2 - (i * 24)) * 0.78,
      );

      canvas.drawArc(rect, startAngle, sweepAngle, false, paintGlow);
      canvas.drawArc(rect, startAngle, sweepAngle, false, paintSwirl);
    }

    // Draw little golden spark particles
    final sparkPaint = Paint()..color = const Color(0xFFFFF9C4);
    final random = Random(42);

    for (int j = 0; j < 14; j++) {
      final sparkAngle = (progress * 5 * pi) + (j * 2 * pi / 14);
      final r = (radius * 0.4) + (random.nextDouble() * radius * 0.6);
      final sparkX = center.dx + (r * cos(sparkAngle));
      final sparkY = center.dy + (r * sin(sparkAngle) * 0.78);

      canvas.drawCircle(
        Offset(sparkX, sparkY),
        1.5 + (random.nextDouble() * 2),
        sparkPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SwirlSparksPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
