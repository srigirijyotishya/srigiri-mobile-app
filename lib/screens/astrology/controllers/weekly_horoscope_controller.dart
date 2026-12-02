import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../models/horoscope_model.dart';
import '../../../services/api_service.dart';
import '../../../services/translation_service.dart';
import '../../../utils/app_share.dart';

class WeeklyHoroscopeController extends ChangeNotifier {
  List<ZodiacSignModel> _zodiacSigns = [];
  ZodiacSignModel? _selectedSign;
  WeeklyHoroscopeModel? _horoscopeData;

  bool _isLoadingSigns = true;
  bool _isLoadingHoroscope = false;
  String? _horoscopeError;

  String? _translatedTitle;
  String? _translatedPrediction;
  String? _translatedParihara;
  String _currentTranslatedLang = 'kn';
  bool _isTranslating = false;
  bool _disposed = false;

  // Getters
  List<ZodiacSignModel> get zodiacSigns => _zodiacSigns;
  ZodiacSignModel? get selectedSign => _selectedSign;
  WeeklyHoroscopeModel? get horoscopeData => _horoscopeData;

  bool get isLoadingSigns => _isLoadingSigns;
  bool get isLoadingHoroscope => _isLoadingHoroscope;
  String? get horoscopeError => _horoscopeError;

  String? get translatedTitle => _translatedTitle;
  String? get translatedPrediction => _translatedPrediction;
  String? get translatedParihara => _translatedParihara;
  String get currentTranslatedLang => _currentTranslatedLang;
  bool get isTranslating => _isTranslating;

  String get displayTitle => _translatedTitle ?? _horoscopeData?.title ?? '';
  String get displayPrediction =>
      _translatedPrediction ?? _horoscopeData?.mainPredictionText ?? '';
  String? get displayParihara =>
      _translatedParihara ?? _horoscopeData?.pariharaText;
  bool get hasParihara => (displayParihara ?? '').trim().isNotEmpty;

  void init(String initialLang) {
    _currentTranslatedLang = initialLang;
    TranslationService.activeLanguageNotifier
        .addListener(_onGlobalLanguageChanged);
    loadZodiacSigns(currentLang: initialLang);
  }

  @override
  void dispose() {
    _disposed = true;
    TranslationService.activeLanguageNotifier
        .removeListener(_onGlobalLanguageChanged);
    super.dispose();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _onGlobalLanguageChanged() {
    final newLang = TranslationService.currentLanguage;
    if (_horoscopeData != null && newLang != _currentTranslatedLang) {
      updateTranslation(newLang);
    }
  }

  Future<void> loadZodiacSigns({String? currentLang}) async {
    _isLoadingSigns = true;
    _notify();

    final signs = await ApiService.getZodiacSigns();
    if (_disposed) return;

    _zodiacSigns = signs;
    _isLoadingSigns = false;
    _notify();

    if (signs.isNotEmpty) {
      selectZodiac(signs.first, currentLang: currentLang);
    }
  }

  Future<void> selectZodiac(
    ZodiacSignModel sign, {
    String? currentLang,
    VoidCallback? onScrollRequested,
  }) async {
    HapticFeedback.selectionClick();

    _selectedSign = sign;
    _isLoadingHoroscope = true;
    _horoscopeError = null;
    _translatedTitle = null;
    _translatedPrediction = null;
    _translatedParihara = null;
    _notify();

    final todayIso = DateTime.now().toIso8601String().split('T').first;
    final data = await ApiService.getWeeklyHoroscope(sign.id, date: todayIso);

    if (_disposed) return;

    _horoscopeData = data;
    _isLoadingHoroscope = false;
    if (data == null) {
      _horoscopeError = 'not_found';
    }
    _notify();

    if (data != null) {
      final targetLang = currentLang ?? _currentTranslatedLang;
      updateTranslation(targetLang);
      onScrollRequested?.call();
    }
  }

  Future<void> updateTranslation(String targetLang) async {
    if (_horoscopeData == null) return;
    _currentTranslatedLang = targetLang;

    if (targetLang == 'kn') {
      _translatedTitle = _horoscopeData!.title;
      _translatedPrediction = _horoscopeData!.mainPredictionText;
      _translatedParihara = _horoscopeData!.pariharaText;
      _isTranslating = false;
      _notify();
      return;
    }

    _isTranslating = true;
    _notify();

    try {
      final titleFut = TranslationService.translate(
        _horoscopeData!.title,
        from: 'kn',
        to: targetLang,
      );
      final predFut = TranslationService.translate(
        _horoscopeData!.mainPredictionText,
        from: 'kn',
        to: targetLang,
      );
      final pariharaFut = _horoscopeData!.pariharaText != null &&
              _horoscopeData!.pariharaText!.isNotEmpty
          ? TranslationService.translate(
              _horoscopeData!.pariharaText!,
              from: 'kn',
              to: targetLang,
            )
          : Future.value('');

      final results = await Future.wait([titleFut, predFut, pariharaFut]);
      if (_disposed || _currentTranslatedLang != targetLang) return;

      _translatedTitle = results[0];
      _translatedPrediction = results[1];
      _translatedParihara =
          results[2].isNotEmpty ? results[2] : _horoscopeData!.pariharaText;
      _isTranslating = false;
      _notify();
    } catch (e) {
      debugPrint('Error updating horoscope translation: $e');
      if (!_disposed) {
        _isTranslating = false;
        _notify();
      }
    }
  }

  String formatIsoDate(String rawIso) {
    if (rawIso.isEmpty) return '';
    try {
      final dt = DateTime.parse(rawIso).toLocal();
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return rawIso.split('T').first;
    }
  }

  /// Share sheet with the app's share image, like Profile → Share App, with this horoscope as text.
  /// The app link is near the top, because some apps cut long captions at the end.
  Future<void> shareHoroscope(BuildContext context, String lang) async {
    if (_horoscopeData == null) return;
    final startStr = formatIsoDate(_horoscopeData!.weekStartDate);
    final endStr = formatIsoDate(_horoscopeData!.weekEndDate);
    final parihara = displayParihara;
    final download = {'kn': 'ಆ್ಯಪ್ ಡೌನ್‌ಲೋಡ್ ಮಾಡಿ', 'hi': 'ऐप डाउनलोड करें'}[lang] ?? 'Download the app';
    final remedy = {'kn': 'ಪರಿಹಾರ', 'hi': 'परिहार'}[lang] ?? 'Remedy';

    final text = [
      '✨ ${_horoscopeData!.zodiacSignName} — $displayTitle ✨',
      '📅 $startStr - $endStr',
      '🔮 Shrigiri Jyotishya · $download:\n${AppShare.playStoreUrl}',
      '',
      displayPrediction,
      if (parihara != null && parihara.isNotEmpty) '\n$remedy: $parihara',
    ].join('\n').trim();

    await AppShare.shareText(context, text);
  }
}
