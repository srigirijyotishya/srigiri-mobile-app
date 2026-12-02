import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/service_price_model.dart';
import '../models/consultation_history_model.dart';
import '../models/invoice_model.dart';
import '../models/horoscope_model.dart';
import '../models/website_content_models.dart';
import '../models/product_models.dart';
import '../models/user_role_model.dart';
import '../models/order_model.dart';
import '../models/force_update_model.dart';
import '../utils/payment_security_validator.dart';
import 'pending_payment.dart';

// [Chat #22: "create a role table in db based on this we will provide admin & user role based access"]

class ApiService {
  static String get baseUrl {
    var url = (dotenv.env['API_URL'] ?? 'http://192.168.1.5/shrigiri/backend/public/api').trim();
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    if (!url.endsWith('/api')) {
      url = '$url/api';
    }
    return url;
  }

  static String get websiteBaseUrl {
    var url = (dotenv.env['BASE_URL'] ??
        'https://eyvrh5uz3e.execute-api.ap-south-1.amazonaws.com/api').trim();
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  // Local fallback memory cache so history & invoices also work seamlessly even if local Wi-Fi IP changes
  static final List<ConsultationHistoryModel> _localHistoryCache = [];
  static final Map<int, InvoiceModel> _localInvoicesCache = {};

  /// Firebase ID token of the signed-in user (null when signed out). The PHP backend uses it
  /// to know who is calling, e.g. "My Orders" returns only the caller's own orders.
  static Future<String?> _idToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    try {
      return await user.getIdToken();
    } catch (e) {
      debugPrint('getIdToken failed: $e');
      return null;
    }
  }

  static Future<Map<String, dynamic>?> _getRequest(String endpoint) async {
    final token = await _idToken();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (token != null) request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      final response = await request.close().timeout(const Duration(seconds: 8));
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return json.decode(body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('API GET error ($endpoint): $e');
    } finally {
      client.close();
    }
    return null;
  }

  static Future<Map<String, dynamic>?> _postRequest(
    String endpoint,
    Map<String, dynamic> payload,
  ) async {
    final token = await _idToken();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final request = await client.postUrl(uri);
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (token != null) request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      request.add(utf8.encode(json.encode(payload)));
      final response = await request.close().timeout(const Duration(seconds: 10));
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return json.decode(body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('API POST error ($endpoint): $e');
    } finally {
      client.close();
    }
    return null;
  }

  /// 1. Fetch all dynamic service prices
  static Future<Map<String, double>> getAllServicePrices() async {
    final res = await _getRequest('/services');
    final Map<String, double> prices = {};
    if (res != null && res['success'] == true && res['data'] is List) {
      for (final item in res['data']) {
        final slug = item['slug']?.toString() ?? '';
        final price = double.tryParse(item['price']?.toString() ?? '0') ?? 0;
        if (slug.isNotEmpty && price > 0) {
          prices[slug] = price;
        }
      }
    }
    return prices;
  }

  /// 2. Fetch dynamic price & Razorpay key for a specific section
  static Future<ServicePriceModel?> getServiceBySlug(String slug) async {
    final res = await _getRequest('/services/$slug');
    if (res != null && res['success'] == true && res['data'] is Map<String, dynamic>) {
      return ServicePriceModel.fromJson(
        res['data'] as Map<String, dynamic>,
        keyId: res['key_id']?.toString(),
      );
    }
    return null;
  }

  /// 3. Create Razorpay Order on Backend
  static Future<Map<String, dynamic>?> createRazorpayOrder({
    required String serviceSlug,
    required String userId,
    required String userName,
    String? userEmail,
    String? userPhone,
    Map<String, dynamic>? consultation,
  }) async {
    // Frontend security checks against SQL injection and malformed inputs
    if (!PaymentSecurityValidator.isSqlSafe(serviceSlug) ||
        !PaymentSecurityValidator.isSqlSafe(userId) ||
        !PaymentSecurityValidator.isSqlSafe(userName) ||
        !PaymentSecurityValidator.isSqlSafe(userEmail) ||
        !PaymentSecurityValidator.isSqlSafe(userPhone)) {
      debugPrint('Security alert: Potential SQL injection detected in service checkout.');
      return null;
    }

    final res = await _postRequest('/payment/create-order', {
      'service_slug': PaymentSecurityValidator.sanitize(serviceSlug, maxLength: 64),
      'user_id': PaymentSecurityValidator.sanitize(userId, maxLength: 128),
      'user_name': PaymentSecurityValidator.sanitize(userName, maxLength: 150),
      'user_email': userEmail != null ? PaymentSecurityValidator.sanitize(userEmail, maxLength: 150) : null,
      'user_phone': userPhone != null ? PaymentSecurityValidator.sanitize(userPhone, maxLength: 20) : null,
      // Question / answer chosen before paying: the server keeps it with the order, so the answer is
      // saved even if the app is closed during UPI and never confirms the payment itself.
      if (consultation != null)
        for (final e in consultation.entries)
          if (e.key.startsWith('question_') || e.key.startsWith('answer_')) e.key: e.value,
    });
    if (res != null && res['success'] == true) {
      return res;
    }
    return null;
  }

