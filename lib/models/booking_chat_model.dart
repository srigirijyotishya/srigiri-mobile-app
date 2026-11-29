// Booking chat models (PHP backend: booking_messages).

class ChatFile {
  final int id;
  final String name;
  final String mimeType;
  final int sizeBytes;
  final int? width;
  final int? height;
  final bool deleted;

  /// Server-relative signed URL (valid ~1 hour), null when deleted.
  final String? url;

  const ChatFile({
    required this.id,
    required this.name,
    required this.mimeType,
    required this.sizeBytes,
    this.width,
    this.height,
    this.deleted = false,
    this.url,
  });

  bool get isImage => mimeType.startsWith('image/');

  factory ChatFile.fromJson(Map<String, dynamic> j) => ChatFile(
        id: (j['id'] as num?)?.toInt() ?? 0,
        name: (j['name'] ?? 'file').toString(),
        mimeType: (j['mime_type'] ?? '').toString(),
        sizeBytes: (j['size_bytes'] as num?)?.toInt() ?? 0,
        width: (j['width'] as num?)?.toInt(),
        height: (j['height'] as num?)?.toInt(),
        deleted: j['deleted'] == true,
        url: j['url']?.toString(),
      );
}

/// Local send state for messages typed on this device.
enum ChatSendState { sent, sending, failed }

class ChatMessage {
  final int id; // 0 while not yet saved on the server
  final String? clientId;
  final String type; // text | image | document | system
  final String? body;
  final Map<String, dynamic>? meta;
  final String senderRole; // devotee | astrologer | admin | system
  final String? senderName;
  final bool isMine;
  final DateTime createdAt;
  final ChatFile? file;

  // Local-only (optimistic sending)
  final ChatSendState sendState;
  final List<int>? localBytes; // photo preview / retry payload
  final String? localFileName;

  const ChatMessage({
    required this.id,
    required this.type,
    required this.senderRole,
    required this.isMine,
    required this.createdAt,
    this.clientId,
    this.body,
    this.meta,
    this.senderName,
    this.file,
    this.sendState = ChatSendState.sent,
    this.localBytes,
    this.localFileName,
  });

  bool get isSystem => type == 'system';

  ChatMessage copyWith({ChatSendState? sendState}) => ChatMessage(
        id: id,
        clientId: clientId,
        type: type,
        body: body,
        meta: meta,
        senderRole: senderRole,
        senderName: senderName,
        isMine: isMine,
        createdAt: createdAt,
        file: file,
        sendState: sendState ?? this.sendState,
        localBytes: localBytes,
        localFileName: localFileName,
      );

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: (j['id'] as num?)?.toInt() ?? 0,
        clientId: j['client_id']?.toString(),
        type: (j['type'] ?? 'text').toString(),
        body: j['body']?.toString(),
        meta: j['meta'] is Map ? Map<String, dynamic>.from(j['meta'] as Map) : null,
        senderRole: (j['sender_role'] ?? 'system').toString(),
        senderName: j['sender_name']?.toString(),
        isMine: j['is_mine'] == true,
        createdAt: DateTime.tryParse((j['created_at'] ?? '').toString().replaceFirst(' ', 'T')) ?? DateTime.now(),
        file: j['file'] is Map ? ChatFile.fromJson(Map<String, dynamic>.from(j['file'] as Map)) : null,
      );
}

class ChatInfo {
  final String myRole; // devotee | astrologer | admin
  final bool canSend;
  final String? lockedReason; // completed | cancelled
  final bool reopened;
  final bool canReopen;
  final bool canClose;
  final DateTime? filesExpireAt;
  final bool filesDeleted;

  const ChatInfo({
    required this.myRole,
    required this.canSend,
    this.lockedReason,
    this.reopened = false,
    this.canReopen = false,
    this.canClose = false,
    this.filesExpireAt,
    this.filesDeleted = false,
  });

  bool get isManager => myRole != 'devotee';

  factory ChatInfo.fromJson(Map<String, dynamic> j) => ChatInfo(
        myRole: (j['my_role'] ?? 'devotee').toString(),
        canSend: j['can_send'] == true,
        lockedReason: j['locked_reason']?.toString(),
        reopened: j['reopened'] == true,
        canReopen: j['can_reopen'] == true,
        canClose: j['can_close'] == true,
        filesExpireAt: j['files_expire_at'] == null
            ? null
            : DateTime.tryParse(j['files_expire_at'].toString().replaceFirst(' ', 'T')),
        filesDeleted: j['files_deleted'] == true,
      );
}

