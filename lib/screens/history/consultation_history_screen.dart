import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../models/consultation_history_model.dart';
import '../../models/invoice_model.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/app_button_content.dart';
import '../../widgets/google_translate_button.dart';
import '../astrology/navagraha_result_screen.dart';
import '../astrology/chandrodaya_result_screen.dart';
import 'invoice_detail_screen.dart';

class ConsultationHistoryScreen extends StatefulWidget {
  final bool showBackButton;

  const ConsultationHistoryScreen({
    super.key,
    this.showBackButton = true,
  });

  @override
  State<ConsultationHistoryScreen> createState() => _ConsultationHistoryScreenState();
}

class _ConsultationHistoryScreenState extends State<ConsultationHistoryScreen> {
  List<ConsultationHistoryModel> _history = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    final user = FirebaseAuth.instance.currentUser;
    final userId = user?.uid ?? 'guest_user';
    final items = await ApiService.getUserHistory(userId);
    if (mounted) {
      setState(() {
        _history = items;
        _isLoading = false;
      });
    }
  }

  Future<void> _openInvoice(ConsultationHistoryModel item) async {
    final invoice = await ApiService.getInvoiceByOrderId(item.orderId);
    final defaultTitle = item.serviceSlug == 'chandrodaya_prashna'
        ? 'Chandrodaya Prashna'
        : 'Navagraha Chintamani';
    final targetInvoice = invoice ??
        InvoiceModel(
          id: item.orderId,
          invoiceNumber: item.invoiceNumber ?? 'INV-${item.orderId}',
          orderId: item.orderId,
          userId: item.userId,
          userName: FirebaseAuth.instance.currentUser?.displayName ?? 'Devotee',
          userEmail: FirebaseAuth.instance.currentUser?.email,
          serviceSlug: item.serviceSlug,
          serviceTitle: defaultTitle,
          amount: item.amount,
          currency: item.currency,
          razorpayPaymentId: item.razorpayPaymentId,
          razorpayOrderId: item.razorpayOrderId,
          issuedAt: item.createdAt,
        );

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => InvoiceDetailScreen(invoice: targetInvoice),
        ),
      );
    }
  }

  void _openSavedReading(ConsultationHistoryModel item) {
    if (item.serviceSlug == 'chandrodaya_prashna') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChandrodayaResultScreen(
            selectedNumber: item.answerId,
            resultData: {
              'id': item.answerId,
              'kn': item.answerKn,
              'en': item.answerEn,
              'hi': item.answerHi,
            },
            orderId: item.orderId,
          ),
        ),
      );
      return;
    }

    final questionData = {
      'id': item.questionId,
      'question': {
        'kn': item.questionKn,
        'en': item.questionEn,
        'hi': item.questionHi,
      },
      'answers': [
        {
          'id': item.answerId,
          'kn': item.answerKn,
          'en': item.answerEn,
          'hi': item.answerHi,
        }
      ],
    };

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NavagrahaResultScreen(
          questionData: questionData,
          selectedAnswerId: item.answerId,
          orderId: item.orderId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String lang = context.locale.languageCode;
    if (!['kn', 'en', 'hi'].contains(lang)) {
      lang = 'kn';
    }

    final titles = {
      'kn': 'ನನ್ನ ಪ್ರಶ್ನೆಗಳು ಮತ್ತು ರಸೀದಿಗಳು',
      'en': 'My Consultations & Invoices',
      'hi': 'मेरे परामर्श और रसीदें',
    };
    final emptyTexts = {
      'kn': 'ಇನ್ನೂ ಯಾವುದೇ ಪಾವತಿಸಿದ ಪ್ರಶ್ನೆಗಳಿಲ್ಲ.',
      'en': 'No paid consultations found yet.',
      'hi': 'अभी तक कोई भुगतान किया गया परामर्श नहीं है।',
    };
    final viewAnswerLabels = {
      'kn': 'ಉತ್ತರ ನೋಡಿ',
      'en': 'View Answer',
      'hi': 'उत्तर देखें',
    };
    final viewInvoiceLabels = {
      'kn': 'ಇನ್‌ವಾಯ್ಸ್ (Invoice)',
      'en': 'Paid Invoice',
      'hi': 'इनवॉइस (Invoice)',
    };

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
                // Header Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                  child: Row(
                    children: [
                      if (widget.showBackButton)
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
                              size: 18,
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 40),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          titles[lang] ?? titles['en']!,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.displayMedium,
                        ),
                      ),
                      const GoogleTranslateButton(),
                      const SizedBox(width: 4),
                      IconButton(
                        onPressed: _loadHistory,
                        icon: const Icon(Icons.refresh, color: AppColors.primary),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: _isLoading
                      ? const SkeletonHistoryList()
                      : _history.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24.0),
                                child: Text(
                                  emptyTexts[lang] ?? emptyTexts['en']!,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                              itemCount: _history.length,
                              itemBuilder: (context, index) {
                                final item = _history[index];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 14.0),
                                  child: Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          // Top Metadata Row
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Flexible(
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.background,
                                                    borderRadius: BorderRadius.circular(6),
                                                    border: Border.all(color: AppColors.border),
                                                  ),
                                                  child: Text(
                                                    '${item.serviceSlug == 'chandrodaya_prashna' ? 'Chandrodaya' : 'Cowrie'} #${item.answerId.toString().padLeft(2, '0')} • ₹${item.amount.toStringAsFixed(0)}',
                                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                          color: AppColors.primaryDark,
                                                          fontWeight: FontWeight.bold,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Flexible(
                                                child: Text(
                                                  item.createdAt,
                                                  textAlign: TextAlign.right,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: Theme.of(context).textTheme.bodySmall,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),

                                          // Question
                                          Text(
                                            item.getQuestion(lang),
                                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                                  color: AppColors.textPrimary,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                          ),
                                          const SizedBox(height: 8),

                                          // Answer preview
                                          Text(
                                            item.getAnswer(lang),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context).textTheme.bodyLarge,
                                          ),
                                          const SizedBox(height: 14),

                                          // Action Buttons: View Full Answer & View Paid Invoice
                                          Row(
                                            children: [
                                              Expanded(
                                                child: ElevatedButton(
                                                  onPressed: () => _openSavedReading(item),
                                                  child: AppButtonContent(
                                                    icon: const Icon(Icons.visibility, size: 18),
                                                    label: Text(
                                                      viewAnswerLabels[lang] ?? 'View',
                                                      textAlign: TextAlign.center,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: OutlinedButton(
                                                  onPressed: () => _openInvoice(item),
                                                  child: AppButtonContent(
                                                    icon: const Icon(Icons.receipt_long, size: 18),
                                                    label: Text(
                                                      viewInvoiceLabels[lang] ?? 'Invoice',
                                                      textAlign: TextAlign.center,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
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