  /// Mobile number saved on the signed-in user's account. `ok` is false when the server could not
  /// be asked (so "no number" and "no internet" are not mixed up).
  /// `free`: admin / astrologer, who never pay.
  static Future<({bool ok, String? phone, bool free})> myPhone() async {
    final res = await _getRequest('/me/phone');
    if (res == null || res['success'] != true) return (ok: false, phone: null, free: false);
    final data = res['data'];
    return (ok: true, phone: data is Map ? data['phone']?.toString() : null, free: data is Map && data['free'] == true);
  }

  static Future<bool> saveMyPhone(String phone) async {
    final res = await _postRequest('/me/phone', {'phone': phone});
    return res != null && res['success'] == true;
  }

  /// Body shared by /payment/verify and /payment/reconcile (everything except payment id + signature).
  static Map<String, dynamic> consultationPayload({
    required String razorpayOrderId,
    required String serviceSlug,
    required String userId,
    required String userName,
    String? userEmail,
    String? userPhone,
    required Map<String, dynamic> questionData,
    required int selectedAnswerId,
  }) {
    final qMap = Map<String, dynamic>.from(questionData['question'] as Map? ?? {});
    final answers = List<dynamic>.from(questionData['answers'] as Iterable? ?? const []);
    final matchedAnswer = answers.firstWhere(
      (a) => a is Map && int.tryParse(a['id'].toString()) == selectedAnswerId,
      orElse: () => answers.isNotEmpty ? answers.first : <String, dynamic>{'id': selectedAnswerId},
    );
    return {
      'razorpay_order_id': PaymentSecurityValidator.sanitize(razorpayOrderId, maxLength: 64),
      'service_slug': PaymentSecurityValidator.sanitize(serviceSlug, maxLength: 64),
      'user_id': PaymentSecurityValidator.sanitize(userId, maxLength: 128),
      'user_name': PaymentSecurityValidator.sanitize(userName, maxLength: 150),
      'user_email': userEmail != null ? PaymentSecurityValidator.sanitize(userEmail, maxLength: 150) : null,
      'user_phone': userPhone != null ? PaymentSecurityValidator.sanitize(userPhone, maxLength: 20) : null,
      'question_id': questionData['id'] ?? 1,
      'question_kn': qMap['kn'] ?? '',
      'question_en': qMap['en'] ?? '',
      'question_hi': qMap['hi'] ?? '',
      'answer_id': selectedAnswerId,
      'answer_kn': matchedAnswer['kn'] ?? '',
      'answer_en': matchedAnswer['en'] ?? '',
      'answer_hi': matchedAnswer['hi'] ?? '',
    };
  }

  /// Asks the server whether a consultation order was paid at Razorpay, without the app's
  /// success callback (lost when Android closed the app during UPI). If paid, the server saves
  /// the answer + invoice. `status`: paid | not_paid | not_found | forbidden | unknown.
  static Future<({bool paid, String status, InvoiceModel? invoice})> reconcilePayment(Map<String, dynamic> payload) async {
    final res = await _postRequest('/payment/reconcile', payload);
    if (res == null) return (paid: false, status: 'unknown', invoice: null);
    final paid = res['paid'] == true;
    InvoiceModel? invoice;
    if (res['invoice'] is Map<String, dynamic>) {
      invoice = InvoiceModel.fromJson(res['invoice'] as Map<String, dynamic>);
      _localInvoicesCache[invoice.orderId] = invoice;
    }
    return (paid: paid, status: (res['status'] ?? (paid ? 'paid' : 'unknown')).toString(), invoice: invoice);
  }

