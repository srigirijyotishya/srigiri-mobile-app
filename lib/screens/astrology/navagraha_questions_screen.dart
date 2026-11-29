import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../utils/app_colors.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/google_translate_button.dart';
import '../history/consultation_history_screen.dart';
import 'cowrie_shuffle_screen.dart';

class NavagrahaQuestionsScreen extends StatefulWidget {
  const NavagrahaQuestionsScreen({super.key});

  @override
  State<NavagrahaQuestionsScreen> createState() => _NavagrahaQuestionsScreenState();
}

class _NavagrahaQuestionsScreenState extends State<NavagrahaQuestionsScreen> {
  List<dynamic> _questions = [];
  Map<String, dynamic> _titleData = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final String response = await rootBundle.loadString('assets/files/navagraha_chintamani.json');
      final data = await json.decode(response);
      setState(() {
        _titleData = data['title'] ?? {};
        _questions = data['questions'] ?? [];
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading json: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    String lang = context.locale.languageCode;
    if (!['kn', 'en', 'hi'].contains(lang)) {
      lang = 'kn'; // default to Kannada if unsupported
    }

    final subtitles = {
      'kn': 'ನಿಮ್ಮ ಪ್ರಶ್ನೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'en': 'Select your question',
      'hi': 'अपना प्रश्न चुनें',
    };
    final subtitleText = subtitles[lang] ?? subtitles['kn']!;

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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Bar (Back & History Buttons)
                Padding(
                  padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0, bottom: 8.0),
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
                          child: const Icon(Icons.arrow_back_ios_new, size: 20, color: AppColors.primary),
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
                              child: const Icon(Icons.history, size: 20, color: AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                // Scrollable Content
                Expanded(
                  child: _isLoading 
                    ? const SkeletonQuestionList()
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        itemCount: _questions.length + 1, // +1 for the header
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return _buildHeader(context, lang, subtitleText);
                          }
                          
                          final question = _questions[index - 1];
                          final questionText = question['question'][lang] ?? question['question']['kn'];
                          final numberString = (index).toString().padLeft(2, '0');
                          
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => CowrieShuffleScreen(
                                      questionData: question,
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFCF6ED), // Light beige matching the card
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.textPrimary.withValues(alpha: 0.05),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    )
                                  ]
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                child: Row(
                                  children: [
                                    // Number Badge
                                    Container(
                                      width: 45,
                                      height: 45,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(color: const Color(0xFFFDE4B5), width: 3),
                                        color: Colors.white,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        numberString,
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    
                                    // Question Text
                                    Expanded(
                                      child: Text(
                                        questionText,
                                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                          color: AppColors.primaryDark,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                    
                                    // Arrow Button
                                    const SizedBox(width: 12),
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFFDE4B5),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.primary),
                                    )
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
          )
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String lang, String subtitleText) {
    String titleText = _titleData[lang] ?? _titleData['kn'] ?? "ನವಗ್ರಹ ಚಿಂತಾಮಣಿ";

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 30, height: 1, color: AppColors.primary),
            const SizedBox(width: 8),
            const Text(
              "ॐ",
              style: TextStyle(color: AppColors.primary, fontSize: 32, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 8),
            Container(width: 30, height: 1, color: AppColors.primary),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          titleText,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.bold,
            fontSize: 28,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitleText,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        const Icon(Icons.local_florist, color: AppColors.gold, size: 28),
        const SizedBox(height: 32),
      ],
    );
  }
}
