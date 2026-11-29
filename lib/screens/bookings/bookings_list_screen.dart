import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/booking_chat_model.dart';
import '../../models/service_booking_model.dart';
import '../../services/booking_api.dart';
import '../../utils/app_colors.dart';
import 'booking_chat_screen.dart';
import 'booking_detail_screen.dart';

/// "My bookings" (devotee) or "Bookings to handle" (astrologer: assigned to them; admin: all).
/// Phones: list → full-screen chat. Tablets (≥ 760 px wide): list and chat side by side.
class BookingsListScreen extends StatefulWidget {
  final bool inbox;

  const BookingsListScreen({super.key, this.inbox = false});

  @override
  State<BookingsListScreen> createState() => _BookingsListScreenState();
}

class _BookingsListScreenState extends State<BookingsListScreen> with WidgetsBindingObserver {
  static const double _wideBreakpoint = 760;

  List<ServiceBooking> _items = const [];
  String? _error;
  bool _loading = true;
  String? _filter; // inbox only: null = all active
  String? _selected; // tablet: open chat
  bool _offline = false;
  Timer? _auto;

  static const _filters = <String?>[null, 'confirmed', 'in_progress', 'completed', 'cancelled'];

  static const Map<String, Map<String, String>> _t = {
    'mine': {'en': 'My bookings', 'kn': 'ನನ್ನ ಬುಕಿಂಗ್‌ಗಳು', 'hi': 'मेरी बुकिंग'},
    'inbox': {'en': 'Bookings to handle', 'kn': 'ನಿರ್ವಹಿಸಬೇಕಾದ ಬುಕಿಂಗ್‌ಗಳು', 'hi': 'संभालने वाली बुकिंग'},
    'all': {'en': 'All', 'kn': 'ಎಲ್ಲಾ', 'hi': 'सभी'},
    'emptyMine': {
      'en': 'You have not booked any service yet.',
      'kn': 'ನೀವು ಇನ್ನೂ ಯಾವುದೇ ಸೇವೆಯನ್ನು ಬುಕ್ ಮಾಡಿಲ್ಲ.',
      'hi': 'आपने अभी तक कोई सेवा बुक नहीं की है।'
    },
    'emptyInbox': {'en': 'No bookings here.', 'kn': 'ಇಲ್ಲಿ ಯಾವುದೇ ಬುಕಿಂಗ್ ಇಲ್ಲ.', 'hi': 'यहाँ कोई बुकिंग नहीं है।'},
    'retry': {'en': 'Retry', 'kn': 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ', 'hi': 'पुनः प्रयास करें'},
    'offline': {'en': 'No connection.', 'kn': 'ಸಂಪರ್ಕವಿಲ್ಲ.', 'hi': 'कनेक्शन नहीं है।'},
    'photo': {'en': '📷 Photo', 'kn': '📷 ಫೋಟೋ', 'hi': '📷 फ़ोटो'},
    'document': {'en': '📄 Document', 'kn': '📄 ದಾಖಲೆ', 'hi': '📄 दस्तावेज़'},
    'you': {'en': 'You', 'kn': 'ನೀವು', 'hi': 'आप'},
    'awaiting': {'en': 'Payment not completed', 'kn': 'ಪಾವತಿ ಪೂರ್ಣಗೊಂಡಿಲ್ಲ', 'hi': 'भुगतान पूरा नहीं हुआ'},
    'pick': {'en': 'Select a booking to open the chat', 'kn': 'ಚಾಟ್ ತೆರೆಯಲು ಬುಕಿಂಗ್ ಆಯ್ಕೆಮಾಡಿ', 'hi': 'चैट खोलने के लिए बुकिंग चुनें'},
    'today': {'en': 'Today', 'kn': 'ಇಂದು', 'hi': 'आज'},
    'yesterday': {'en': 'Yesterday', 'kn': 'ನಿನ್ನೆ', 'hi': 'कल'},
  };

  String get _lang {
    final l = context.locale.languageCode;
    return ['en', 'kn', 'hi'].contains(l) ? l : 'en';
  }

  String tr(String key) => _t[key]?[_lang] ?? _t[key]?['en'] ?? key;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    // Keep unread counts / last messages fresh while this screen is open
    _auto = Timer.periodic(const Duration(seconds: 15), (_) => _load(quiet: true));
  }

