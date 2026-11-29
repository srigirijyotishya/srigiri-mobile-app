/// Payment Security Validator
/// Provides client-side defense against SQL injection, malformed payment IDs,
/// signature tampering, and unauthorized data modification.
class PaymentSecurityValidator {
  static final RegExp _paymentIdRegex = RegExp(r'^pay_[a-zA-Z0-9]{10,40}$');
  static final RegExp _orderIdRegex = RegExp(r'^(order_[a-zA-Z0-9]{10,40}|local_ord_[a-zA-Z0-9_]{10,40})$');
  static final RegExp _signatureRegex = RegExp(r'^[a-fA-F0-9]{64}$');
  static final RegExp _phoneRegex = RegExp(r'^\+?[0-9]{7,16}$');
  static final RegExp _emailRegex = RegExp(r'^[\w\.-]+@([\w-]+\.)+[\w-]{2,8}$');

  // Forbidden SQL injection patterns
  static final List<RegExp> _sqlInjectionPatterns = [
    RegExp(r'\b(SELECT|INSERT|UPDATE|DELETE|DROP|ALTER|CREATE|TRUNCATE|EXEC|EXECUTE)\b', caseSensitive: false),
    RegExp(r'\b(UNION\s+ALL|UNION\s+SELECT|BENCHMARK|SLEEP|INFORMATION_SCHEMA)\b', caseSensitive: false),
    RegExp(r'(--|#|\/\*|\*\/)'),
    RegExp(r'''('|"|;|\\)'''),
    RegExp(r'\bOR\s+\d+=\d+', caseSensitive: false),
    RegExp(r'\bAND\s+\d+=\d+', caseSensitive: false),
  ];

  /// Checks if a string contains any SQL injection patterns.
  /// Returns true if the string is safe (no SQL injection tokens).
  static bool isSqlSafe(String? input) {
    if (input == null || input.trim().isEmpty) return true;
    for (final pattern in _sqlInjectionPatterns) {
      if (pattern.hasMatch(input)) {
        return false;
      }
    }
    return true;
  }

  /// Strictly validates Razorpay Payment ID format (e.g. pay_TnBTjDWsS9FmV9)
  static bool isValidPaymentId(String? paymentId) {
    if (paymentId == null) return false;
    final clean = paymentId.trim();
    return _paymentIdRegex.hasMatch(clean);
  }

  /// Strictly validates Razorpay Order ID format (e.g. order_TnBTb6Eshed43i)
  static bool isValidOrderId(String? orderId) {
    if (orderId == null) return false;
    final clean = orderId.trim();
    return _orderIdRegex.hasMatch(clean);
  }

  /// Strictly validates Razorpay HMAC-SHA256 signature format (64 hex characters)
  static bool isValidSignature(String? signature) {
    if (signature == null) return false;
    final clean = signature.trim();
    return _signatureRegex.hasMatch(clean);
  }

  /// Sanitizes string inputs by stripping HTML and control characters
  static String sanitize(String? input, {int maxLength = 255}) {
    if (input == null) return '';
    var clean = input.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), '');
    clean = clean.replaceAll(RegExp(r'<[^>]*>'), '');
    clean = clean.trim();
    if (clean.length > maxLength) {
      clean = clean.substring(0, maxLength);
    }
    return clean;
  }

  /// Validates phone number
  static bool isValidPhone(String? phone) {
    if (phone == null) return false;
    final clean = phone.trim().replaceAll(' ', '').replaceAll('-', '');
    return _phoneRegex.hasMatch(clean);
  }

  /// Validates email address
  static bool isValidEmail(String? email) {
    if (email == null) return false;
    final clean = email.trim();
    return _emailRegex.hasMatch(clean);
  }
}
