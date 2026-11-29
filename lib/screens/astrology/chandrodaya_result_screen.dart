import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../models/invoice_model.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/google_translate_button.dart';
import '../../widgets/app_button_content.dart';
import '../home_screen.dart';
import '../history/invoice_detail_screen.dart';
import '../history/consultation_history_screen.dart';

class ChandrodayaResultScreen extends StatelessWidget {
  final int selectedNumber;
  final Map<String, dynamic> resultData;
  final InvoiceModel? invoice;
  final int? orderId;

  const ChandrodayaResultScreen({
    super.key,
    required this.selectedNumber,
    required this.resultData,
    this.invoice,
    this.orderId,
  });

  /// Clean any editorial bracket notes like "[ಕೊನೆಯ ಪದಗಳು ಸ್ಪಷ್ಟವಿಲ್ಲ; ಪರಿಶೀಲಿಸಿ.]"
  static String cleanText(String raw) {
    return raw
        .replaceAll(RegExp(r'\s*\[.*?\]'), '')
        .replaceAll(RegExp(r'\s+\.\.\.$'), '.')
        .trim();
  }

  Future<void> _openInvoice(BuildContext context) async {
    InvoiceModel? targetInvoice = invoice;
    if (targetInvoice == null && orderId != null) {
      targetInvoice = await ApiService.getInvoiceByOrderId(orderId!);
    }

    if (targetInvoice != null && context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => InvoiceDetailScreen(invoice: targetInvoice!),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    String lang = context.locale.languageCode;
    if (!['kn', 'en', 'hi'].contains(lang)) {
      lang = 'kn';
    }

    final rawAnswer = (resultData[lang] ?? resultData['kn'] ?? '').toString();
    final answerText = cleanText(rawAnswer);
    final numberString = selectedNumber.toString().padLeft(2, '0');

    final localizedLabels = {
      'header': {
        'kn': 'ಚಂದ್ರೋದಯ ಪ್ರಶ್ನಾವಳಿ ಫಲಿತಾಂಶ',
        'en': 'Chandrodaya Prashnavali Result',
        'hi': 'चन्द्रोदय प्रश्नावली फलादेश',
      },
      'blessing': {
        'kn': '॥ ಓಂ ನಮಃ ಶಿವಾಯ ॥',
        'en': '॥ Om Namah Shivaya ॥',
        'hi': '॥ ॐ नमः शिवाय ॥',
      },
      'selected_number': {
        'kn': 'ನೀವು ಸ್ಪರ್ಶಿಸಿದ ಪವಿತ್ರ ಅಂಕೆ: $numberString',
        'en': 'Selected Sacred Number: $numberString',
        'hi': 'आपके द्वारा चुना गया पवित्र अंक: $numberString',
      },
      'guidance_title': {
        'kn': 'ಶ್ರೀ ಶಂಕರನ ದೈವಿಕ ಸಂದೇಶ',
        'en': 'Sacred Guidance of Lord Shankara',
        'hi': 'भगवान शंकर का दैवीय संदेश',
      },
      'view_invoice': {
        'kn': 'ಪಾವತಿ ರಸೀದಿ ನೋಡಿ (Paid Invoice)',
        'en': 'View Paid Invoice',
        'hi': 'भुगतान रसीद देखें (Paid Invoice)',
      },
      'ask_another': {
        'kn': 'ಮತ್ತೊಂದು ಅಂಕೆ ಆಯ್ಕೆ ಮಾಡಿ',
        'en': 'Consult Again',
        'hi': 'पुनः प्रश्न पूछें',
      },
      'home': {
        'kn': 'ಮುಖಪುಟಕ್ಕೆ ಮರಳಿ',
        'en': 'Back to Home',
        'hi': 'मुख्य पृष्ठ पर जाएँ',
      },
    };

    String getLabel(String key) =>
        localizedLabels[key]?[lang] ?? localizedLabels[key]?['kn'] ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/navagrahBG.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top Bar with Back & History buttons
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
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20.0,
                      vertical: 8.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Blessing Mantra
                        Text(
                          getLabel('blessing'),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.accent,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 6),

                        // Main Header
                        Text(
                          getLabel('header'),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.displayMedium,
                        ),
                        const SizedBox(height: 20),

                        // Selected Number Emblem Card
                        Center(
                          child: Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.gold,
                                width: 3,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Container(
                              width: 82,
                              height: 82,
                              decoration: BoxDecoration(
                                color: AppColors.serviceChandrodayaBg,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.border,
                                  width: 1.5,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '$selectedNumber',
                                style: Theme.of(context)
                                    .textTheme
                                    .displayLarge
                                    ?.copyWith(
                                      color: AppColors.serviceChandrodayaIcon,
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Selected Number Badge
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: AppColors.gold,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.auto_awesome,
                                  size: 18,
                                  color: AppColors.surface,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    getLabel('selected_number'),
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(
                                          color: AppColors.surface,
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Divine Answer Card
                        Card(
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.gold,
                                width: 2,
                              ),
                            ),
                            padding: const EdgeInsets.all(22.0),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.brightness_3,
                                      size: 20,
                                      color: AppColors.gold,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        getLabel('guidance_title'),
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .displayMedium
                                            ?.copyWith(
                                              color: AppColors.accent,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.brightness_3,
                                      size: 20,
                                      color: AppColors.gold,
                                    ),
                                  ],
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 14.0),
                                  child: Divider(
                                    color: AppColors.border,
                                    thickness: 1.2,
                                  ),
                                ),
                                Text(
                                  answerText,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.copyWith(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                        height: 1.65,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // View Paid Invoice Button
                        if (invoice != null || orderId != null) ...[
                          const SizedBox(height: 16),
                          OutlinedButton(
                            onPressed: () => _openInvoice(context),
                            child: AppButtonContent(
                              icon: const Icon(Icons.receipt_long, size: 18),
                              label: Text(
                                getLabel('view_invoice'),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 24),

                        // Action Buttons
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          child: AppButtonContent.textOnly(
                            label: Text(
                              getLabel('ask_another'),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const HomeScreen(),
                              ),
                              (route) => false,
                            );
                          },
                          child: AppButtonContent.textOnly(
                            label: Text(
                              getLabel('home'),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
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