  @override
  void dispose() {
    _auto?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load(quiet: true); // coming back → fresh data
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    final res = widget.inbox ? await BookingApi.inbox(status: _filter) : await BookingApi.mine();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res.data != null) _items = res.data!;
      _offline = res.data == null && res.statusCode == 0;
      if (!quiet || res.ok) _error = res.ok ? null : res.message;
    });
  }

  Future<void> _open(ServiceBooking b, bool wide) async {
    if (b.status == 'pending_payment') {
      // Unpaid: no chat yet, only the details
      await Navigator.push(context, MaterialPageRoute(builder: (_) => BookingDetailScreen(bookingNo: b.bookingNo)));
      return;
    }
    if (wide) {
      setState(() => _selected = b.bookingNo);
      return;
    }
    await Navigator.push(context, MaterialPageRoute(builder: (_) => BookingChatScreen(bookingNo: b.bookingNo)));
    if (mounted) _load(quiet: true);
  }

  // ------------------------------------------------------------------ formatting

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  String _when(DateTime? d) {
    if (d == null) return '';
    final now = DateTime.now();
    if (_sameDay(d, now)) {
      final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
      return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
    }
    if (_sameDay(d, now.subtract(const Duration(days: 1)))) return tr('yesterday');
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year % 100}';
  }

  String _money(double v) => '₹${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)}';

  String _preview(ServiceBooking b) {
    if (b.status == 'pending_payment') return tr('awaiting');
    final type = b.lastMessageType;
    if (type == null) return b.bookingNo;
    final mineRole = widget.inbox ? null : 'devotee';
    final prefix = (mineRole != null && b.lastMessageRole == mineRole) ? '${tr('you')}: ' : '';
    return switch (type) {
      'image' => '$prefix${tr('photo')}',
      'document' => '$prefix${tr('document')}',
      'system' => ChatSystemText.text(b.lastMessagePreview ?? '', null, _lang, forManager: widget.inbox)
          .replaceAll(RegExp(r'\s*\{\w+\}'), ''),
      _ => '$prefix${b.lastMessagePreview ?? ''}',
    };
  }

  // ------------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.inbox ? tr('inbox') : tr('mine')),
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(statusBarColor: AppColors.surface),
      ),
      body: LayoutBuilder(builder: (context, constraints) {
        final wide = constraints.maxWidth >= _wideBreakpoint;
        final list = _listColumn(wide);
        if (!wide) return list;
        return Row(children: [
          SizedBox(width: 380, child: list),
          const VerticalDivider(width: 1, color: AppColors.border),
          Expanded(
            child: _selected == null
                ? Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.forum_outlined, size: 56, color: AppColors.textMuted),
                      const SizedBox(height: 12),
                      Text(tr('pick'), style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                    ]),
                  )
                : BookingChatPane(
                    key: ValueKey(_selected),
                    bookingNo: _selected!,
                    onChanged: () => _load(quiet: true),
                  ),
          ),
        ]);
      }),
    );
  }

  Widget _listColumn(bool wide) {
    final text = Theme.of(context).textTheme;
    return Column(children: [
      if (_offline)
        Material(
          color: AppColors.statusCancelledBg,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
            child: Row(children: [
              const Icon(Icons.wifi_off_rounded, size: 18, color: AppColors.statusCancelled),
              const SizedBox(width: 10),
              Expanded(child: Text(tr('offline'), style: text.bodySmall?.copyWith(color: AppColors.textPrimary))),
              TextButton(onPressed: _load, child: Text(tr('retry'))),
            ]),
          ),
        ),
      if (widget.inbox)
        SizedBox(
          height: 50,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            children: _filters
                .map((f) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f == null ? tr('all') : BookingStatusText.label(f, _lang)),
                        selected: _filter == f,
                        selectedColor: AppColors.primary.withValues(alpha: 0.2),
                        onSelected: (_) {
                          setState(() => _filter = f);
                          _load();
                        },
                      ),
                    ))
                .toList(),
          ),
        ),
      Expanded(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _load,
          child: _loading && _items.isEmpty
              ? ListView(children: const [
                  SizedBox(height: 160),
                  Center(child: CircularProgressIndicator(color: AppColors.primary)),
                ])
              : _error != null && _items.isEmpty
                  ? ListView(padding: const EdgeInsets.all(24), children: [
                      const SizedBox(height: 80),
                      Text(_error!, textAlign: TextAlign.center, style: text.bodyMedium),
                      const SizedBox(height: 12),
                      Center(child: ElevatedButton(onPressed: _load, child: Text(tr('retry')))),
                    ])
                  : _items.isEmpty
                      ? ListView(padding: const EdgeInsets.all(24), children: [
                          const SizedBox(height: 80),
                          const Icon(Icons.event_note_outlined, size: 48, color: AppColors.textMuted),
                          const SizedBox(height: 12),
                          Text(widget.inbox ? tr('emptyInbox') : tr('emptyMine'),
                              textAlign: TextAlign.center, style: text.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                        ])
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 24),
                          itemCount: _items.length,
                          separatorBuilder: (_, _) => const Divider(height: 1, indent: 76, color: AppColors.border),
                          itemBuilder: (_, i) => _tile(_items[i], wide),
                        ),
        ),
      ),
    ]);
  }

  Widget _tile(ServiceBooking b, bool wide) {
    final text = Theme.of(context).textTheme;
    final unread = b.unreadCount;
    final selected = wide && _selected == b.bookingNo;
    final who = widget.inbox ? (b.customerName ?? b.serviceTitle) : b.serviceTitle;
    final initial = who.trim().isEmpty ? '?' : who.trim().characters.first.toUpperCase();

    return Material(
      color: selected ? AppColors.statusAcceptedBg : AppColors.surface,
      child: InkWell(
        onTap: () => _open(b, wide),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.primary.withValues(alpha: 0.15),
              child: Text(initial, style: text.bodyLarge?.copyWith(color: AppColors.primaryDark, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text(
                      widget.inbox ? '${b.customerName ?? '-'} · ${b.serviceTitle}' : b.serviceTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyLarge?.copyWith(fontWeight: unread > 0 ? FontWeight.bold : FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _when(b.lastMessageAt ?? b.createdAt),
                    style: text.bodySmall?.copyWith(
                      color: unread > 0 ? AppColors.primaryDark : AppColors.textMuted,
                      fontWeight: unread > 0 ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ]),
                const SizedBox(height: 4),
                Row(children: [
                  Expanded(
                    child: Text(
                      _preview(b),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: unread > 0 ? AppColors.textPrimary : AppColors.textSecondary),
                    ),
                  ),
                  if (unread > 0)
                    Container(
                      margin: const EdgeInsets.only(left: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      constraints: const BoxConstraints(minWidth: 22),
                      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
                      child: Text(
                        unread > 99 ? '99+' : '$unread',
                        textAlign: TextAlign.center,
                        style: text.bodySmall?.copyWith(color: AppColors.surface, fontWeight: FontWeight.bold),
                      ),
                    ),
                ]),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  BookingStatusChip(status: b.status, lang: _lang),
                  Text(_money(b.amount), style: text.bodySmall?.copyWith(color: AppColors.primaryDark, fontWeight: FontWeight.bold)),
                  Text(b.bookingNo, style: text.bodySmall?.copyWith(color: AppColors.textMuted)),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
