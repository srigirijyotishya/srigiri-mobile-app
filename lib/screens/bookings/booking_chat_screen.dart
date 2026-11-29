import 'dart:async';
import 'dart:math';

import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/booking_chat_model.dart';
import '../../models/service_booking_model.dart';
import '../../services/booking_api.dart';
import '../../utils/app_colors.dart';
import '../../utils/privacy_consent.dart';
import 'booking_detail_screen.dart';
import 'file_viewers.dart';

/// Phone layout: full-screen chat for one booking.
class BookingChatScreen extends StatelessWidget {
  final String bookingNo;

  const BookingChatScreen({super.key, required this.bookingNo});

  @override
  Widget build(BuildContext context) {
    // White status bar (dark icons) to match the white chat header
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: AppColors.surface,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: BookingChatPane(bookingNo: bookingNo, onBack: () => Navigator.maybePop(context)),
        ),
      ),
    );
  }
}

/// The chat itself; also embedded on the right side of the bookings list on tablets.
class BookingChatPane extends StatefulWidget {
  final String bookingNo;
  final VoidCallback? onBack;

  /// Called when something changed that the list should reflect (new message, status).
  final VoidCallback? onChanged;

  const BookingChatPane({super.key, required this.bookingNo, this.onBack, this.onChanged});

  @override
  State<BookingChatPane> createState() => _BookingChatPaneState();
}

class _BookingChatPaneState extends State<BookingChatPane> with WidgetsBindingObserver {
  /// While the chat is open and the app is in front: new messages and ✓✓ appear within ~3 seconds.
  static const _pollEvery = Duration(seconds: 3);
  static const _maxUploadBytes = 10 * 1024 * 1024;

  final List<ChatMessage> _messages = []; // oldest → newest
  final _input = TextEditingController();
  final _scroll = ScrollController();

  ServiceBooking? _booking;
  ChatInfo? _chat;
  int _readByOthers = 0;
  bool _loading = true;
  bool _loadingOlder = false;
  bool _hasMoreBefore = false;
  bool _polling = false;
  bool _offline = false;
  bool _appActive = true;
  bool _busyAction = false;
  String? _error;
  Timer? _poll;

