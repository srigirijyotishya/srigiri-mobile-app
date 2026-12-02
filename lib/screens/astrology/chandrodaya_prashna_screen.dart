import 'dart:async';
import 'dart:convert';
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
import '../../widgets/skeleton_loader.dart';
import '../../widgets/app_button_content.dart';
import '../../widgets/google_translate_button.dart';
import '../../utils/payment_security_validator.dart';
import '../history/consultation_history_screen.dart';
import 'chandrodaya_result_screen.dart';

class ChandrodayaPrashnaScreen extends StatefulWidget {
  const ChandrodayaPrashnaScreen({super.key});

  @override
  State<ChandrodayaPrashnaScreen> createState() =>
      _ChandrodayaPrashnaScreenState();
}

class _ChandrodayaPrashnaScreenState extends State<ChandrodayaPrashnaScreen> {
  static const Map<String, String> _defaultTitle = {
    'kn': 'ಚಂದ್ರೋದಯ ಪ್ರಶ್ನಾವಳಿ',
    'en': 'Chandrodaya Prashnavali',
    'hi': 'चन्द्रोदय प्रश्नावली',
  };

  static const Map<String, String> _defaultInstructions = {
    'kn':
        'ಯಾರಾದರೂ ಪ್ರಶ್ನೆ ಕೇಳಲು ಬಂದಾಗ, ಈ ಯಂತ್ರವನ್ನು ಉಪಯೋಗಿಸಬೇಕು. ಅವರಿಗೆ ಭಗವಾನ್ ಶಂಕರನ ಹೆಸರನ್ನು ತೆಗೆದುಕೊಂಡು ಯಂತ್ರದಲ್ಲಿಯ ಒಂದು ಅಂಕೆಯ ಮೇಲೆ ಕಣ್ಣು ಮುಚ್ಚಿಕೊಂಡು ಕೈ ಇಡಲು ಹೇಳಿರಿ. ಯಾವ ಅಂಕೆಯ ಮೇಲೆ ಕೈ ಇಡುವರೋ ಅದರ ಫಲವನ್ನು ತಿಳಿಸಿರಿ.',
    'en':
        'When someone comes to ask a question, use this chart. Ask them to remember Lord Shankara, close their eyes, and place their hand on one number in the chart. Explain the result associated with the number they touch.',
    'hi':
        'जब कोई व्यक्ति प्रश्न पूछने आए, तो इस चक्र का उपयोग करें। उससे भगवान शंकर का स्मरण करके आँखें बंद करके चक्र में किसी एक अंक पर हाथ रखने को कहें। फिर उस अंक से जुड़ा फल बताएं।',
  };