  /// Product order whose payment the app could not confirm: the server asks Razorpay and marks
  /// it paid if the money is there. `status`: paid | not_paid | unknown.
  static Future<({bool paid, String status})> reconcileProductOrder({String? orderNumber, String? razorpayOrderId}) async {
    final res = await _postRequest('/products/reconcile', {
      if (orderNumber != null && orderNumber.isNotEmpty) 'order_number': orderNumber,
      if (razorpayOrderId != null && razorpayOrderId.isNotEmpty) 'razorpay_order_id': razorpayOrderId,
    });
    if (res == null) return (paid: false, status: 'unknown');
    final paid = res['paid'] == true;
    return (paid: paid, status: (res['status'] ?? (paid ? 'paid' : 'unknown')).toString());
  }

  /// 4. Verify Payment, Save Question & Answer in History, and Generate Invoice.
  /// Null when the server did not confirm it (never a made-up local invoice).
  static Future<InvoiceModel?> verifyPaymentAndSave({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    required String serviceSlug,
    required String userId,
    required String userName,
    String? userEmail,
    String? userPhone,
    required Map<String, dynamic> questionData,
    required int selectedAnswerId,
  }) async {
    // Security validation against invalid IDs and injection patterns.
    // Free orders of admin / astrologer have a server-made "staff_ord_…" id and no payment id
    // (the server checks the role again from the login token).
    final isStaffFree = RegExp(r'^staff_ord_[a-f0-9]{16}$').hasMatch(razorpayOrderId);
    if (!isStaffFree &&
        (!PaymentSecurityValidator.isValidPaymentId(razorpayPaymentId) ||
            !PaymentSecurityValidator.isValidOrderId(razorpayOrderId))) {
      debugPrint('Security warning: Invalid Payment/Order ID: $razorpayPaymentId / $razorpayOrderId');
      return null;
    }

    if (!PaymentSecurityValidator.isSqlSafe(razorpaySignature) ||
        !PaymentSecurityValidator.isSqlSafe(serviceSlug) ||
        !PaymentSecurityValidator.isSqlSafe(userId) ||
        !PaymentSecurityValidator.isSqlSafe(userName)) {
      debugPrint('Security alert: SQL injection tokens detected in verification payload.');
      return null;
    }

    final payload = {
      ...consultationPayload(
        razorpayOrderId: razorpayOrderId,
        serviceSlug: serviceSlug,
        userId: userId,
        userName: userName,
        userEmail: userEmail,
        userPhone: userPhone,
        questionData: questionData,
        selectedAnswerId: selectedAnswerId,
      ),
      'razorpay_payment_id': PaymentSecurityValidator.sanitize(razorpayPaymentId, maxLength: 64),
      'razorpay_signature': PaymentSecurityValidator.sanitize(razorpaySignature, maxLength: 128),
    };

    final res = await _postRequest('/payment/verify', payload);
    if (res != null && res['success'] == true && res['invoice'] is Map<String, dynamic>) {
      final invoice = InvoiceModel.fromJson(res['invoice'] as Map<String, dynamic>);
      _localInvoicesCache[invoice.orderId] = invoice;
      await PendingPayment.clear(razorpayOrderId);
      return invoice;
    }

    // Verify did not answer (network / server hiccup after the money was taken): ask the server
    // twice more whether Razorpay has the payment.
    if (!isStaffFree) {
      final body = Map<String, dynamic>.from(payload)
        ..remove('razorpay_payment_id')
        ..remove('razorpay_signature');
      for (var i = 0; i < 2; i++) {
        await Future<void>.delayed(const Duration(seconds: 2));
        final r = await reconcilePayment(body);
        if (r.paid && r.invoice != null) {
          await PendingPayment.clear(razorpayOrderId);
          return r.invoice;
        }
      }
    }

    return null;
  }

  /// 5. Fetch User Consultation & Payment History
  static Future<List<ConsultationHistoryModel>> getUserHistory(String userId) async {
    final res = await _getRequest('/history/${Uri.encodeComponent(userId)}');
    if (res != null && res['success'] == true && res['data'] is List) {
      final list = (res['data'] as List)
          .map((item) => ConsultationHistoryModel.fromJson(item as Map<String, dynamic>))
          .toList();
      if (list.isNotEmpty) {
        return list;
      }
    }
    return _localHistoryCache;
  }

  /// 6. Fetch Invoice Details by Order ID
  static Future<InvoiceModel?> getInvoiceByOrderId(int orderId) async {
    final res = await _getRequest('/invoices/$orderId');
    if (res != null && res['success'] == true && res['data'] is Map<String, dynamic>) {
      return InvoiceModel.fromJson(res['data'] as Map<String, dynamic>);
    }
    return _localInvoicesCache[orderId];
  }