  static const Map<String, Map<String, String>> _t = {
    'type': {'en': 'Type a message', 'kn': 'ಸಂದೇಶ ಬರೆಯಿರಿ', 'hi': 'संदेश लिखें'},
    'camera': {'en': 'Camera', 'kn': 'ಕ್ಯಾಮೆರಾ', 'hi': 'कैमरा'},
    'gallery': {'en': 'Gallery', 'kn': 'ಗ್ಯಾಲರಿ', 'hi': 'गैलरी'},
    'document': {'en': 'PDF', 'kn': 'PDF', 'hi': 'PDF'},
    'offline': {
      'en': 'No connection. Messages will update when you are back online.',
      'kn': 'ಸಂಪರ್ಕವಿಲ್ಲ. ಆನ್‌ಲೈನ್ ಆದಾಗ ಸಂದೇಶಗಳು ನವೀಕರಿಸಲ್ಪಡುತ್ತವೆ.',
      'hi': 'कनेक्शन नहीं है। ऑनलाइन होने पर संदेश अपडेट होंगे।'
    },
    'caption': {'en': 'Add a caption (optional)', 'kn': 'ವಿವರಣೆ ಸೇರಿಸಿ (ಐಚ್ಛಿಕ)', 'hi': 'कैप्शन जोड़ें (वैकल्पिक)'},
    'send': {'en': 'Send', 'kn': 'ಕಳುಹಿಸಿ', 'hi': 'भेजें'},
    'cancel': {'en': 'Cancel', 'kn': 'ರದ್ದು', 'hi': 'रद्द करें'},
    'retry': {'en': 'Not sent. Tap to retry', 'kn': 'ಕಳುಹಿಸಲಾಗಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಲು ಒತ್ತಿ', 'hi': 'नहीं भेजा गया। दोबारा भेजने के लिए टैप करें'},
    'tooBig': {'en': 'File must be 10 MB or smaller.', 'kn': 'ಫೈಲ್ 10 MB ಗಿಂತ ಕಡಿಮೆ ಇರಬೇಕು.', 'hi': 'फ़ाइल 10 MB या उससे छोटी होनी चाहिए।'},
    'completed': {
      'en': 'This consultation is completed. You can still read the messages.',
      'kn': 'ಈ ಸಮಾಲೋಚನೆ ಪೂರ್ಣಗೊಂಡಿದೆ. ಸಂದೇಶಗಳನ್ನು ಓದಬಹುದು.',
      'hi': 'यह परामर्श पूर्ण हो गया है। आप संदेश पढ़ सकते हैं।'
    },
    'cancelled': {'en': 'This booking was cancelled.', 'kn': 'ಈ ಬುಕಿಂಗ್ ರದ್ದಾಗಿದೆ.', 'hi': 'यह बुकिंग रद्द कर दी गई है।'},
    'expiring': {
      'en': 'Photos and documents will be deleted on {date}. Open them and tap Save to keep a copy.',
      'kn': 'ಫೋಟೋಗಳು ಮತ್ತು ದಾಖಲೆಗಳು {date} ರಂದು ಅಳಿಸಲ್ಪಡುತ್ತವೆ. ತೆರೆದು ಉಳಿಸಿ.',
      'hi': 'फ़ोटो और दस्तावेज़ {date} को हटा दिए जाएंगे। खोलकर सेव करें।'
    },
    'removed': {'en': 'File removed', 'kn': 'ಫೈಲ್ ಅಳಿಸಲಾಗಿದೆ', 'hi': 'फ़ाइल हटा दी गई'},
    'today': {'en': 'Today', 'kn': 'ಇಂದು', 'hi': 'आज'},
    'yesterday': {'en': 'Yesterday', 'kn': 'ನಿನ್ನೆ', 'hi': 'कल'},
    'details': {'en': 'Booking details', 'kn': 'ಬುಕಿಂಗ್ ವಿವರ', 'hi': 'बुकिंग विवरण'},
    'refresh': {'en': 'Refresh', 'kn': 'ರಿಫ್ರೆಶ್', 'hi': 'रीफ़्रेश'},
    'to_in_progress': {'en': 'Start working', 'kn': 'ಕೆಲಸ ಆರಂಭಿಸಿ', 'hi': 'काम शुरू करें'},
    'to_completed': {'en': 'Mark completed', 'kn': 'ಪೂರ್ಣಗೊಂಡಿದೆ', 'hi': 'पूर्ण चिह्नित करें'},
    'to_cancelled': {'en': 'Cancel booking', 'kn': 'ಬುಕಿಂಗ್ ರದ್ದುಮಾಡಿ', 'hi': 'बुकिंग रद्द करें'},
    'reopen': {'en': 'Reopen chat for devotee', 'kn': 'ಭಕ್ತರಿಗೆ ಚಾಟ್ ಮತ್ತೆ ತೆರೆಯಿರಿ', 'hi': 'भक्त के लिए चैट फिर खोलें'},
    'close': {'en': 'Close chat for devotee', 'kn': 'ಭಕ್ತರಿಗೆ ಚಾಟ್ ಮುಚ್ಚಿ', 'hi': 'भक्त के लिए चैट बंद करें'},
    'sure': {'en': 'Are you sure?', 'kn': 'ಖಚಿತವೇ?', 'hi': 'क्या आप निश्चित हैं?'},
    'completeHint': {
      'en': 'The devotee will no longer be able to reply. You can still send messages, or reopen the chat later.',
      'kn': 'ಭಕ್ತರು ಇನ್ನು ಉತ್ತರಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ. ನೀವು ಸಂದೇಶ ಕಳುಹಿಸಬಹುದು ಅಥವಾ ಚಾಟ್ ಮತ್ತೆ ತೆರೆಯಬಹುದು.',
      'hi': 'भक्त अब जवाब नहीं दे पाएंगे। आप संदेश भेज सकते हैं या बाद में चैट फिर खोल सकते हैं।'
    },
    'cancelHint': {
      'en': 'The devotee has paid. Arrange the refund from the Razorpay dashboard.',
      'kn': 'ಭಕ್ತರು ಪಾವತಿಸಿದ್ದಾರೆ. Razorpay ಡ್ಯಾಶ್‌ಬೋರ್ಡ್‌ನಿಂದ ಮರುಪಾವತಿ ಮಾಡಿ.',
      'hi': 'भक्त ने भुगतान किया है। Razorpay डैशबोर्ड से रिफंड करें।'
    },
    'yes': {'en': 'Yes', 'kn': 'ಹೌದು', 'hi': 'हाँ'},
    'no': {'en': 'No', 'kn': 'ಇಲ್ಲ', 'hi': 'नहीं'},
    'save': {'en': 'Save', 'kn': 'ಉಳಿಸಿ', 'hi': 'सेव करें'},
    'tryAgain': {'en': 'Try again', 'kn': 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ', 'hi': 'पुनः प्रयास करें'},
  };

  String get _lang {
    final l = context.locale.languageCode;
    return ['en', 'kn', 'hi'].contains(l) ? l : 'en';
  }

  String tr(String key) => _t[key]?[_lang] ?? _t[key]?['en'] ?? key;

  int get _lastServerId {
    for (var i = _messages.length - 1; i >= 0; i--) {
      if (_messages[i].id > 0) return _messages[i].id;
    }
    return 0;
  }

  int get _oldestServerId => _messages.firstWhere((m) => m.id > 0, orElse: () => _messages.first).id;

  // ------------------------------------------------------------------ lifecycle

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(_onScroll);
    _loadAll();
  }