  static const List<Map<String, dynamic>> _defaultResults = [
    {
      'id': 1,
      'kn':
          'ನೀವು ಮನಸ್ಸಿನಲ್ಲಿ ಮಾಡಿಕೊಂಡ ಕಾರ್ಯವನ್ನು ಶಿವನು ಬೇಗ ಸಿದ್ಧಿಗೊಳಿಸುವನು. ಅದರಿಂದ ನಿಮಗೆ ಕಲ್ಯಾಣವೂ ಧನವೂ ದೊರೆಯುವುದು. ನಿಮ್ಮ ಎಲ್ಲಾ ಇಷ್ಟಗಳು ಪೂರ್ಣವಾಗುವವು. ಸಾಧ್ಯವಾದಲ್ಲಿ ಪ್ರತಿ ಸೋಮವಾರ ಶಿವ ಪೂಜೆ ಮಾಡಿರಿ.',
      'en':
          'Shiva will quickly bring the work you have in mind to completion. You will receive well-being and wealth, and your wishes will be fulfilled. If possible, worship Shiva every Monday.',
      'hi':
          'शिव आपके मन में रखे कार्य को शीघ्र पूरा करेंगे। आपको कल्याण और धन मिलेगा तथा आपकी इच्छाएँ पूरी होंगी। संभव हो तो प्रत्येक सोमवार शिव पूजा करें।',
    },
    {
      'id': 2,
      'kn':
          'ಈಗ ನಿಮ್ಮ ಸಂಕಷ್ಟಗಳು ದೂರವಾಗುವ ದಿನಗಳು ಬಂದಿವೆ. ಒಳ್ಳೆಯ ದಿನಗಳು ಸಮೀಪಿಸುವುದರಿಂದ ನಿಮ್ಮ ಕಾರ್ಯವು ಅದೃಷ್ಟಕ್ಕೆ ಅವಶ್ಯವಾಗಿ ಸಿದ್ಧಿಸುವುದು. ಕಾರ್ತಿಕ ಮಾಸದಿಂದ ನಿಮ್ಮ ಸಂತೋಷ ಹೆಚ್ಚಾಗುತ್ತದೆ. ಮನೆಯಲ್ಲಿ ಸಿದ್ಧಿವಿನಾಯಕನ ಪೂಜೆ ಮಾಡಿರಿ, ನಿತ್ಯವೂ ಬಿಲ್ವಪತ್ರೆಯನ್ನು ಅರ್ಪಿಸಿರಿ.',
      'en':
          'The time for your difficulties to pass has arrived. As good days approach, your work is likely to succeed. Your happiness will increase from the month of Kartika. Worship Siddhivinayaka at home and offer bilva leaves daily.',
      'hi':
          'आपके कष्ट दूर होने का समय आ गया है। अच्छे दिन निकट आने से आपका कार्य सफल होने की संभावना है। कार्तिक मास से आपकी प्रसन्नता बढ़ेगी। घर में सिद्धिविनायक की पूजा करें और प्रतिदिन बिल्वपत्र अर्पित करें।',
    },
    {
      'id': 3,
      'kn':
          'ನಿಮ್ಮ ಸಂಬಂಧಿಕರು ಮತ್ತು ಮಿತ್ರರಿಂದ ನಿಮಗೆ ಬಹಳ ಸಂತೋಷ ಪ್ರಾಪ್ತವಾಗುವುದು. ಈಗ ಒಳ್ಳೆಯ ದಿನಗಳು ಬಂದಿರುವುದರಿಂದ ಶುಭ ಕಾರ್ಯಗಳು ನೆರವೇರುವವು.',
      'en':
          'You will receive much happiness from your relatives and friends. As favorable days have arrived, auspicious activities will be accomplished.',
      'hi':
          'आपको रिश्तेदारों और मित्रों से बहुत प्रसन्नता मिलेगी। अनुकूल दिन आने से शुभ कार्य संपन्न होंगे।',
    },
    {
      'id': 4,
      'kn':
          'ನಿಮ್ಮ ಕಾರ್ಯವು ಬೇಗ ಈಡೇರುವುದರಿಂದ ಶತ್ರುಗಳ ಕುಚೇಷ್ಟೆಗೆ ಕಿವಿಗೊಡಬಾರದು. ಸದಾಕಾಲ ಭಗವಂತನಲ್ಲಿ ವಿಶ್ವಾಸವಿಡಿ. ನೀವು ಅವಶ್ಯವಾಗಿ ದುರ್ಗಾಮಾತೆಯ ಪೂಜೆಯನ್ನು ಮಾಡಿರಿ.',
      'en':
          'Your work will be completed soon, so do not pay heed to the mischief of enemies. Always trust the Divine. You should worship Goddess Durga.',
      'hi':
          'आपका कार्य शीघ्र पूरा होगा, इसलिए शत्रुओं की चालों पर ध्यान न दें। हमेशा भगवान पर विश्वास रखें। दुर्गा माता की पूजा करें।',
    },
    {
      'id': 5,
      'kn':
          'ನಿಮ್ಮ ಕಾರ್ಯವು ಅತ್ಯವಶ್ಯವಾಗಿ ಆಗೇ ಆಗುವುದು. ಭಗವಂತನ ಕೃಪೆಯಿಂದ ನಿಮಗೆ ಆನಂದದ ದಿನಗಳು ಪ್ರಾಪ್ತವಾಗುವವು. ಕೆಲದಿನಗಳ ನಂತರ ವ್ಯಾಪಾರದಲ್ಲಿ ಹೆಚ್ಚಾಗುವುದು. ನೀವು ಜಂಗಮರ ಸೇವೆಯಲ್ಲಿ ನಿರತರಾಗಬೇಕು.',
      'en':
          'Your work will certainly be accomplished. By divine grace, happy days will come. After some days, business will increase. You should engage in service to Jangamas.',
      'hi':
          'आपका कार्य अवश्य पूरा होगा। ईश्वर की कृपा से आनंद के दिन आएँगे। कुछ दिनों बाद व्यापार में वृद्धि होगी। आपको जंगमों की सेवा करनी चाहिए।',
    },
    {
      'id': 6,
      'kn':
          'ನಿಮ್ಮ ಮನೋರಥವು ಈಡೇರುವವು. ಭಗವಂತನ ಕೃಪೆಯಿಂದ ನಿಮಗೆ ಆನಂದದ ದಿನಗಳು ದೊರೆಯುವವು. ದ್ರವ್ಯ ಲಾಭವು ಹೆಚ್ಚಾಗುವುದು. ಮನಸ್ಸಿನ ಸಂಬಂಧ ನಿಮ್ಮ ಇಚ್ಛೆಗಳು ಪೂರ್ಣಗೊಳ್ಳುವವು. ನೀವು ಪ್ರಾಣಿ ಪಕ್ಷಿಗಳಿಗೆ ಆಹಾರವನ್ನು ಕೊಡುತ್ತಾ ಹೋಗಬೇಕು.',
      'en':
          'Your wish will be fulfilled. By divine grace, happy days will come and financial gain will increase. Your wishes will be fulfilled. Continue feeding animals and birds.',
      'hi':
          'आपकी मनोकामना पूरी होगी। ईश्वर की कृपा से आनंद के दिन आएँगे और धन लाभ बढ़ेगा। आपकी इच्छाएँ पूरी होंगी। पशु-पक्षियों को भोजन देते रहें।',
    },
    {
      'id': 7,
      'kn':
          'ನಿಮಗೆ ಗುಪ್ತ ಧನವು ದೊರೆಯುವುದು. ಅಲ್ಲದೆ ಪ್ರಿಯರಾದ ವ್ಯಕ್ತಿಗಳೊಂದಿಗೆ ನಿಮ್ಮ ಮಿಲನವಾಗುವುದು. ಪೂರ್ವ ಇಲ್ಲವೆ ಉತ್ತರ ದಿಕ್ಕಿನಿಂದ ಅಥವಾ ಬೇರೆ ಕಡೆಯಿಂದ ನಿಮಗೆ ಇಷ್ಟವಾದ ವಸ್ತು ಪ್ರಾಪ್ತಿಯಾಗುವುದು. ನೀವು ಭಗವಾನ್ ಶ್ರೀ ನರಸಿಂಹನ ಪೂಜೆ ಮಾಡುತ್ತಾ ಹೋಗಬೇಕು.',
      'en':
          'You will obtain hidden wealth and meet people dear to you. Something you desire may come from the east, north, or another direction. Continue worshipping Lord Narasimha.',
      'hi':
          'आपको गुप्त धन मिलेगा और प्रियजनों से मिलन होगा। पूर्व, उत्तर या किसी अन्य दिशा से आपकी मनचाही वस्तु प्राप्त हो सकती है। भगवान नरसिंह की पूजा करते रहें।',
    },
    {
      'id': 8,
      'kn':
          'ಈಗ ನಿಮಗೆ ಒಳ್ಳೆಯ ದಿನಗಳು ಇಲ್ಲದಿರುವುದರಿಂದ ನಿಮ್ಮ ಕಾರ್ಯವು ಸದ್ಯಕ್ಕೆ ಈಡೇರುವುದಿಲ್ಲ. ಸ್ವಲ್ಪ ಮಟ್ಟಿಗೆ ಹಾನಿಯಾಗಬಹುದು. ಆದರೆ ಭವಿಷ್ಯದಲ್ಲಿ ಮಾತ್ರ ನಿಮಗೆ ಒಳ್ಳೆಯ ದಿನಗಳು ಬರಲಿವೆ. ಅದಕ್ಕಾಗಿ ಭಯಪಡಬೇಕಾಗಿಲ್ಲ.',
      'en':
          'Because the present period is not favorable, your work may not be completed immediately. There may be some loss, but good days will come in the future, so do not be afraid.',
      'hi':
          'वर्तमान समय अनुकूल न होने के कारण आपका कार्य तुरंत पूरा नहीं होगा। कुछ हानि हो सकती है, लेकिन भविष्य में अच्छे दिन आएँगे, इसलिए डरने की आवश्यकता नहीं है।',
    },
    {
      'id': 9,
      'kn':
          'ನೀವು ಕೆಲ ದಿನಗಳಲ್ಲಿಯೇ ಕಾರ್ಯದಲ್ಲಿ ಅಡ್ಡಿ ಬರುವ ಸಂಭವವಿರುವುದು. ಅದಕ್ಕಾಗಿ ಗಾಬರಿಯಾಗದೆ ಶತ್ರುಗಳಿಂದ ನಿಮ್ಮನ್ನು ರಕ್ಷಿಸಿಕೊಳ್ಳುವ ಉಪಾಯವನ್ನು ಯೋಚಿಸಬೇಕು. ಭಗವಂತನನ್ನು ಸ್ಮರಿಸಿರಿ.',
      'en':
          'There may be a setback in your work within a few days. Do not panic; consider how to protect yourself from enemies and remember the Divine.',
      'hi':
          'कुछ दिनों में आपके कार्य में बाधा आने की संभावना है। घबराएँ नहीं; शत्रुओं से अपनी रक्षा करने का उपाय सोचें और भगवान का स्मरण करें।',
    },
    {
      'id': 10,
      'kn':
          'ಮೂರು ತಿಂಗಳುಗಳಲ್ಲಿ ಪೂರ್ವ ಅಥವಾ ಉತ್ತರ ದಿಕ್ಕಿನಿಂದ ನಿಮಗೆ ಧನ ಸಂಪಾದನೆಯ ಯೋಗವಿದೆ. ಆದರೆ ಅದೇ ವೇಳೆ ನಿಮಗೆ ಬೇರೆ ರೀತಿಯಲ್ಲಿ ದ್ರವ್ಯ ಅಪಹಾರವೂ ಸಂಭವಿಸಬಹುದು. ನೀವು ಸದಾಕಾಲದಲ್ಲಿ ಅನ್ನದಾನವನ್ನು ಮಾಡಬೇಕು.',
      'en':
          'Within three months, there may be an opportunity for financial gain from the east or north. However, money may also be lost in another way during that period. Continue giving food in charity.',
      'hi':
          'तीन महीनों के भीतर पूर्व या उत्तर दिशा से धन लाभ का योग है। हालांकि उसी समय किसी अन्य कारण से धन की हानि भी हो सकती है। अन्नदान करते रहें।',
    },
    {
      'id': 11,
      'kn':
          'ನಿಮಗೆ ಯಾತ್ರೆಯನ್ನು ಮಾಡಬೇಕೆಂಬ ಅಭಿಲಾಷೆಯು ಇದ್ದರೆ ಯಾತ್ರೆಯಿಂದ ನಿಮಗೆ ಕಲ್ಯಾಣವು ಲಭಿಸುವುದು. ಯಾತ್ರೆಯಿಂದ ನಿಮಗೆ ಕೆಲಮಟ್ಟಿಗೆ ಲಾಭ ದೊರೆಯುವುದು.',
      'en':
          'If you wish to undertake a journey, it will bring well-being and some benefit.',
      'hi':
          'यदि आप यात्रा करना चाहते हैं, तो उससे कल्याण और कुछ लाभ मिलेगा।',
    },
  ];

