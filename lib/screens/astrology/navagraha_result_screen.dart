import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../models/invoice_model.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_button_content.dart';
import '../../widgets/google_translate_button.dart';
import '../home_screen.dart';
import '../history/invoice_detail_screen.dart';
import '../history/consultation_history_screen.dart';

class NavagrahaResultScreen extends StatelessWidget {
  final Map<String, dynamic> questionData;
  final int selectedAnswerId;
  final InvoiceModel? invoice;
  final int? orderId;

  const NavagrahaResultScreen({
    super.key,
    required this.questionData,
    required this.selectedAnswerId,
    this.invoice,
    this.orderId,
  });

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

    final questionMap = questionData['question'] as Map<String, dynamic>?;
    final questionText = questionMap?[lang] ?? questionMap?['kn'] ?? '';
    final answers = (questionData['answers'] as List<dynamic>?) ?? [];

    // Find the answer corresponding to selectedAnswerId
    final matchedAnswer = answers.firstWhere(
      (a) => a['id'] == selectedAnswerId,
      orElse: () => answers.isNotEmpty ? answers.first : {'id': 1},
    );

    final answerText = matchedAnswer[lang] ?? matchedAnswer['kn'] ?? '';
    final numberString = selectedAnswerId.toString().padLeft(2, '0');

    final localizedLabels = {
      'header': {
        'kn': 'ದೈವಿಕ ಫಲಿತಾಂಶ',
        'en': 'Divine Revelation',
        'hi': 'दैवीय फलादेश',
      },
      'your_question': {
        'kn': 'ನೀವು ಕೇಳಿದ ಪ್ರಶ್ನೆ',
        'en': 'Your Question',
        'hi': 'आपका प्रश्न',
      },
      'selected_cowrie': {
        'kn': 'ತೆರೆದ ಕವಡೆಗಳ ಸಂಖ್ಯೆ: $numberString / ೦೯',
        'en': 'Opened Cowries Count: $numberString / 09',
        'hi': 'खुली कौड़ियों की संख्या: $numberString / 09',
      },
      'cowrie_guidance': {
        'kn': 'ಕವಡೆ ಶಾಸ್ತ್ರದ ನುಡಿ',
        'en': 'Sacred Cowrie Guidance',
        'hi': 'कौड़ी शास्त्र का संदेश',
      },
      'view_invoice': {
        'kn': 'ಪಾವತಿ ರಸೀದಿ ನೋಡಿ (Paid Invoice)',
        'en': 'View Paid Invoice',
        'hi': 'भुगतान रसीद देखें (Paid Invoice)',
      },
      'ask_another': {
        'kn': 'ಇನ್ನೊಂದು ಪ್ರಶ್ನೆ ಕೇಳಿ',
        'en': 'Ask Another Question',
        'hi': 'अन्य प्रश्न पूछें',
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
                // Top App Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                  child: Row(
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
                      const Spacer(),
                      Text(
                        getLabel('header'),
                        style: Theme.of(context).textTheme.displayMedium?.copyWith(
                              color: AppColors.primaryDark,
                            ),
                      ),
                      const Spacer(),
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
                                  builder: (context) => const ConsultationHistoryScreen(),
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
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                    child: Column(
                      children: [
                        // Sacred Om symbol
                        Text(
                          "ॐ",
                          style: Theme.of(context).textTheme.displayLarge?.copyWith(
                                color: AppColors.primary,
                              ),
                        ),
                        const SizedBox(height: 12),

                        // Question Card
                        Card(
                          margin: EdgeInsets.zero,
                          color: AppColors.surface,
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.help_outline, size: 16, color: AppColors.primary),
                                    const SizedBox(width: 6),
                                    Text(
                                      getLabel('your_question'),
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  questionText,
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                        height: 1.3,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Divine Answer Card
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.border, width: 2),
                          ),
                          padding: const EdgeInsets.all(22.0),
                          child: Column(
                            children: [
                              // Number Badge & Title with Cowrie Icon
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Image.asset(
                                    'assets/images/cowrie_open.png',
                                    height: 38,
                                    fit: BoxFit.contain,
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(20),
                                      color: AppColors.background,
                                      border: Border.all(color: AppColors.primary, width: 2),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      numberString,
                                      style: Theme.of(context).textTheme.displayMedium?.copyWith(
                                            color: AppColors.primary,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),

                              Text(
                                getLabel('selected_cowrie'),
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),

                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16.0),
                                child: Divider(color: AppColors.border, thickness: 1),
                              ),

                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.wb_sunny_outlined, size: 18, color: AppColors.gold),
                                  const SizedBox(width: 8),
                                  Text(
                                    getLabel('cowrie_guidance'),
                                    style: Theme.of(context).textTheme.displayMedium?.copyWith(
                                          color: AppColors.primaryDark,
                                        ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.wb_sunny_outlined, size: 18, color: AppColors.gold),
                                ],
                              ),
                              const SizedBox(height: 16),

                              // Answer Text
                              Text(
                                answerText,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                      height: 1.5,
                                    ),
                              ),
                              const SizedBox(height: 16),

                              const Icon(Icons.spa, color: AppColors.gold, size: 24),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Paid Invoice Button (if invoice or orderId exists)
                        if (invoice != null || orderId != null) ...[
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: () => _openInvoice(context),
                              child: AppButtonContent(
                                icon: const Icon(Icons.receipt_long, color: AppColors.primary),
                                label: Text(
                                  getLabel('view_invoice'),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],

                        // Action Buttons
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            child: AppButtonContent(
                              icon: const Icon(Icons.replay),
                              label: Text(
                                getLabel('ask_another'),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(builder: (context) => const HomeScreen()),
                                (route) => false,
                              );
                            },
                            child: AppButtonContent(
                              icon: const Icon(Icons.home, color: AppColors.primary),
                              label: Text(
                                getLabel('home'),
                                textAlign: TextAlign.center,
                              ),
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