  /// 7. Sync Google / Firebase User to MySQL `users` table
  static Future<Map<String, dynamic>?> syncUserWithBackend({
    required String firebaseUid,
    String? googleId,
    required String name,
    required String email,
    bool emailVerified = true,
    String? phone,
    String? photoUrl,
    String preferredLang = 'kn',
  }) async {
    final res = await _postRequest('/auth/sync-user', {
      'firebase_uid': firebaseUid,
      'google_id': googleId,
      'name': name,
      'email': email,
      'email_verified': emailVerified ? 1 : 0,
      'phone': phone,
      'photo_url': photoUrl,
      'preferred_lang': preferredLang,
      'device_type': Platform.isIOS ? 'ios' : 'android',
    });
    if (res != null && res['success'] == true && res['data'] is Map<String, dynamic>) {
      return res['data'] as Map<String, dynamic>;
    }
    return null;
  }

  // ===========================================================================
  // [Chat #20: Sacred Product Orders & Razorpay Checkout APIs]
  // ===========================================================================
  static Future<Map<String, dynamic>?> createProductOrder({
    required String customerName,
    required String customerPhone,
    String? customerEmail,
    required String shippingAddress,
    required String city,
    required String state,
    required String pincode,
    String? userId,
    required List<Map<String, dynamic>> items,
    double deliveryFee = 0.0,
    String? notes,
  }) async {
    // Frontend SQL injection and security validation
    if (!PaymentSecurityValidator.isSqlSafe(customerName) ||
        !PaymentSecurityValidator.isSqlSafe(customerPhone) ||
        !PaymentSecurityValidator.isSqlSafe(customerEmail) ||
        !PaymentSecurityValidator.isSqlSafe(shippingAddress) ||
        !PaymentSecurityValidator.isSqlSafe(city) ||
        !PaymentSecurityValidator.isSqlSafe(state) ||
        !PaymentSecurityValidator.isSqlSafe(pincode) ||
        !PaymentSecurityValidator.isSqlSafe(notes)) {
      debugPrint('Security alert: Potential SQL injection detected in checkout inputs.');
      return null;
    }

    final res = await _postRequest('/products/create-order', {
      'customer_name': PaymentSecurityValidator.sanitize(customerName, maxLength: 150),
      'customer_phone': PaymentSecurityValidator.sanitize(customerPhone, maxLength: 20),
      'customer_email': customerEmail != null ? PaymentSecurityValidator.sanitize(customerEmail, maxLength: 150) : null,
      'shipping_address': PaymentSecurityValidator.sanitize(shippingAddress, maxLength: 500),
      'city': PaymentSecurityValidator.sanitize(city, maxLength: 100),
      'state': PaymentSecurityValidator.sanitize(state, maxLength: 100),
      'pincode': PaymentSecurityValidator.sanitize(pincode, maxLength: 10),
      'user_id': PaymentSecurityValidator.sanitize(userId ?? 'guest_devotee', maxLength: 128),
      'items': items,
      'delivery_fee': deliveryFee,
      'notes': notes != null ? PaymentSecurityValidator.sanitize(notes, maxLength: 500) : null,
    });
    if (res != null && res['success'] == true) {
      return res;
    }
    return null;
  }