  Map<String, dynamic> _titleMap = Map<String, dynamic>.from(_defaultTitle);
  Map<String, dynamic> _instructionsMap =
      Map<String, dynamic>.from(_defaultInstructions);
  List<List<int>> _grid = [
    [1, 2, 1, 3],
    [5, 4, 5, 6],
    [3, 7, 8, 4],
    [6, 9, 10, 11],
  ];
  List<Map<String, dynamic>> _results =
      List<Map<String, dynamic>>.from(_defaultResults);
  bool _isLoading = false;

  // Selected cell coordinates & number
  int? _selectedRow;
  int? _selectedCol;
  int? _selectedNumber;

  // Animated meditation selection state
  bool _isMeditating = false;
  int? _highlightedRow;
  int? _highlightedCol;
  Timer? _meditationTimer;
  final Random _random = Random();

  // Dynamic price & Razorpay state
  double _dynamicPrice = 51.0;
  String? _backendKeyId;
  String _currentRazorpayOrderId = '';
  bool _isProcessingPayment = false;
  late Razorpay _razorpay;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);

    _loadPrashnavaliData();
    _fetchDynamicPricing();
  }

  Future<void> _loadPrashnavaliData() async {
    try {
      final jsonStr = await rootBundle
          .loadString('assets/files/chandrodaya_prashnavali.json');
      final data = json.decode(jsonStr) as Map<String, dynamic>;

      final section = data['section'] as Map<String, dynamic>? ?? {};
      final title = section['title'] as Map<String, dynamic>? ?? {};
      final instructions = data['instructions'] as Map<String, dynamic>? ?? {};

      final rawGrid = data['grid'] as List<dynamic>? ?? [];
      final parsedGrid = <List<int>>[];
      for (final row in rawGrid) {
        if (row is List) {
          parsedGrid.add(
            row.map((cell) => int.tryParse(cell.toString()) ?? 1).toList(),
          );
        }
      }

      final rawResults = data['results'] as List<dynamic>? ?? [];
      final parsedResults = <Map<String, dynamic>>[];
      for (final item in rawResults) {
        if (item is Map<String, dynamic>) {
          parsedResults.add(<String, dynamic>{
            'id': int.tryParse(item['id'].toString()) ?? 1,
            'kn': ChandrodayaResultScreen.cleanText(
              (item['kn'] ?? '').toString(),
            ),
            'en': ChandrodayaResultScreen.cleanText(
              (item['en'] ?? '').toString(),
            ),
            'hi': ChandrodayaResultScreen.cleanText(
              (item['hi'] ?? '').toString(),
            ),
          });
        }
      }

      if (mounted) {
        setState(() {
          if (title.isNotEmpty) _titleMap = title;
          if (instructions.isNotEmpty) _instructionsMap = instructions;
          if (parsedGrid.isNotEmpty) _grid = parsedGrid;
          if (parsedResults.isNotEmpty) _results = parsedResults;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Using built-in Chandrodaya data fallback: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _fetchDynamicPricing() async {
    final service = await ApiService.getServiceBySlug('chandrodaya_prashna');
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
    _meditationTimer?.cancel();
    _razorpay.clear();
    super.dispose();
  }

  void _selectCell(int row, int col) {
    if (_isMeditating || _isProcessingPayment) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _selectedRow = row;
      _selectedCol = col;
      _selectedNumber = _grid[row][col];
    });
  }

  void _startSacredTouchAnimation() {
    if (_isMeditating || _isProcessingPayment) return;
    HapticFeedback.mediumImpact();

    setState(() {
      _isMeditating = true;
      _selectedRow = null;
      _selectedCol = null;
      _selectedNumber = null;
    });

    int ticks = 0;
    const totalTicks = 14;
    _meditationTimer?.cancel();
    _meditationTimer = Timer.periodic(const Duration(milliseconds: 110), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      ticks++;
      final r = _random.nextInt(_grid.length);
      final c = _random.nextInt(_grid[r].length);
      HapticFeedback.selectionClick();

      if (ticks >= totalTicks) {
        t.cancel();
        HapticFeedback.heavyImpact();
        setState(() {
          _isMeditating = false;
          _highlightedRow = null;
          _highlightedCol = null;
          _selectedRow = r;
          _selectedCol = c;
          _selectedNumber = _grid[r][c];
        });
      } else {
        setState(() {
          _highlightedRow = r;
          _highlightedCol = c;
        });
      }
    });
  }

  Map<String, dynamic> _getMatchedResult(int number) {
    final sourceList = _results.isNotEmpty ? _results : _defaultResults;
    for (final item in sourceList) {
      final itemId = int.tryParse(item['id'].toString()) ?? 0;
      if (itemId == number) {
        return Map<String, dynamic>.from(item);
      }
    }
    return Map<String, dynamic>.from(sourceList.first);
  }

  Map<String, dynamic> _buildQuestionPayload(int chosenNum) {
    final matchedResult = _getMatchedResult(chosenNum);
    return <String, dynamic>{
      'id': chosenNum,
      'question': <String, dynamic>{
        'kn': 'ಚಂದ್ರೋದಯ ಪ್ರಶ್ನಾವಳಿ — ಆಯ್ಕೆ ಮಾಡಿದ ಅಂಕೆ: $chosenNum',
        'en': 'Chandrodaya Prashnavali — Selected Number: $chosenNum',
        'hi': 'चन्द्रोदय प्रश्नावली — चुना गया अंक: $chosenNum',
      },
      'answers': <Map<String, dynamic>>[matchedResult],
    };
  }

  Future<void> _openRazorpayCheckout() async {
    if (_selectedNumber == null || _isProcessingPayment) return;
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
    final userEmail = user?.email;
    final userPhone = phone.isEmpty ? user?.phoneNumber : phone;

    final orderRes = await ApiService.createRazorpayOrder(
      serviceSlug: 'chandrodaya_prashna',
      userId: userId,
      userName: userName,
      userEmail: userEmail,
      userPhone: userPhone,
      consultation: ApiService.consultationPayload(
        razorpayOrderId: '',
        serviceSlug: 'chandrodaya_prashna',
        userId: userId,
        userName: userName,
        questionData: _buildQuestionPayload(_selectedNumber!),
        selectedAnswerId: _selectedNumber!,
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
        ? (int.tryParse(orderRes['amount_paise'].toString()) ??
            (_dynamicPrice * 100).round())
        : (_dynamicPrice * 100).round();

    if (orderRes['amount'] != null) {
      _dynamicPrice =
          double.tryParse(orderRes['amount'].toString()) ?? _dynamicPrice;
    }

    final String rzpOrderId = orderRes['razorpay_order_id']?.toString() ?? '';
    final bool isFallbackOrder = orderRes['is_fallback'] == true;
    _currentRazorpayOrderId = rzpOrderId;

    final options = <String, dynamic>{
      'key': keyId,
      'amount': amountPaise,
      'name': 'Shrigiri Jyotishya',
      'description': 'Chandrodaya Prashnavali (#$_selectedNumber)',
      'timeout': 300,
      ...PaymentContact.checkoutOptions(phone),
      'theme': {
        'color': '#FFA500',
      },
      'external': {
        'wallets': ['paytm'],
      },
    };

    if (rzpOrderId.isNotEmpty &&
        !isFallbackOrder &&
        rzpOrderId.startsWith('order_')) {
      options['order_id'] = rzpOrderId;
      // Kept on the phone until the server confirms it: if Android closes the app during UPI,
      // the answer is still saved / shown once the payment is confirmed with Razorpay.
      final chosenNum = _selectedNumber ?? 1;
      await PendingPayment.save(ApiService.consultationPayload(
        razorpayOrderId: rzpOrderId,
        serviceSlug: 'chandrodaya_prashna',
        userId: userId,
        userName: userName,
        userEmail: userEmail,
        userPhone: userPhone,
        questionData: _buildQuestionPayload(chosenNum),
        selectedAnswerId: chosenNum,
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

  /// After a Razorpay payment, or straight away for admin / astrologer (free): save the answer
  /// and invoice on the server, then show the result.
  Future<void> _completeConsultation({
    required String orderId,
    required String paymentId,
    required String signature,
    required bool free,
  }) async {
    HapticFeedback.heavyImpact();
    final int chosenNum = _selectedNumber ?? 1;
    final matchedResult = _getMatchedResult(chosenNum);
    final questionPayload = _buildQuestionPayload(chosenNum);

    if (mounted) {
      setState(() => _isProcessingPayment = true);
    }

    InvoiceModel? invoice;
    try {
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

      final user = FirebaseAuth.instance.currentUser;
      final verify = ApiService.verifyPaymentAndSave(
        razorpayOrderId: rzpOrderId,
        razorpayPaymentId: rzpPaymentId,
        razorpaySignature: signature,
        serviceSlug: 'chandrodaya_prashna',
        userId: user?.uid ?? 'guest_user',
        userName: user?.displayName ?? 'Devotee',
        userEmail: user?.email,
        userPhone: user?.phoneNumber,
        questionData: questionPayload,
        selectedAnswerId: chosenNum,
      );
      // Paid: a full-screen loader while the server confirms (the user must not leave or pay again)
      invoice = free || !mounted ? await verify : await PendingPayment.withLoader(context, () => verify);
    } catch (e) {
      debugPrint('Error saving Chandrodaya verification: $e');
    } finally {
      if (mounted) {
        setState(() => _isProcessingPayment = false);
      }
    }

    if (!mounted) return;
    if (invoice == null) {
      // Not confirmed by the server: never claim "verified". The order stays pending on the phone.
      await PendingPayment.showNotConfirmed(context, free: free);
      return;
    }
    _openResult(chosenNum, matchedResult, invoice,
        free ? 'No payment needed (admin / astrologer). Answer saved.' : 'Payment Verified! Answer & Invoice Saved.');
  }

  void _openResult(int chosenNum, Map<String, dynamic> matchedResult, InvoiceModel? invoice, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChandrodayaResultScreen(
          selectedNumber: chosenNum,
          resultData: matchedResult,
          invoice: invoice,
          orderId: invoice?.orderId,
        ),
      ),
    );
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
        final chosenNum = _selectedNumber ?? 1;
        _openResult(chosenNum, _getMatchedResult(chosenNum), r.invoice, 'Payment received! Answer & Invoice Saved.');
        return;
      }
    }

    setState(() => _isProcessingPayment = false);
    String lang = context.locale.languageCode;
    final messages = {
      'kn': 'ಪಾವತಿ ವಿಫಲವಾಗಿದೆ ಅಥವಾ ರದ್ದುಗೊಳಿಸಲಾಗಿದೆ. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.',
      'en': 'Payment was cancelled or failed. Please try again.',
      'hi': 'भुगतान रद्द या विफल हो गया। कृपया पुनः प्रयास करें।',
    };
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.accent,
        content: Text(
          messages[lang] ?? messages['en']!,
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: AppColors.surface),
        ),
      ),
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {}

  @override
  Widget build(BuildContext context) {
    String lang = context.locale.languageCode;
    if (!['kn', 'en', 'hi'].contains(lang)) {
      lang = 'kn';
    }

    final titleText =
        (_titleMap[lang] ?? _titleMap['kn'] ?? 'ಚಂದ್ರೋದಯ ಪ್ರಶ್ನಾವಳಿ').toString();
    final instructionText = (_instructionsMap[lang] ??
            _instructionsMap['kn'] ??
            _defaultInstructions['kn']!)
        .toString();

    final priceStr = _dynamicPrice.toStringAsFixed(
      _dynamicPrice.truncateToDouble() == _dynamicPrice ? 0 : 2,
    );

    final labels = {
      'mantra': {
        'kn': '॥ ಶ್ರೀ ಚಂದ್ರಮೌಳೀಶ್ವರಾಯ ನಮಃ ॥',
        'en': '॥ Shri Chandramoulishwaraya Namah ॥',
        'hi': '॥ श्री चन्द्रमौलीश्वराय नमः ॥',
      },
      'touch_hint': {
        'kn':
            'ಕಣ್ಣು ಮುಚ್ಚಿ ಶಿವನನ್ನು ಸ್ಮರಿಸಿ ಕೆಳಗಿನ ಯಂತ್ರದ ಒಂದು ಚೌಕವನ್ನು ಸ್ಪರ್ಶಿಸಿ',
        'en':
            'Close your eyes, remember Lord Shiva, and touch any square in the Yantra below',
        'hi':
            'आँखें बंद कर भगवान शिव का स्मरण करें और नीचे यंत्र के किसी एक कोष्ठक को स्पर्श करें',
      },
      'sacred_pick_btn': {
        'kn': 'ಕಣ್ಣು ಮುಚ್ಚಿ ದೈವಿಕ ಆಯ್ಕೆ ಮಾಡಿ (Divine Touch)',
        'en': 'Close Eyes & Divine Touch',
        'hi': 'आँखें बंद कर दैवीय स्पर्श करें',
      },
      'selected_badge': {
        'kn': 'ನೀವು ಆಯ್ಕೆ ಮಾಡಿದ ಪವಿತ್ರ ಅಂಕೆ: ${_selectedNumber ?? ""}',
        'en': 'Selected Sacred Number: ${_selectedNumber ?? ""}',
        'hi': 'चुना गया पवित्र अंक: ${_selectedNumber ?? ""}',
      },
      'pay_btn': {
        'kn': 'ಫಲಿತಾಂಶ ನೋಡಲು ₹$priceStr ಪಾವತಿಸಿ',
        'en': 'Pay ₹$priceStr to View Phaladesh',
        'hi': 'फलादेश देखने के लिए ₹$priceStr भुगतान करें',
      },
      'tap_another': {
        'kn': 'ಬೇರೆ ಅಂಕೆ ಆಯ್ಕೆ ಮಾಡಲು ಇನ್ನೊಂದು ಚೌಕವನ್ನು ಸ್ಪರ್ಶಿಸಿ',
        'en': 'Touch another square if you wish to re-select',
        'hi': 'अन्य अंक चुनने के लिए किसी दूसरे कोष्ठक को स्पर्श करें',
      },
    };

    String getLabel(String key) =>
        labels[key]?[lang] ?? labels[key]?['kn'] ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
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
                // Top Bar (Back & History Buttons)
                Padding(
                  padding: const EdgeInsets.only(
                    left: 16.0,
                    right: 16.0,
                    top: 16.0,
                    bottom: 8.0,
                  ),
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
                            Icons.arrow_back_ios_new,
                            size: 20,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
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
                                  builder: (context) =>
                                      const ConsultationHistoryScreen(),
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
                  child: _isLoading
                      ? const SkeletonChandrodayaYantra()
                      : SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20.0,
                            vertical: 8.0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Sacred Invocation Mantra
                              Text(
                                getLabel('mantra'),
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppColors.accent,
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              const SizedBox(height: 10),

                              // Traditional Framed Title Box (matching the uploaded book scan)
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    border: Border.all(
                                      color: AppColors.textPrimary,
                                      width: 1.8,
                                    ),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    titleText,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .displayMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Vidhi / Instructions Card
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14.0),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: const BoxDecoration(
                                          color: AppColors.serviceChandrodayaBg,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.brightness_3,
                                          size: 20,
                                          color:
                                              AppColors.serviceChandrodayaIcon,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          instructionText,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: AppColors.textPrimary,
                                                height: 1.5,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Touch Instruction Caption
                              Text(
                                getLabel('touch_hint'),
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                              const SizedBox(height: 12),

                              // THE SACRED 4x4 CHANDRODAYA YANTRA GRID (exact match to scan)
                              Container(
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  border: Border.all(
                                    color: AppColors.textPrimary,
                                    width: 2.2,
                                  ),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Column(
                                  children: List.generate(_grid.length, (r) {
                                    final row = _grid[r];
                                    return Container(
                                      decoration: BoxDecoration(
                                        border: r < _grid.length - 1
                                            ? const Border(
                                                bottom: BorderSide(
                                                  color: AppColors.textPrimary,
                                                  width: 1.4,
                                                ),
                                              )
                                            : null,
                                      ),
                                      child: Row(
                                        children:
                                            List.generate(row.length, (c) {
                                          final number = row[c];
                                          final isSelected =
                                              _selectedRow == r &&
                                                  _selectedCol == c;
                                          final isHighlighted =
                                              _highlightedRow == r &&
                                                  _highlightedCol == c;

                                          Color cellBg = AppColors.surface;
                                          if (isSelected) {
                                            cellBg = AppColors.primary;
                                          } else if (isHighlighted) {
                                            cellBg =
                                                AppColors.serviceChandrodayaBg;
                                          }

                                          return Expanded(
                                            child: GestureDetector(
                                              onTap: () => _selectCell(r, c),
                                              child: AnimatedContainer(
                                                duration: const Duration(
                                                  milliseconds: 180,
                                                ),
                                                height: 74,
                                                alignment: Alignment.center,
                                                decoration: BoxDecoration(
                                                  color: cellBg,
                                                  border: c < row.length - 1
                                                      ? const Border(
                                                          right: BorderSide(
                                                            color: AppColors
                                                                .textPrimary,
                                                            width: 1.4,
                                                          ),
                                                        )
                                                      : null,
                                                ),
                                                child: Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Text(
                                                      '$number',
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .displayMedium
                                                          ?.copyWith(
                                                            color: isSelected
                                                                ? AppColors
                                                                    .surface
                                                                : AppColors
                                                                    .textPrimary,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                          ),
                                                    ),
                                                    if (isSelected)
                                                      const Icon(
                                                        Icons.auto_awesome,
                                                        size: 14,
                                                        color:
                                                            AppColors.surface,
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          );
                                        }),
                                      ),
                                    );
                                  }),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Auto / Meditation Touch Button
                              OutlinedButton(
                                onPressed: _isMeditating
                                    ? null
                                    : _startSacredTouchAnimation,
                                child: AppButtonContent(
                                  icon: const Icon(Icons.touch_app, size: 18),
                                  label: Text(
                                    getLabel('sacred_pick_btn'),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),

                              // Selected Number & Dynamic Payment CTA
                              if (_selectedNumber != null) ...[
                                const SizedBox(height: 20),
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppColors.gold,
                                      width: 1.8,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.check_circle,
                                            color: AppColors.primaryDark,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              getLabel('selected_badge'),
                                              textAlign: TextAlign.center,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyLarge
                                                  ?.copyWith(
                                                    color:
                                                        AppColors.textPrimary,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        getLabel('tap_another'),
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                      const SizedBox(height: 14),
                                      ElevatedButton(
                                        onPressed: _isProcessingPayment
                                            ? null
                                            : _openRazorpayCheckout,
                                        child: AppButtonContent(
                                          icon: _isProcessingPayment
                                              ? const SizedBox(
                                                  width: 18,
                                                  height: 18,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: AppColors.surface,
                                                  ),
                                                )
                                              : const Icon(
                                                  Icons.lock_open_rounded,
                                                  size: 18,
                                                ),
                                          label: Text(
                                            getLabel('pay_btn'),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              const SizedBox(height: 28),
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
}