  @override
  void didUpdateWidget(covariant BookingChatPane old) {
    super.didUpdateWidget(old);
    if (old.bookingNo != widget.bookingNo) {
      _messages.clear();
      _booking = null;
      _chat = null;
      _loadAll();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed;
    if (_appActive) _pollNow(); // back in the app → catch up immediately
  }

  // ------------------------------------------------------------------ loading

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final results = await Future.wait([BookingApi.detail(widget.bookingNo), BookingApi.messages(widget.bookingNo)]);
    if (!mounted) return;
    final detail = results[0] as ApiResult<ServiceBooking>;
    final page = results[1] as ApiResult<ChatPage>;

    setState(() {
      _loading = false;
      _booking = detail.data ?? _booking;
      if (page.data != null) {
        _messages
          ..clear()
          ..addAll(page.data!.messages);
        _chat = page.data!.chat ?? _chat;
        _hasMoreBefore = page.data!.hasMoreBefore ?? false;
        _readByOthers = page.data!.readByOthersUpTo;
      }
      _error = page.ok ? null : page.message;
      _offline = page.data == null && page.statusCode == 0;
    });
    _markRead();
    _poll?.cancel();
    _poll = Timer.periodic(_pollEvery, (_) => _pollNow());
  }

  Future<void> _pollNow() async {
    if (_polling || !_appActive || !mounted || _loading) return;
    _polling = true;
    try {
      final res = await BookingApi.messages(widget.bookingNo, after: _lastServerId);
      if (!mounted) return;
      // statusCode 0 = no network / server unreachable → show the "No connection" bar
      final offline = res.data == null && res.statusCode == 0;
      if (offline != _offline) setState(() => _offline = offline);
      if (res.data == null) return;
      final page = res.data!;
      if (page.unchanged) {
        // Nothing new, but ✓✓ may have changed
        if (page.readByOthersUpTo > _readByOthers) setState(() => _readByOthers = page.readByOthersUpTo);
        return;
      }
      final incoming = page.messages;
      var statusChanged = false;
      setState(() {
        for (final m in incoming) {
          if (_messages.any((e) => e.id == m.id)) continue;
          final pending = m.clientId == null ? -1 : _messages.indexWhere((e) => e.id == 0 && e.clientId == m.clientId);
          if (pending >= 0) {
            _messages[pending] = m;
          } else {
            _messages.add(m);
          }
          if (m.isSystem) statusChanged = true;
        }
        _chat = page.chat ?? _chat;
        _readByOthers = max(_readByOthers, page.readByOthersUpTo);
      });
      if (incoming.isNotEmpty) {
        _markRead();
        widget.onChanged?.call();
      }
      if (statusChanged) _reloadDetail();
    } finally {
      _polling = false;
    }
  }

  Future<void> _reloadDetail() async {
    final d = await BookingApi.detail(widget.bookingNo);
    if (mounted && d.data != null) setState(() => _booking = d.data);
  }