  static Future<Map<String, dynamic>?> verifyProductPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    required String orderNumber,
  }) async {
    // Validate IDs and signature before dispatch
    if (!PaymentSecurityValidator.isValidPaymentId(razorpayPaymentId) ||
        !PaymentSecurityValidator.isValidOrderId(razorpayOrderId)) {
      debugPrint('Security warning: Invalid Razorpay ID format in product payment verify: $razorpayPaymentId / $razorpayOrderId');
      return null;
    }

    if (!PaymentSecurityValidator.isSqlSafe(razorpaySignature) ||
        !PaymentSecurityValidator.isSqlSafe(orderNumber)) {
      debugPrint('Security warning: SQL injection tokens in product payment verification payload.');
      return null;
    }

    final res = await _postRequest('/products/verify-payment', {
      'razorpay_order_id': PaymentSecurityValidator.sanitize(razorpayOrderId, maxLength: 64),
      'razorpay_payment_id': PaymentSecurityValidator.sanitize(razorpayPaymentId, maxLength: 64),
      'razorpay_signature': PaymentSecurityValidator.sanitize(razorpaySignature, maxLength: 128),
      'order_number': PaymentSecurityValidator.sanitize(orderNumber, maxLength: 50),
    });
    if (res != null && res['success'] == true) {
      return res;
    }
    return null;
  }

  // Local cache for product orders so user always sees them even if offline
  static final List<ProductOrderRecord> _localOrdersCache = [];

  /// Fetch user's product orders from backend
  static Future<List<ProductOrderRecord>> getUserOrders(String userId) async {
    try {
      final res = await _getRequest('/products/user-orders/$userId');
      if (res != null && res['success'] == true && res['data'] is List) {
        final list = (res['data'] as List)
            .map((item) => ProductOrderRecord.fromJson(
                Map<String, dynamic>.from(item as Map)))
            .toList();

        _localOrdersCache.clear();
        _localOrdersCache.addAll(list);
        return list;
      }
    } catch (e) {
      debugPrint('Error fetching user orders: $e');
    }
    return _localOrdersCache
        .where((o) => o.userId == userId || userId == 'guest_devotee')
        .toList();
  }

  /// Fetch single product order by ID
  static Future<ProductOrderRecord?> getOrderById(int orderId) async {
    try {
      final res = await _getRequest('/products/order/$orderId');
      if (res != null && res['success'] == true && res['data'] is Map) {
        return ProductOrderRecord.fromJson(
            Map<String, dynamic>.from(res['data'] as Map));
      }
    } catch (e) {
      debugPrint('Error fetching order by ID: $e');
    }
    return null;
  }

  // ===========================================================================
  // WEBSITE AWS BACKEND APIs (BASE_URL: eyvrh5uz3e.execute-api.ap-south-1...)
  // ===========================================================================

  static Future<Map<String, dynamic>?> _getWebsiteRequest(String endpoint) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final uri = Uri.parse('$websiteBaseUrl$endpoint');
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(const Duration(seconds: 10));
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return json.decode(body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('Website API GET error ($endpoint): $e');
    } finally {
      client.close();
    }
    return null;
  }

  static const List<ZodiacSignModel> _defaultZodiacSigns = [
    ZodiacSignModel(id: '690eda944f8455faddcc9ef4', zodiacSignName: 'ಮೇಷ', zodiacIcon: '♈', order: 0),
    ZodiacSignModel(id: '690edaa44f8455faddcc9ef9', zodiacSignName: 'ವೃಷಭ', zodiacIcon: '♉', order: 1),
    ZodiacSignModel(id: '690edab04f8455faddcc9efe', zodiacSignName: 'ಮಿಥುನ', zodiacIcon: '♊', order: 2),
    ZodiacSignModel(id: '690edabe4f8455faddcc9f03', zodiacSignName: 'ಕರ್ಕಾಟಕ', zodiacIcon: '♋', order: 3),
    ZodiacSignModel(id: '690edacd4f8455faddcc9f08', zodiacSignName: 'ಸಿಂಹ', zodiacIcon: '♌', order: 4),
    ZodiacSignModel(id: '690edadd4f8455faddcc9f0d', zodiacSignName: 'ಕನ್ಯಾ', zodiacIcon: '♍', order: 5),
    ZodiacSignModel(id: '690edaf34f8455faddcc9f12', zodiacSignName: 'ತುಲಾ', zodiacIcon: '♎', order: 6),
    ZodiacSignModel(id: '690edb034f8455faddcc9f17', zodiacSignName: 'ವೃಶ್ಚಿಕ', zodiacIcon: '♏', order: 7),
    ZodiacSignModel(id: '690edb1b4f8455faddcc9f1c', zodiacSignName: 'ಧನು', zodiacIcon: '♐', order: 8),
    ZodiacSignModel(id: '690edb284f8455faddcc9f21', zodiacSignName: 'ಮಕರ', zodiacIcon: '♑', order: 9),
    ZodiacSignModel(id: '690edb374f8455faddcc9f26', zodiacSignName: 'ಕುಂಭ', zodiacIcon: '♒', order: 10),
    ZodiacSignModel(id: '690edb434f8455faddcc9f2b', zodiacSignName: 'ಮೀನ', zodiacIcon: '♓', order: 11),
  ];

  /// 8. Fetch 12 Zodiac Signs (`GET /zodiacsigns`) — matches `useZodicSigns.ts`
  static Future<List<ZodiacSignModel>> getZodiacSigns() async {
    final res = await _getWebsiteRequest('/zodiacsigns');
    if (res != null && res['data'] is Map) {
      final dataMap = Map<String, dynamic>.from(res['data'] as Map);
      final rawList = dataMap['zodiacSigns'];
      if (rawList is List && rawList.isNotEmpty) {
        final signs = rawList
            .whereType<Map>()
            .map((e) => ZodiacSignModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        signs.sort((a, b) => a.order.compareTo(b.order));
        return signs;
      }
    }
    return _defaultZodiacSigns;
  }

  /// 9. Fetch Weekly Horoscope (`GET /weekly-horoscopes/weekly/{id}/{date}`) — matches `useWeeklyHoroscope.ts`
  static Future<WeeklyHoroscopeModel?> getWeeklyHoroscope(
    String zodiacId, {
    String? date,
  }) async {
    final targetDate =
        date ?? DateTime.now().toIso8601String().split('T').first;

    final res = await _getWebsiteRequest(
      '/weekly-horoscopes/weekly/$zodiacId/$targetDate',
    );

    if (res != null && res['data'] is Map) {
      return WeeklyHoroscopeModel.fromJson(
        Map<String, dynamic>.from(res['data'] as Map),
      );
    }
    return null;
  }

  /// 10. Fetch Website Services (`GET /services`) — matches `useServices.ts`
  static Future<WebsiteServicesData?> getWebsiteServicesData() async {
    final res = await _getWebsiteRequest('/services');
    if (res != null && res['data'] is Map) {
      return WebsiteServicesData.fromJson(
        Map<String, dynamic>.from(res['data'] as Map),
      );
    }
    return null;
  }

  /// 11. Fetch Website About Us (`GET /about-us`) — matches `useAboutUs.ts`
  static Future<AboutUsData?> getAboutUsData() async {
    final res = await _getWebsiteRequest('/about-us');
    if (res != null && res['data'] is Map) {
      return AboutUsData.fromJson(
        Map<String, dynamic>.from(res['data'] as Map),
      );
    }
    return null;
  }

  /// 12. Fetch Active Categories (`GET /categories/active`) — matches `useCategories.ts`
  static Future<List<ProductCategory>> getCategories() async {
    final res = await _getWebsiteRequest('/categories/active');
    if (res != null && res['data'] is List) {
      return (res['data'] as List)
          .whereType<Map>()
          .map((e) => ProductCategory.fromJson(Map<String, dynamic>.from(e)))
          .where((c) => c.catStatus)
          .toList();
    }
    return const [];
  }

  /// 13. Fetch Subcategories (`GET /subcategories`) — matches `useSubCategories.ts`
  static Future<List<ProductSubcategory>> getSubcategories() async {
    final res = await _getWebsiteRequest('/subcategories');
    if (res != null && res['data'] is Map) {
      final dataMap = Map<String, dynamic>.from(res['data'] as Map);
      final rawList = dataMap['subcategories'];
      if (rawList is List) {
        return rawList
            .whereType<Map>()
            .map(
              (e) => ProductSubcategory.fromJson(Map<String, dynamic>.from(e)),
            )
            .where((s) => s.subcatStatus)
            .toList();
      }
    } else if (res != null && res['data'] is List) {
      return (res['data'] as List)
          .whereType<Map>()
          .map((e) => ProductSubcategory.fromJson(Map<String, dynamic>.from(e)))
          .where((s) => s.subcatStatus)
          .toList();
    }
    return const [];
  }

  /// 14. Fetch Products with Filters & Pagination (`GET /products`) — matches `useProducts.ts`
  static Future<ProductsPaginatedData> getProducts({
    int page = 1,
    int limit = 10,
    String? categoryId,
    String? subcategoryId,
    String? search,
    double? minPrice,
    double? maxPrice,
    bool? featured,
    bool? inStock,
    String? labels,
    String? sortBy,
    String? purpose,
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (categoryId != null && categoryId.isNotEmpty && categoryId != 'All') {
      queryParams['categoryId'] = categoryId;
    }
    if (subcategoryId != null &&
        subcategoryId.isNotEmpty &&
        subcategoryId != 'All') {
      queryParams['subcategoryId'] = subcategoryId;
    }
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (minPrice != null && minPrice > 0) {
      queryParams['minPrice'] = minPrice.toInt().toString();
    }
    if (maxPrice != null && maxPrice.isFinite && maxPrice > 0) {
      queryParams['maxPrice'] = maxPrice.toInt().toString();
    }
    if (featured != null) {
      queryParams['featured'] = featured.toString();
    }
    if (inStock == true) {
      queryParams['inStock'] = 'true';
    }
    if (labels != null && labels.isNotEmpty) {
      queryParams['labels'] = labels;
    }
    if (sortBy != null && sortBy.isNotEmpty) {
      queryParams['sortBy'] = sortBy;
    }
    if (purpose != null && purpose.isNotEmpty && purpose != 'All') {
      queryParams['purpose'] = purpose;
    }

    final queryString = Uri(queryParameters: queryParams).query;
    final res = await _getWebsiteRequest('/products?$queryString');
    if (res != null && res['data'] is Map) {
      return ProductsPaginatedData.fromJson(
        Map<String, dynamic>.from(res['data'] as Map),
      );
    } else if (res != null && res['data'] is List) {
      final list = (res['data'] as List)
          .whereType<Map>()
          .map((e) => ProductItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      return ProductsPaginatedData(
        products: list,
        page: page,
        limit: limit,
        total: list.length,
        pages: 1,
      );
    }
    return ProductsPaginatedData(
      products: const [],
      page: page,
      limit: limit,
      total: 0,
      pages: 1,
    );
  }

  /// 15. Fetch Featured Products (`GET /products/featured`) — matches `useProductsFeatured`
  static Future<List<ProductItem>> getProductsFeatured({
    int page = 1,
    int limit = 4,
  }) async {
    final res = await _getWebsiteRequest(
      '/products/featured?page=$page&limit=$limit',
    );
    if (res != null && res['data'] is List) {
      return (res['data'] as List)
          .whereType<Map>()
          .map((e) => ProductItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } else if (res != null && res['data'] is Map) {
      final dataMap = Map<String, dynamic>.from(res['data'] as Map);
      final rawProducts = dataMap['products'];
      if (rawProducts is List) {
        return rawProducts
            .whereType<Map>()
            .map((e) => ProductItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    }
    return const [];
  }

  /// 16. Fetch Product by Slug (`GET /products/slug/${slug}`) — matches `getProductBySlug`
  static Future<ProductItem?> getProductBySlug(String slug) async {
    if (slug.trim().isEmpty) return null;
    final encoded = Uri.encodeComponent(slug.trim());
    final res = await _getWebsiteRequest('/products/slug/$encoded');
    if (res != null && res['data'] is Map) {
      return ProductItem.fromJson(
        Map<String, dynamic>.from(res['data'] as Map),
      );
    }
    return null;
  }

  /// 17. Fetch All Product Slugs (`GET /products/slugs`) — matches `getProductSlugs`
  static Future<List<String>> getProductSlugs() async {
    final res = await _getWebsiteRequest('/products/slugs');
    if (res != null && res['data'] is List) {
      return (res['data'] as List).map((e) => e.toString()).toList();
    }
    return const [];
  }

  /// 18. Fetch Contact Us & Site Settings for WhatsApp Checkout (`cart-page-content.tsx`)
  static Future<WebsiteCheckoutMeta> getWebsiteCheckoutMeta() async {
    String whatsappPhone = '9739304496';
    String canonicalUrl = 'https://srigirijyotishya.com/';

    try {
      final results = await Future.wait([
        _getWebsiteRequest('/contact-us'),
        _getWebsiteRequest('/site-settings'),
      ]);

      final contactRes = results[0];
      if (contactRes != null && contactRes['data'] is Map) {
        final dataMap = Map<String, dynamic>.from(contactRes['data'] as Map);
        final contacts = dataMap['contacts'];
        if (contacts is List) {
          String? phone1;
          bool phone1Status = false;
          String? phone2;
          bool phone2Status = false;

          for (final item in contacts) {
            if (item is Map) {
              final type = item['contactType']?.toString();
              if (type == 'phone') {
                final val = (item['value'] ?? '').toString().trim();
                final status = item['status'] == true;
                final isPrimary = item['isPrimary'] == true;
                if (isPrimary) {
                  phone1 = val;
                  phone1Status = status;
                } else {
                  phone2 = val;
                  phone2Status = status;
                }
              }
            }
          }

          final chosen = phone1Status && phone1 != null && phone1.isNotEmpty
              ? phone1
              : (phone2Status && phone2 != null && phone2.isNotEmpty
                    ? phone2
                    : null);
          if (chosen != null) {
            whatsappPhone = chosen.replaceAll(RegExp(r'[^0-9]'), '');
          }
        }
      }

      final siteRes = results[1];
      if (siteRes != null && siteRes['data'] is Map) {
        final dataMap = Map<String, dynamic>.from(siteRes['data'] as Map);
        final seo = dataMap['seo'];
        if (seo is Map && seo['canonicalUrl'] != null) {
          final url = seo['canonicalUrl'].toString().trim();
          if (url.isNotEmpty) {
            canonicalUrl = url.endsWith('/') ? url : '$url/';
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching checkout meta: $e');
    }

    return WebsiteCheckoutMeta(
      whatsappPhone: whatsappPhone,
      canonicalUrl: canonicalUrl,
    );
  }

  /// 19. Additional Website Endpoints (`services/api.ts`)
  static Future<Map<String, dynamic>?> getSiteSettings() =>
      _getWebsiteRequest('/site-settings');

  static Future<Map<String, dynamic>?> getAboutUs() =>
      _getWebsiteRequest('/about-us');

  static Future<Map<String, dynamic>?> getWebsiteServices() =>
      _getWebsiteRequest('/services');

  static Future<Map<String, dynamic>?> getContactDetails() =>
      _getWebsiteRequest('/contact-us');

  // ===========================================================================
  // [Chat #22: "create a role table in db based on this we will provide admin & user role based access"]
  // ===========================================================================
  /// Fetch user's current role and profile privileges
  static Future<UserProfile?> getUserRole(String firebaseUid) async {
    final res = await _getRequest('/users/$firebaseUid/role');
    if (res != null && res['success'] == true && res['data'] is Map<String, dynamic>) {
      return UserProfile.fromJson(res['data'] as Map<String, dynamic>);
    }
    return null;
  }

  /// Full profile row (name, dob, birth_time, birth_place, gender, phone, ...) used to pre-fill booking forms.
  static Future<Map<String, dynamic>?> getUserDetails(String firebaseUid) async {
    final res = await _getRequest('/users/${Uri.encodeComponent(firebaseUid)}');
    if (res != null && res['success'] == true && res['data'] is Map<String, dynamic>) {
      return res['data'] as Map<String, dynamic>;
    }
    return null;
  }

  /// List all available roles in the system
  static Future<List<UserRoleModel>> getRoles() async {
    final res = await _getRequest('/roles');
    if (res != null && res['success'] == true && res['data'] is List) {
      return (res['data'] as List)
          .map((r) => UserRoleModel.fromJson(r as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  /// Admin operation: Assign role to user
  static Future<bool> assignUserRole({
    required String targetEmail,
    required String roleName,
    String? adminUid,
  }) async {
    final body = <String, dynamic>{
      'target_email': targetEmail,
      'role_name': roleName,
    };
    if (adminUid != null) {
      body['admin_uid'] = adminUid;
    }
    final res = await _postRequest('/admin/assign-role', body);
    return res != null && res['success'] == true;
  }

  /// [Chat #24: Get Force Update and App Version configuration from MySQL database]
  static Future<ForceUpdateModel?> getForceUpdateConfig({String platform = 'android'}) async {
    try {
      final res = await _getRequest('/app-version?platform=$platform');
      if (res != null && res['success'] == true && res['data'] != null) {
        return ForceUpdateModel.fromJson(res['data'] as Map<String, dynamic>);
      }
    } catch (e) {
      debugPrint('[ApiService] Error fetching app version & update config: $e');
    }
    return null;
  }

  /// "Become an Astrologer": asks the backend for a short-lived signed link (using the
  /// Firebase ID token) and returns the full web form URL, or null on failure.
  /// The token goes in the URL fragment (#t=...), so it is never sent to any server or log.
  static Future<Uri?> getAstrologerApplyUrl() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final idToken = await user.getIdToken();
      if (idToken == null) return null;

      final request = await client.postUrl(Uri.parse('$baseUrl/astrologer/web-link'));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $idToken');
      final response = await request.close().timeout(const Duration(seconds: 10));
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        debugPrint('Astrologer web link failed (${response.statusCode}): $body');
        return null;
      }

      final data = (json.decode(body) as Map<String, dynamic>)['data'] as Map<String, dynamic>?;
      final token = data?['token'] as String?;
      if (token == null || token.isEmpty) return null;

      // baseUrl ends with /api; the form lives next to it at /become-astrologer/
      final siteRoot = baseUrl.substring(0, baseUrl.length - '/api'.length);
      final path = (data?['path'] as String?) ?? '/become-astrologer/';
      return Uri.parse('$siteRoot$path#t=${Uri.encodeComponent(token)}');
    } catch (e) {
      debugPrint('Astrologer web link error: $e');
      return null;
    } finally {
      client.close();
    }
  }
}

