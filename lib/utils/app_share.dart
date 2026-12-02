import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// "Share App": opens Android's share sheet (WhatsApp, Telegram, SMS, …) with the app's share
/// image (logo card, assets/logo/share_card.jpg) plus a short message and the Play Store link,
/// in the user's app language.
class AppShare {
  static const playStoreUrl = 'https://play.google.com/store/apps/details?id=com.shrigirijyotishya.sirigiri';
  static const _imageAsset = 'assets/logo/share_card.jpg';

  static const Map<String, String> _message = {
    'en': '🙏 Shrigiri Jyotishya – Vedic astrology in your pocket.\n'
        'Daily Sri Giri Panchanga with Rahu Kala reminders, Vivaha & Grihapravesha muhurtas, '
        'Navagraha Chintamani, consultations with astrologers and sacred pooja items.\n\n'
        'Download now:',
    'kn': '🙏 ಶ್ರೀಗಿರಿ ಜ್ಯೋತಿಷ್ಯ – ನಿಮ್ಮ ಕೈಯಲ್ಲೇ ವೈದಿಕ ಜ್ಯೋತಿಷ್ಯ.\n'
        'ಪ್ರತಿದಿನದ ಶ್ರೀ ಗಿರಿ ಪಂಚಾಂಗ, ರಾಹು ಕಾಲ ಜ್ಞಾಪನೆ, ವಿವಾಹ ಮತ್ತು ಗೃಹಪ್ರವೇಶ ಮುಹೂರ್ತಗಳು, '
        'ನವಗ್ರಹ ಚಿಂತಾಮಣಿ, ಜ್ಯೋತಿಷಿಗಳೊಂದಿಗೆ ಸಮಾಲೋಚನೆ ಮತ್ತು ಪೂಜಾ ಸಾಮಗ್ರಿಗಳು.\n\n'
        'ಈಗಲೇ ಡೌನ್‌ಲೋಡ್ ಮಾಡಿ:',
    'hi': '🙏 श्रीगिरि ज्योतिष्य – आपकी जेब में वैदिक ज्योतिष।\n'
        'रोज़ का श्री गिरि पंचांग, राहु काल अनुस्मारक, विवाह और गृहप्रवेश मुहूर्त, '
        'नवग्रह चिंतामणि, ज्योतिषियों से परामर्श और पूजा सामग्री।\n\n'
        'अभी डाउनलोड करें:',
  };

  static Future<void> shareApp(BuildContext context) async {
    final lang = context.locale.languageCode;
    await shareText(context, '${_message[lang] ?? _message['en']!}\n$playStoreUrl');
  }

  /// Share sheet with the app's share image and [text].
  static Future<void> shareText(BuildContext context, String text) async {
    // Needed on tablets / iPad so the share popup has an anchor
    final box = context.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;

    final image = await _imageFile();
    await SharePlus.instance.share(
      ShareParams(
        text: text,
        subject: 'Shrigiri Jyotishya',
        files: image == null ? null : [XFile(image.path, mimeType: 'image/jpeg')],
        sharePositionOrigin: origin,
      ),
    );
  }

  /// The share image copied from the app's assets to a temp file (other apps can't read assets).
  /// Null if anything fails — then only the text is shared.
  static Future<File?> _imageFile() async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/shrigiri_jyotishya.jpg');
      if (!await file.exists()) {
        final data = await rootBundle.load(_imageAsset);
        await file.writeAsBytes(data.buffer.asUint8List(), flush: true);
      }
      return file;
    } catch (e) {
      debugPrint('Share image not available: $e');
      return null;
    }
  }
}
