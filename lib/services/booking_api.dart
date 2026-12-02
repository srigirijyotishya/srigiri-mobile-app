import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/booking_chat_model.dart';
import '../models/order_model.dart';
import '../models/service_booking_model.dart';
import 'api_service.dart';

/// Result of a backend call: either [data] or a user-readable [message].
class ApiResult<T> {
  final T? data;
  final String? message;
  final int statusCode;

  const ApiResult({this.data, this.message, this.statusCode = 0});

  bool get ok => data != null;
}

/// Service bookings API (PHP backend). Every call sends the Firebase ID token.
class BookingApi {
  static const _timeout = Duration(seconds: 25);
  static const _genericError = 'Could not reach the server. Please check your internet and try again.';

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

  static Future<ApiResult<Map<String, dynamic>>> _send(
    String method,
    String endpoint, {
    Map<String, dynamic>? json,
    _Multipart? multipart,
  }) async {
    final token = await _idToken();
    if (token == null) {
      return const ApiResult(message: 'Please sign in again.', statusCode: 401);
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.openUrl(method, Uri.parse('${ApiService.baseUrl}$endpoint'));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

      if (multipart != null) {
        request.headers.set(HttpHeaders.contentTypeHeader, 'multipart/form-data; boundary=${multipart.boundary}');
        final bytes = await multipart.build();
        request.contentLength = bytes.length;
        request.add(bytes);
      } else if (json != null) {
        request.headers.set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
        request.add(utf8.encode(jsonEncode(json)));
      }

      final response = await request.close().timeout(_timeout);
      final body = await response.transform(utf8.decoder).join();
      Map<String, dynamic>? decoded;
      try {
        decoded = jsonDecode(body) as Map<String, dynamic>;
      } catch (_) {}

      if (response.statusCode >= 200 && response.statusCode < 300 && decoded?['success'] == true) {
        return ApiResult(data: decoded, statusCode: response.statusCode);
      }
      return ApiResult(
        message: decoded?['message']?.toString() ?? 'Request failed (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    } catch (e) {
      debugPrint('BookingApi $method $endpoint error: $e');
      return const ApiResult(message: _genericError);
    } finally {
      client.close();
    }
  }

  // ------------------------------------------------------------------ devotee

  /// Creates the booking (uploads files). The server computes the amount from the live service.
  static Future<ApiResult<BookingCreateResult>> create({
    required String cardId,
    required Set<String> pointIds,
    required Map<String, String?> answers,
    required Map<String, PlatformFile> files,
  }) async {
    final form = _Multipart()
      ..field('card_id', cardId)
      ..field('point_ids', jsonEncode(pointIds.toList()))
      ..field('answers', jsonEncode(answers));
    files.forEach((fieldId, file) => form.file('files[$fieldId]', file));

    final res = await _send('POST', '/service-bookings', multipart: form);
    if (!res.ok) return ApiResult(message: res.message, statusCode: res.statusCode);
    return ApiResult(data: BookingCreateResult.fromJson(res.data!['data'] as Map<String, dynamic>));
  }

  static Future<ApiResult<ServiceBooking>> verifyPayment({
    required String orderId,
    required String paymentId,
    required String signature,
  }) async {
    final res = await _send('POST', '/service-bookings/verify-payment', json: {
      'razorpay_order_id': orderId,
      'razorpay_payment_id': paymentId,
      'razorpay_signature': signature,
    });
    if (!res.ok) return ApiResult(message: res.message, statusCode: res.statusCode);
    return ApiResult(data: ServiceBooking.fromJson(res.data!['data'] as Map<String, dynamic>));
  }

  /// Payment the app could not confirm (closed during UPI, Razorpay error): the server asks
  /// Razorpay and confirms the booking if the money is there. data: {paid, status, data?}
  static Future<ApiResult<Map<String, dynamic>>> reconcile(String razorpayOrderId) =>
      _send('POST', '/service-bookings/reconcile', json: {'razorpay_order_id': razorpayOrderId});

  static Future<ApiResult<List<ServiceBooking>>> mine() => _list('/service-bookings/mine');

  static Future<ApiResult<ServiceBooking>> detail(String bookingNo) async {
    final res = await _send('GET', '/service-bookings/${Uri.encodeComponent(bookingNo)}');
    if (!res.ok) return ApiResult(message: res.message, statusCode: res.statusCode);
    return ApiResult(data: ServiceBooking.fromJson(res.data!['data'] as Map<String, dynamic>));
  }

  // ------------------------------------------------------------------ astrologer / admin

  static Future<ApiResult<List<ServiceBooking>>> inbox({String? status}) =>
      _list('/service-bookings/inbox${status == null ? '' : '?status=${Uri.encodeComponent(status)}'}');

  /// Change status (and optionally the note to the devotee). Pass status null to only save the note.
  static Future<ApiResult<ServiceBooking>> update(String bookingNo, {String? status, String? note}) async {
    final res = await _send('POST', '/service-bookings/${Uri.encodeComponent(bookingNo)}/status', json: {
      'status': status ?? '',
      'note': ?note,
    });
    if (!res.ok) return ApiResult(message: res.message, statusCode: res.statusCode);
    return ApiResult(data: ServiceBooking.fromJson(res.data!['data'] as Map<String, dynamic>));
  }

  /// 10-minute signed link to view an uploaded file in the browser.
  static Future<ApiResult<Uri>> fileUrl(String bookingNo, int fileId) async {
    final res = await _send('POST', '/service-bookings/${Uri.encodeComponent(bookingNo)}/files/$fileId/link');
    if (!res.ok) return ApiResult(message: res.message, statusCode: res.statusCode);
    final path = (res.data!['data'] as Map<String, dynamic>)['path']?.toString() ?? '';
    return ApiResult(data: Uri.parse('${ApiService.baseUrl}$path'));
  }

  // ------------------------------------------------------------------ chat

  /// Latest page (no cursor), older page ([before]) or only new messages ([after]).
  static Future<ApiResult<ChatPage>> messages(String bookingNo, {int? after, int? before, int limit = 30}) async {
    final q = <String>['limit=$limit', if (after != null) 'after=$after', if (before != null) 'before=$before'];
    final res = await _send('GET', '/service-bookings/${Uri.encodeComponent(bookingNo)}/messages?${q.join('&')}');
    if (!res.ok) return ApiResult(message: res.message, statusCode: res.statusCode);
    return ApiResult(data: ChatPage.fromJson(res.data!['data'] as Map<String, dynamic>));
  }

  /// Send text, or a file (photo/document) with an optional caption. [clientId] makes retries safe.
  static Future<ApiResult<ChatMessage>> sendMessage(
    String bookingNo, {
    required String clientId,
    String? text,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    final endpoint = '/service-bookings/${Uri.encodeComponent(bookingNo)}/messages';
    final ApiResult<Map<String, dynamic>> res;
    if (fileBytes != null) {
      final form = _Multipart()..field('client_id', clientId);
      if (text != null && text.isNotEmpty) form.field('text', text);
      form.bytes('file', fileName ?? 'file', fileBytes);
      res = await _send('POST', endpoint, multipart: form);
    } else {
      res = await _send('POST', endpoint, json: {'client_id': clientId, 'text': text ?? ''});
    }
    if (!res.ok) return ApiResult(message: res.message, statusCode: res.statusCode);
    return ApiResult(data: ChatMessage.fromJson(res.data!['data'] as Map<String, dynamic>));
  }

  static Future<void> markRead(String bookingNo, int lastReadId) async {
    await _send('POST', '/service-bookings/${Uri.encodeComponent(bookingNo)}/read', json: {'last_read_id': lastReadId});
  }

  /// Astrologer/admin: "reopen" lets the devotee write again after completion; "close" locks it again.
  static Future<ApiResult<ChatInfo>> chatAction(String bookingNo, String action) async {
    final res = await _send('POST', '/service-bookings/${Uri.encodeComponent(bookingNo)}/chat', json: {'action': action});
    if (!res.ok) return ApiResult(message: res.message, statusCode: res.statusCode);
    return ApiResult(data: ChatInfo.fromJson(res.data!['data'] as Map<String, dynamic>));
  }

  /// Unread counts for badges: (mine, inbox).
  static Future<({int mine, int inbox})?> unreadSummary() async {
    final res = await _send('GET', '/service-bookings/unread-summary');
    if (!res.ok) return null;
    final d = res.data!['data'] as Map<String, dynamic>;
    return (mine: (d['mine'] as num?)?.toInt() ?? 0, inbox: (d['inbox'] as num?)?.toInt() ?? 0);
  }

  // ------------------------------------------------------------------ admin: product orders

  /// Paid product orders for the admin (status: accepted | in_transit | delivered | cancelled | null = all).
  static Future<ApiResult<({List<ProductOrderRecord> items, int total})>> adminOrders({String? status, String? q, int page = 1}) async {
    final params = <String, String>{
      'payment': 'paid',
      'page': '$page',
      'per_page': '20',
      'status': ?status,
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
    };
    final res = await _send('GET', '/admin/product-orders?${Uri(queryParameters: params).query}');
    if (!res.ok) return ApiResult(message: res.message, statusCode: res.statusCode);
    final d = res.data!['data'] as Map<String, dynamic>;
    final items = (d['items'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((m) => ProductOrderRecord.fromJson(Map<String, dynamic>.from(m)))
        .toList();
    return ApiResult(data: (items: items, total: (d['total'] as num?)?.toInt() ?? items.length));
  }

  static Future<ApiResult<AdminOrderDetail>> adminOrder(String orderNumber) async {
    final res = await _send('GET', '/admin/product-orders/${Uri.encodeComponent(orderNumber)}');
    if (!res.ok) return ApiResult(message: res.message, statusCode: res.statusCode);
    return ApiResult(data: AdminOrderDetail.fromJson(res.data!['data'] as Map<String, dynamic>));
  }

  /// Change status and/or courier, tracking number and the note shown to the customer.
  static Future<ApiResult<AdminOrderDetail>> updateAdminOrder(
    String orderNumber, {
    String? status,
    required String courier,
    required String tracking,
    required String note,
  }) async {
    final res = await _send('POST', '/admin/product-orders/${Uri.encodeComponent(orderNumber)}', json: {
      'status': ?status,
      'courier_name': courier,
      'tracking_number': tracking,
      'admin_note': note,
    });
    if (!res.ok) return ApiResult(message: res.message, statusCode: res.statusCode);
    return ApiResult(data: AdminOrderDetail.fromJson(res.data!['data'] as Map<String, dynamic>));
  }

  /// New (paid, not yet shipped) product orders — badge on the admin's menu.
  static Future<int?> adminNewOrdersCount() async {
    final res = await _send('GET', '/admin/orders/counts');
    if (!res.ok) return null;
    return ((res.data!['data'] as Map<String, dynamic>)['new_orders'] as num?)?.toInt();
  }

  /// Absolute URL for a server-relative file path (e.g. /service-bookings/chat-files/12?t=…).
  static Uri absolute(String relativePath, {bool download = false}) =>
      Uri.parse('${ApiService.baseUrl}$relativePath${download ? '&download=1' : ''}');

  static Future<ApiResult<List<ServiceBooking>>> _list(String endpoint) async {
    final res = await _send('GET', endpoint);
    if (!res.ok) return ApiResult(message: res.message, statusCode: res.statusCode);
    final list = (res.data!['data'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((m) => ServiceBooking.fromJson(Map<String, dynamic>.from(m)))
        .toList();
    return ApiResult(data: list);
  }
}

/// Minimal multipart/form-data body builder (no extra package needed).
class _Multipart {
  final String boundary = '----shrigiri${Random.secure().nextInt(1 << 32)}${DateTime.now().microsecondsSinceEpoch}';
  final List<_Part> _parts = [];

  void field(String name, String value) => _parts.add(_Part(name, value: value));

  void file(String name, PlatformFile file) => _parts.add(_Part(name, file: file));

  void bytes(String name, String filename, Uint8List data) =>
      _parts.add(_Part(name, bytes: data, filename: filename));

  Future<List<int>> build() async {
    final out = BytesBuilder(copy: false);
    for (final p in _parts) {
      out.add(utf8.encode('--$boundary\r\n'));
      if (p.file == null && p.bytes == null) {
        out.add(utf8.encode('Content-Disposition: form-data; name="${p.name}"\r\n\r\n'));
        out.add(utf8.encode(p.value ?? ''));
      } else {
        final filename = (p.filename ?? p.file!.name).replaceAll(RegExp(r'["\r\n]'), '');
        out.add(utf8.encode('Content-Disposition: form-data; name="${p.name}"; filename="$filename"\r\n'));
        out.add(utf8.encode('Content-Type: application/octet-stream\r\n\r\n'));
        out.add(p.bytes ?? await p.file!.readAsBytes());
      }
      out.add(utf8.encode('\r\n'));
    }
    out.add(utf8.encode('--$boundary--\r\n'));
    return out.takeBytes();
  }
}

class _Part {
  final String name;
  final String? value;
  final PlatformFile? file;
  final Uint8List? bytes;
  final String? filename;

  _Part(this.name, {this.value, this.file, this.bytes, this.filename});
}

/// Admin view of a product order: the order plus the statuses it can move to and how much can
/// still be refunded (refunds themselves are made in the admin panel).
class AdminOrderDetail {
  final ProductOrderRecord order;
  final List<String> allowedNextStatuses;
  final double refundableAmount;

  const AdminOrderDetail({required this.order, required this.allowedNextStatuses, required this.refundableAmount});

  factory AdminOrderDetail.fromJson(Map<String, dynamic> j) => AdminOrderDetail(
        order: ProductOrderRecord.fromJson(j),
        allowedNextStatuses: (j['allowed_next_statuses'] as List<dynamic>? ?? const []).map((e) => e.toString()).toList(),
        refundableAmount: double.tryParse('${j['refundable_amount'] ?? 0}') ?? 0,
      );
}