  void _onScroll() {
    // List is reversed: the top (older messages) is at maxScrollExtent
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 300) _loadOlder();
  }

  Future<void> _loadOlder() async {
    if (_loadingOlder || !_hasMoreBefore || _messages.isEmpty) return;
    setState(() => _loadingOlder = true);
    final res = await BookingApi.messages(widget.bookingNo, before: _oldestServerId);
    if (!mounted) return;
    setState(() {
      _loadingOlder = false;
      if (res.data != null) {
        final ids = _messages.map((m) => m.id).toSet();
        _messages.insertAll(0, res.data!.messages.where((m) => !ids.contains(m.id)));
        _hasMoreBefore = res.data!.hasMoreBefore ?? false;
      }
    });
  }

  void _markRead() {
    final last = _lastServerId;
    if (last > 0) BookingApi.markRead(widget.bookingNo, last);
  }

  // ------------------------------------------------------------------ sending

  String _newClientId() {
    final r = Random.secure();
    return 'm${DateTime.now().millisecondsSinceEpoch}${List.generate(8, (_) => r.nextInt(36).toRadixString(36)).join()}';
  }

  Future<void> _sendText() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    await _sendLocal(ChatMessage(
      id: 0,
      clientId: _newClientId(),
      type: 'text',
      body: text,
      senderRole: _chat?.myRole ?? 'devotee',
      isMine: true,
      createdAt: DateTime.now(),
      sendState: ChatSendState.sending,
    ));
  }

  Future<void> _sendLocal(ChatMessage local) async {
    setState(() {
      final i = _messages.indexWhere((m) => m.id == 0 && m.clientId == local.clientId);
      if (i >= 0) {
        _messages[i] = local.copyWith(sendState: ChatSendState.sending);
      } else {
        _messages.add(local);
      }
    });
    _scrollToBottom();

    final res = await BookingApi.sendMessage(
      widget.bookingNo,
      clientId: local.clientId!,
      text: local.body,
      fileBytes: local.localBytes == null ? null : Uint8List.fromList(local.localBytes!),
      fileName: local.localFileName,
    );
    if (!mounted) return;
    setState(() {
      final i = _messages.indexWhere((m) => m.id == 0 && m.clientId == local.clientId);
      if (res.data != null) {
        final already = _messages.any((m) => m.id == res.data!.id);
        if (i >= 0) {
          if (already) {
            _messages.removeAt(i);
          } else {
            _messages[i] = res.data!;
          }
        } else if (!already) {
          _messages.add(res.data!);
        }
      } else if (i >= 0) {
        _messages[i] = _messages[i].copyWith(sendState: ChatSendState.failed);
      }
    });
    if (res.data == null) {
      _snack(res.message ?? tr('retry'));
      if (res.statusCode == 409) _pollNow(); // chat got locked meanwhile
    } else {
      widget.onChanged?.call();
      _pollNow(); // pick up any reply that arrived meanwhile
    }
  }

  void _scrollToBottom() {
    if (_scroll.hasClients) {
      _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    }
  }

  Future<void> _openAttachMenu() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _attachOption(ctx, 'camera', Icons.photo_camera, AppColors.accent),
              _attachOption(ctx, 'gallery', Icons.photo_library, AppColors.statusReadyForPickup),
              _attachOption(ctx, 'document', Icons.insert_drive_file, AppColors.statusInTransit),
            ],
          ),
        ),
      ),
    );
    if (choice == null) return;
    if (choice == 'document') {
      await _pickDocument();
    } else {
      await _pickPhoto(choice == 'camera' ? ImageSource.camera : ImageSource.gallery);
    }
  }

  Widget _attachOption(BuildContext ctx, String key, IconData icon, Color color) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.pop(ctx, key),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircleAvatar(radius: 28, backgroundColor: color, child: Icon(icon, color: AppColors.surface)),
          const SizedBox(height: 8),
          Text(tr(key), style: Theme.of(context).textTheme.bodySmall),
        ]),
      ),
    );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    // Camera: standard system permission dialog. Gallery: Android Photo Picker (no permission needed).
    if (source == ImageSource.camera && !await CameraPermission.ensure(context)) return;
    final XFile? picked;
    try {
      picked = await ImagePicker().pickImage(source: source);
    } catch (e) {
      debugPrint('Image pick failed: $e');
      return;
    }
    if (picked == null) return;

    // Shrink + convert to WebP on the phone (faster upload). The server re-encodes too.
    Uint8List? bytes;
    var name = 'photo_${DateTime.now().millisecondsSinceEpoch}.webp';
    try {
      bytes = await FlutterImageCompress.compressWithFile(
        picked.path,
        minWidth: 1600,
        minHeight: 1600,
        quality: 75,
        format: CompressFormat.webp,
      );
    } catch (e) {
      debugPrint('WebP compress failed: $e');
    }
    if (bytes == null) {
      bytes = await picked.readAsBytes();
      name = picked.name;
    }
    if (bytes.length > _maxUploadBytes) {
      _snack(tr('tooBig'));
      return;
    }
    if (!mounted) return;

    final caption = await _confirmPhoto(bytes);
    if (caption == null) return;
    await _sendLocal(ChatMessage(
      id: 0,
      clientId: _newClientId(),
      type: 'image',
      body: caption.isEmpty ? null : caption,
      senderRole: _chat?.myRole ?? 'devotee',
      isMine: true,
      createdAt: DateTime.now(),
      sendState: ChatSendState.sending,
      localBytes: bytes,
      localFileName: name,
    ));
  }

  /// Preview with an optional caption. Returns the caption, or null if cancelled.
  Future<String?> _confirmPhoto(Uint8List bytes) {
    final caption = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        contentPadding: const EdgeInsets.all(12),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.5),
              child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(bytes, fit: BoxFit.contain)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: caption,
              maxLines: 3,
              minLines: 1,
              decoration: InputDecoration(hintText: tr('caption'), border: const OutlineInputBorder()),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('cancel'))),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, caption.text.trim()), child: Text(tr('send'))),
        ],
      ),
    ).whenComplete(caption.dispose);
  }

  Future<void> _pickDocument() async {
    final List<PlatformFile> picked;
    try {
      picked = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['pdf']);
    } catch (e) {
      debugPrint('Document pick failed: $e');
      return;
    }
    if (picked.isEmpty) return;
    final file = picked.first;
    final bytes = await file.readAsBytes();
    if (bytes.length > _maxUploadBytes) {
      _snack(tr('tooBig'));
      return;
    }
    await _sendLocal(ChatMessage(
      id: 0,
      clientId: _newClientId(),
      type: 'document',
      senderRole: _chat?.myRole ?? 'devotee',
      isMine: true,
      createdAt: DateTime.now(),
      sendState: ChatSendState.sending,
      localBytes: bytes,
      localFileName: file.name,
    ));
  }

  // ------------------------------------------------------------------ handler actions

  Future<void> _runAction(String action) async {
    if (action == 'details') {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => BookingDetailScreen(bookingNo: widget.bookingNo)));
      return;
    }
    if (action == 'refresh') {
      await _loadAll();
      return;
    }
    if (action == 'to_completed' || action == 'to_cancelled') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(tr('sure')),
          content: Text(action == 'to_completed' ? tr('completeHint') : tr('cancelHint')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('no'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('yes'))),
          ],
        ),
      );
      if (ok != true) return;
    }

    setState(() => _busyAction = true);
    String? error;
    if (action.startsWith('to_')) {
      final res = await BookingApi.update(widget.bookingNo, status: action.substring(3));
      error = res.ok ? null : res.message;
      if (res.data != null) _booking = res.data;
    } else {
      final res = await BookingApi.chatAction(widget.bookingNo, action);
      error = res.ok ? null : res.message;
      if (res.data != null) _chat = res.data;
    }
    if (!mounted) return;
    setState(() => _busyAction = false);
    if (error != null) _snack(error);
    await _pollNow();
    widget.onChanged?.call();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ------------------------------------------------------------------ files

  /// Photos and PDFs open inside the app; "Save" downloads a copy.
  Future<void> _openFile(ChatFile f, {bool download = false}) async {
    if (f.url == null) return;
    final downloadUri = BookingApi.absolute(f.url!, download: true);
    if (download) {
      await launchUrl(downloadUri, mode: LaunchMode.externalApplication);
      return;
    }
    await openBookingFile(context, url: BookingApi.absolute(f.url!), downloadUrl: downloadUri, name: f.name, isImage: f.isImage);
  }

  // ------------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      _header(),
      if (_busyAction) const LinearProgressIndicator(minHeight: 2, color: AppColors.primary),
      if (_offline) _offlineBanner(),
      _expiryBanner(),
      Expanded(child: ColoredBox(color: AppColors.background, child: _body())),
      ColoredBox(color: AppColors.background, child: _composer()),
    ]);
  }

  Widget _header() {
    final text = Theme.of(context).textTheme;
    final b = _booking;
    final chat = _chat;
    final actions = <PopupMenuEntry<String>>[
      PopupMenuItem(value: 'details', child: Text(tr('details'))),
      if (b != null && b.canManage) ...[
        const PopupMenuDivider(),
        ...b.allowedNextStatuses.map((s) => PopupMenuItem(value: 'to_$s', child: Text(tr('to_$s')))),
      ],
      if (chat != null && chat.canReopen) PopupMenuItem(value: 'reopen', child: Text(tr('reopen'))),
      if (chat != null && chat.canClose) PopupMenuItem(value: 'close', child: Text(tr('close'))),
    ];

    return Material(
      color: AppColors.surface,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
        child: Row(children: [
          if (widget.onBack != null)
            IconButton(icon: const Icon(Icons.arrow_back), color: AppColors.textPrimary, onPressed: widget.onBack)
          else
            const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: () => _runAction('details'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b?.serviceTitle ?? widget.bookingNo,
                    style: text.bodyLarge?.copyWith(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(
                  [
                    if (b != null && b.canManage && b.customerName != null) b.customerName!,
                    if (b != null && !b.canManage && b.astrologerNames.isNotEmpty) b.astrologerNames.join(', '),
                    widget.bookingNo,
                  ].join(' · '),
                  style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ]),
            ),
          ),
          if (b != null) BookingStatusChip(status: b.status, lang: _lang),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
            onSelected: _runAction,
            itemBuilder: (_) => actions,
          ),
        ]),
      ),
    );
  }

  /// Shown only when the server can't be reached; the only place with a manual retry.
  Widget _offlineBanner() {
    return Material(
      color: AppColors.statusCancelledBg,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        child: Row(children: [
          const Icon(Icons.wifi_off_rounded, size: 18, color: AppColors.statusCancelled),
          const SizedBox(width: 10),
          Expanded(
            child: Text(tr('offline'), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textPrimary)),
          ),
          TextButton(onPressed: _loadAll, child: Text(tr('tryAgain'))),
        ]),
      ),
    );
  }

  Widget _expiryBanner() {
    final chat = _chat;
    final exp = chat?.filesExpireAt;
    if (chat == null || exp == null || chat.filesDeleted || exp.difference(DateTime.now()).inDays > 5) {
      return const SizedBox.shrink();
    }
    final date = '${exp.day.toString().padLeft(2, '0')}-${exp.month.toString().padLeft(2, '0')}-${exp.year}';
    return Container(
      width: double.infinity,
      color: AppColors.statusAcceptedBg,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(children: [
        const Icon(Icons.warning_amber_rounded, color: AppColors.statusAccepted),
        const SizedBox(width: 10),
        Expanded(
          child: Text(tr('expiring').replaceAll('{date}', date),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textPrimary)),
        ),
      ]),
    );
  }

  Widget _body() {
    if (_loading && _messages.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_error != null && _messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_error!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _loadAll, child: Text(tr('tryAgain'))),
          ]),
        ),
      );
    }

    return LayoutBuilder(builder: (context, constraints) {
        final bubbleMax = min(constraints.maxWidth * 0.78, 520.0);
        // Booking details are shown as the first "message" once the oldest messages are loaded
        final booking = _booking;
        final showSummary = booking != null && !_hasMoreBefore && !_loadingOlder;
        final count = _messages.length + (_loadingOlder ? 1 : 0) + (showSummary ? 1 : 0);
        return ListView.builder(
          controller: _scroll,
          reverse: true,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
          itemCount: count,
          itemBuilder: (_, i) {
            if (i >= _messages.length) {
              if (showSummary) {
                return Column(children: [
                  if (booking.createdAt != null) _dateChip(booking.createdAt!),
                  _summaryBubble(booking, bubbleMax),
                ]);
              }
              return const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))),
              );
            }
            final index = _messages.length - 1 - i; // reversed list
            final m = _messages[index];
            final prev = index > 0 ? _messages[index - 1] : null;
            final showDate = prev == null
                ? !(showSummary && booking.createdAt != null && _sameDay(booking.createdAt!, m.createdAt))
                : !_sameDay(prev.createdAt, m.createdAt);
            final showName = !m.isMine && !m.isSystem && (prev == null || prev.senderRole != m.senderRole || prev.isSystem || showDate);
            return Column(children: [
              if (showDate) _dateChip(m.createdAt),
              m.isSystem ? _systemBubble(m) : _bubble(m, bubbleMax, showName),
            ]);
          },
        );
      });
  }

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  // ------------------------------------------------------------------ booking details bubble

  static const Map<String, Map<String, String>> _s = {
    'title': {'en': '📋 Booking details', 'kn': '📋 ಬುಕಿಂಗ್ ವಿವರಗಳು', 'hi': '📋 बुकिंग विवरण'},
    'fee': {'en': 'Consultation fee', 'kn': 'ಸಮಾಲೋಚನಾ ಶುಲ್ಕ', 'hi': 'परामर्श शुल्क'},
    'paid': {'en': 'Paid', 'kn': 'ಪಾವತಿಸಲಾಗಿದೆ', 'hi': 'भुगतान किया'},
    'total': {'en': 'Total', 'kn': 'ಒಟ್ಟು', 'hi': 'कुल'},
  };

  String _st(String key) => _s[key]?[_lang] ?? _s[key]?['en'] ?? key;

  String _money(double v) => '₹${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)}';

  String _answerValue(BookingAnswer a) {
    final v = a.value;
    if (v == null || v.isEmpty) return '-';
    if (a.type == 'date') {
      final d = DateTime.tryParse(v);
      if (d != null) return '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
    }
    if (a.type == 'time') {
      final p = v.split(':');
      final h = int.tryParse(p[0]) ?? 0;
      return '${h % 12 == 0 ? 12 : h % 12}:${p.length > 1 ? p[1] : '00'} ${h < 12 ? 'AM' : 'PM'}';
    }
    return v;
  }

  /// Opens a booking-form upload (photo → viewer, PDF → browser) via a short-lived link.
  Future<void> _openFormFile(BookingFile f) async {
    final res = await BookingApi.fileUrl(widget.bookingNo, f.id);
    if (!mounted) return;
    final uri = res.data;
    if (uri == null) {
      _snack(res.message ?? tr('removed'));
      return;
    }
    await openBookingFile(
      context,
      url: uri,
      downloadUrl: uri.replace(queryParameters: {...uri.queryParameters, 'download': '1'}),
      name: f.originalName,
      isImage: f.isImage,
    );
  }

  Widget _summaryBubble(ServiceBooking b, double maxWidth) {
    final text = Theme.of(context).textTheme;
    final mine = !b.canManage; // the devotee sent these details
    final lines = b.answers.where((a) => !a.isFile).toList();

    Widget row(String label, String value, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              flex: 5,
              child: Text(label, style: text.bodySmall?.copyWith(color: AppColors.textSecondary)),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 6,
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: text.bodySmall?.copyWith(color: AppColors.textPrimary, fontWeight: bold ? FontWeight.bold : FontWeight.w500),
              ),
            ),
          ]),
        );

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        decoration: BoxDecoration(
          color: mine ? AppColors.statusAcceptedBg : AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(mine ? 14 : 4),
            bottomRight: Radius.circular(mine ? 4 : 14),
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          if (!mine && b.customerName != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(b.customerName!, style: text.bodySmall?.copyWith(color: AppColors.accent, fontWeight: FontWeight.bold)),
            ),
          Text(_st('title'), style: text.bodyMedium?.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          const SizedBox(height: 2),
          Text(b.serviceTitle, style: text.bodySmall?.copyWith(color: AppColors.primaryDark, fontWeight: FontWeight.w600)),
          const Divider(height: 14, color: AppColors.border),
          if (b.items.isNotEmpty)
            ...b.items.map((it) => row('• ${it.text}', _money(it.price)))
          else
            row(_st('fee'), _money(b.amount)),
          row(b.status == 'pending_payment' ? _st('total') : '${_st('total')} (${_st('paid')})', _money(b.amount), bold: true),
          if (lines.isNotEmpty) ...[
            const Divider(height: 14, color: AppColors.border),
            ...lines.map((a) => row(a.label, _answerValue(a))),
          ],
          if (b.files.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: b.files.map((f) {
              return ActionChip(
                avatar: Icon(
                  f.deleted ? Icons.block : (f.isImage ? Icons.image_outlined : Icons.picture_as_pdf_outlined),
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                label: Text(
                  f.deleted ? '${f.fieldLabel} · ${tr('removed')}' : f.fieldLabel,
                  style: text.bodySmall?.copyWith(color: AppColors.textPrimary),
                ),
                backgroundColor: AppColors.surface,
                side: const BorderSide(color: AppColors.border),
                onPressed: f.deleted ? null : () => _openFormFile(f),
              );
            }).toList()),
          ],
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${b.bookingNo}${b.createdAt != null ? ' · ${_time(b.createdAt!)}' : ''}',
              style: text.bodySmall?.copyWith(color: AppColors.textMuted, fontSize: 11),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _dateChip(DateTime d) {
    final now = DateTime.now();
    final label = _sameDay(d, now)
        ? tr('today')
        : _sameDay(d, now.subtract(const Duration(days: 1)))
            ? tr('yesterday')
            : '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
        child: Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
      ),
    );
  }

  Widget _systemBubble(ChatMessage m) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: AppColors.infoBg, borderRadius: BorderRadius.circular(12)),
        child: Text(
          ChatSystemText.text(m.body ?? '', m.meta, _lang, forManager: _chat?.isManager ?? false),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textPrimary),
        ),
      ),
    );
  }

  String _time(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  Widget _bubble(ChatMessage m, double maxWidth, bool showName) {
    final text = Theme.of(context).textTheme;
    final mine = m.isMine;
    final bg = mine ? AppColors.statusAcceptedBg : AppColors.surface;

    Widget? statusIcon;
    if (mine) {
      statusIcon = switch (m.sendState) {
        ChatSendState.sending => const Icon(Icons.schedule, size: 14, color: AppColors.textMuted),
        ChatSendState.failed => const Icon(Icons.error_outline, size: 14, color: AppColors.statusCancelled),
        ChatSendState.sent => Icon(
            m.id <= _readByOthers ? Icons.done_all : Icons.done,
            size: 15,
            color: m.id <= _readByOthers ? AppColors.statusInTransit : AppColors.textMuted,
          ),
      };
    }

    final content = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      if (showName && m.senderName != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(m.senderName!, style: text.bodySmall?.copyWith(color: AppColors.accent, fontWeight: FontWeight.bold)),
        ),
      if (m.type == 'image') _imageContent(m, maxWidth),
      if (m.type == 'document') _documentContent(m),
      if ((m.body ?? '').isNotEmpty)
        Padding(
          padding: EdgeInsets.only(top: m.type == 'text' ? 0 : 6),
          child: SelectableText(m.body!, style: text.bodyMedium?.copyWith(color: AppColors.textPrimary)),
        ),
      const SizedBox(height: 4),
      Row(mainAxisSize: MainAxisSize.min, children: [
        Text(_time(m.createdAt), style: text.bodySmall?.copyWith(color: AppColors.textMuted, fontSize: 11)),
        if (statusIcon != null) ...[const SizedBox(width: 4), statusIcon],
      ]),
      if (m.sendState == ChatSendState.failed)
        Text(tr('retry'), style: text.bodySmall?.copyWith(color: AppColors.statusCancelled, fontSize: 11)),
    ]);

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onTap: m.sendState == ChatSendState.failed ? () => _sendLocal(m) : null,
        child: Container(
          constraints: BoxConstraints(maxWidth: maxWidth),
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(14),
              topRight: const Radius.circular(14),
              bottomLeft: Radius.circular(mine ? 14 : 4),
              bottomRight: Radius.circular(mine ? 4 : 14),
            ),
          ),
          child: content,
        ),
      ),
    );
  }

  Widget _imageContent(ChatMessage m, double maxWidth) {
    final f = m.file;
    final width = maxWidth - 20;
    double ratio = 4 / 3;
    if (f?.width != null && f?.height != null && f!.height! > 0) ratio = (f.width! / f.height!).clamp(0.5, 2.0);

    Widget image;
    if (m.localBytes != null && f == null) {
      image = Image.memory(Uint8List.fromList(m.localBytes!), fit: BoxFit.cover);
    } else if (f == null || f.deleted || f.url == null) {
      return _removedFile();
    } else {
      image = Image.network(
        BookingApi.absolute(f.url!).toString(),
        fit: BoxFit.cover,
        loadingBuilder: (_, child, progress) =>
            progress == null ? child : const Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
        errorBuilder: (_, _, _) => const Center(child: Icon(Icons.broken_image_outlined, color: AppColors.textMuted)),
      );
    }

    return GestureDetector(
      onTap: f == null ? null : () => _openFile(f),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(width: width, height: width / ratio, child: ColoredBox(color: AppColors.background, child: image)),
      ),
    );
  }

  Widget _documentContent(ChatMessage m) {
    final f = m.file;
    if (f != null && (f.deleted || f.url == null)) return _removedFile();
    final name = f?.name ?? m.localFileName ?? 'document';
    final size = f?.sizeBytes ?? m.localBytes?.length ?? 0;
    final sizeText = size > 1048576 ? '${(size / 1048576).toStringAsFixed(1)} MB' : '${max(1, size ~/ 1024)} KB';
    final text = Theme.of(context).textTheme;

    return InkWell(
      onTap: f == null ? null : () => _openFile(f),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(10)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.picture_as_pdf_outlined, color: AppColors.statusCancelled, size: 32),
          const SizedBox(width: 10),
          Flexible(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              Text(sizeText, style: text.bodySmall?.copyWith(color: AppColors.textMuted)),
            ]),
          ),
          if (f != null)
            IconButton(
              tooltip: tr('save'),
              icon: const Icon(Icons.download_rounded, color: AppColors.textSecondary),
              onPressed: () => _openFile(f, download: true),
            ),
        ]),
      ),
    );
  }

  Widget _removedFile() => Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.block, size: 18, color: AppColors.textMuted),
        const SizedBox(width: 6),
        Text(tr('removed'), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted, fontStyle: FontStyle.italic)),
      ]);

  Widget _composer() {
    final chat = _chat;
    final text = Theme.of(context).textTheme;
    if (chat == null) return const SizedBox.shrink();

    if (!chat.canSend) {
      return SafeArea(
        top: false,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          color: AppColors.surface,
          child: Text(
            chat.lockedReason == 'cancelled' ? tr('cancelled') : tr('completed'),
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                IconButton(
                  tooltip: tr('document'),
                  icon: const Icon(Icons.attach_file, color: AppColors.textSecondary),
                  onPressed: _openAttachMenu,
                ),
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 5,
                    maxLength: 4000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: tr('type'),
                      border: InputBorder.none,
                      counterText: '',
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: tr('camera'),
                  icon: const Icon(Icons.photo_camera_outlined, color: AppColors.textSecondary),
                  onPressed: () => _pickPhoto(ImageSource.camera),
                ),
              ]),
            ),
          ),
          const SizedBox(width: 6),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _input,
            builder: (_, value, _) => CircleAvatar(
              radius: 24,
              backgroundColor: value.text.trim().isEmpty ? AppColors.border : AppColors.primary,
              child: IconButton(
                tooltip: tr('send'),
                icon: const Icon(Icons.send_rounded, color: AppColors.surface),
                onPressed: value.text.trim().isEmpty ? null : _sendText,
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