class ChatPage {
  final List<ChatMessage> messages; // oldest → newest
  final bool unchanged; // polling: nothing new
  final bool? hasMoreBefore;
  final int myLastReadId;
  final int readByOthersUpTo;
  final ChatInfo? chat;

  const ChatPage({
    required this.messages,
    this.unchanged = false,
    this.hasMoreBefore,
    this.myLastReadId = 0,
    this.readByOthersUpTo = 0,
    this.chat,
  });

  factory ChatPage.fromJson(Map<String, dynamic> j) => ChatPage(
        messages: (j['messages'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((m) => ChatMessage.fromJson(Map<String, dynamic>.from(m)))
            .toList(),
        unchanged: j['unchanged'] == true,
        hasMoreBefore: j['has_more_before'] as bool?,
        myLastReadId: (j['my_last_read_id'] as num?)?.toInt() ?? 0,
        readByOthersUpTo: (j['read_by_others_up_to'] as num?)?.toInt() ?? 0,
        chat: j['chat'] is Map ? ChatInfo.fromJson(Map<String, dynamic>.from(j['chat'] as Map)) : null,
      );
}

/// Texts for system messages (stored as keys on the server, translated here).
class ChatSystemText {
  static const Map<String, Map<String, String>> _t = {
    'booking_confirmed': {
      'en': '🙏 Thank you! Your booking {booking_no} is confirmed. The astrologer will go through your details and reply soon.',
      'kn': '🙏 ಧನ್ಯವಾದಗಳು! ನಿಮ್ಮ ಬುಕಿಂಗ್ {booking_no} ದೃಢೀಕರಿಸಲಾಗಿದೆ. ಜ್ಯೋತಿಷಿಗಳು ನಿಮ್ಮ ವಿವರಗಳನ್ನು ನೋಡಿ ಶೀಘ್ರದಲ್ಲೇ ಉತ್ತರಿಸುತ್ತಾರೆ.',
      'hi': '🙏 धन्यवाद! आपकी बुकिंग {booking_no} की पुष्टि हो गई है। ज्योतिषी आपके विवरण देखकर जल्द ही जवाब देंगे।',
    },
    'booking_confirmed_manager': {
      'en': 'New paid booking {booking_no}. Please review the details and reply to the devotee.',
      'kn': 'ಹೊಸ ಬುಕಿಂಗ್ {booking_no}. ವಿವರಗಳನ್ನು ನೋಡಿ ಭಕ್ತರಿಗೆ ಉತ್ತರಿಸಿ.',
      'hi': 'नई बुकिंग {booking_no}। विवरण देखकर भक्त को जवाब दें।',
    },
    'status_in_progress': {
      'en': 'The astrologer has started working on your consultation.',
      'kn': 'ಜ್ಯೋತಿಷಿಗಳು ನಿಮ್ಮ ಸಮಾಲೋಚನೆಯ ಕೆಲಸ ಆರಂಭಿಸಿದ್ದಾರೆ.',
      'hi': 'ज्योतिषी ने आपके परामर्श पर काम शुरू कर दिया है।',
    },
    'status_completed': {
      'en': 'This consultation is completed. Thank you! 🙏',
      'kn': 'ಈ ಸಮಾಲೋಚನೆ ಪೂರ್ಣಗೊಂಡಿದೆ. ಧನ್ಯವಾದಗಳು! 🙏',
      'hi': 'यह परामर्श पूर्ण हो गया है। धन्यवाद! 🙏',
    },
    'status_cancelled': {
      'en': 'This booking was cancelled.',
      'kn': 'ಈ ಬುಕಿಂಗ್ ರದ್ದಾಗಿದೆ.',
      'hi': 'यह बुकिंग रद्द कर दी गई है।',
    },
    'refund_initiated': {
      'en': '💸 A refund of ₹{amount} has been started. It usually reaches your account in 5–7 working days.',
      'kn': '💸 ₹{amount} ಮರುಪಾವತಿ ಆರಂಭಿಸಲಾಗಿದೆ. ಸಾಮಾನ್ಯವಾಗಿ 5–7 ಕೆಲಸದ ದಿನಗಳಲ್ಲಿ ನಿಮ್ಮ ಖಾತೆಗೆ ಬರುತ್ತದೆ.',
      'hi': '💸 ₹{amount} का रिफ़ंड शुरू कर दिया गया है। आमतौर पर 5–7 कार्य दिवसों में आपके खाते में आ जाता है।',
    },
    'refund_processed': {
      'en': '✅ Refund of ₹{amount} is completed. Bank reference: {arn}',
      'kn': '✅ ₹{amount} ಮರುಪಾವತಿ ಪೂರ್ಣಗೊಂಡಿದೆ. ಬ್ಯಾಂಕ್ ಉಲ್ಲೇಖ: {arn}',
      'hi': '✅ ₹{amount} का रिफ़ंड पूरा हो गया है। बैंक संदर्भ: {arn}',
    },
    'refund_failed': {
      'en': 'The refund of ₹{amount} could not be completed. Our team will contact you.',
      'kn': '₹{amount} ಮರುಪಾವತಿ ಪೂರ್ಣಗೊಳ್ಳಲಿಲ್ಲ. ನಮ್ಮ ತಂಡ ನಿಮ್ಮನ್ನು ಸಂಪರ್ಕಿಸುತ್ತದೆ.',
      'hi': '₹{amount} का रिफ़ंड पूरा नहीं हो सका। हमारी टीम आपसे संपर्क करेगी।',
    },
    'chat_reopened': {
      'en': 'The astrologer reopened the chat. You can reply again.',
      'kn': 'ಜ್ಯೋತಿಷಿಗಳು ಚಾಟ್ ಮತ್ತೆ ತೆರೆದಿದ್ದಾರೆ. ನೀವು ಮತ್ತೆ ಉತ್ತರಿಸಬಹುದು.',
      'hi': 'ज्योतिषी ने चैट फिर से खोल दी है। आप फिर से जवाब दे सकते हैं।',
    },
    'chat_closed': {
      'en': 'The chat was closed.',
      'kn': 'ಚಾಟ್ ಮುಚ್ಚಲಾಗಿದೆ.',
      'hi': 'चैट बंद कर दी गई है।',
    },
    'files_expiry_warning': {
      'en': '⚠️ Photos and documents in this chat will be deleted on {date}. Please save anything you need.',
      'kn': '⚠️ ಈ ಚಾಟ್‌ನ ಫೋಟೋಗಳು ಮತ್ತು ದಾಖಲೆಗಳು {date} ರಂದು ಅಳಿಸಲ್ಪಡುತ್ತವೆ. ಬೇಕಾದವುಗಳನ್ನು ಉಳಿಸಿಕೊಳ್ಳಿ.',
      'hi': '⚠️ इस चैट की फ़ोटो और दस्तावेज़ {date} को हटा दिए जाएंगे। ज़रूरी चीज़ें सेव कर लें।',
    },
    'files_deleted': {
      'en': 'Photos and documents were removed 30 days after the consultation ended.',
      'kn': 'ಸಮಾಲೋಚನೆ ಮುಗಿದ 30 ದಿನಗಳ ನಂತರ ಫೋಟೋಗಳು ಮತ್ತು ದಾಖಲೆಗಳನ್ನು ಅಳಿಸಲಾಗಿದೆ.',
      'hi': 'परामर्श समाप्त होने के 30 दिन बाद फ़ोटो और दस्तावेज़ हटा दिए गए।',
    },
  };

  static String text(String key, Map<String, dynamic>? meta, String lang, {bool forManager = false}) {
    final k = (forManager && key == 'booking_confirmed') ? 'booking_confirmed_manager' : key;
    var s = _t[k]?[lang] ?? _t[k]?['en'] ?? key;
    meta?.forEach((name, value) {
      var v = value?.toString() ?? '';
      if (name == 'expires_at') {
        final d = DateTime.tryParse(v.replaceFirst(' ', 'T'));
        if (d != null) v = '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
        s = s.replaceAll('{date}', v);
      }
      s = s.replaceAll('{$name}', v);
    });
    return s;
  }
}
