import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import '../utils/app_colors.dart';
import '../widgets/google_translate_button.dart';
// [Chat #25: "now i want to proceduce with google sign in button what are the thing steps i need to follow"]
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLoading = false;

  Future<void> _handleGoogleLogin() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final result = await AuthService().signInWithGoogle();

      if (!mounted) return;

      if (result is UserCredential) {
        // Successfully authenticated & synced with MySQL users table!
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      } else {
        // Canceled or error message
        final message = result is String ? result : 'Google sign-in was canceled.';
        // If not a quiet user cancel, show a notification to devotee
        if (!message.toLowerCase().contains('canceled') && !message.toLowerCase().contains('user canceled')) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message),
              backgroundColor: AppColors.favorite,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sign-in error: $e'),
            backgroundColor: AppColors.favorite,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth >= 600;
    final maxContentWidth = isTablet ? 580.0 : 420.0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/images/loginscreen.png'),
              fit: BoxFit.cover,
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                // TOP RIGHT TRANSLATE DROPDOWN
                Positioned(
                  top: isTablet ? 24 : 16,
                  right: isTablet ? 24 : 16,
                  child: const GoogleTranslateButton(),
                ),

                // RESPONSIVE CENTERED CONTENT
                Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxContentWidth),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // 1. TOP LOGO & BRAND SUBTITLE
                          Column(
                            children: [
                              SizedBox(height: isTablet ? 36 : 20),
                              Image.asset(
                                'assets/logo/logo.png',
                                width: isTablet ? 150 : 120,
                                height: isTablet ? 150 : 120,
                                fit: BoxFit.contain,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "app_subtitle".tr(),
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  letterSpacing: 2.0,
                                  fontSize: isTablet ? 12 : 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),

                          const Spacer(),

                          // 2. BOTTOM ACTION & INFORMATION BLOCK (Grouped to prevent overlap)
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Guided by tradition sacred tag
                              Icon(Icons.spa, color: AppColors.gold, size: isTablet ? 28 : 22),
                              const SizedBox(height: 8),
                              Text(
                                "guided_by_tradition".tr(),
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                                  fontStyle: FontStyle.italic,
                                  fontSize: isTablet ? 22 : 18,
                                  color: AppColors.surface,
                                ),
                              ),

                              SizedBox(height: isTablet ? 28 : 20),

                              // Google Login Button (Comfortable, spacious pill)
                              Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: _isLoading ? null : _handleGoogleLogin,
                                  borderRadius: BorderRadius.circular(32),
                                  child: Container(
                                    width: double.infinity,
                                    height: isTablet ? 64 : 58,
                                    padding: const EdgeInsets.symmetric(horizontal: 20),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(32),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.15),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: _isLoading
                                        ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                                        : Row(
                                            crossAxisAlignment: CrossAxisAlignment.center,
                                            children: [
                                              Image.asset(
                                                'assets/images/search.png',
                                                width: isTablet ? 32 : 28,
                                                height: isTablet ? 32 : 28,
                                                fit: BoxFit.contain,
                                              ),
                                              Expanded(
                                                child: Padding(
                                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                                  child: Text(
                                                    'login_button'.tr(),
                                                    textAlign: TextAlign.center,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                                      fontWeight: FontWeight.w700,
                                                      color: AppColors.textPrimary,
                                                      fontSize: isTablet ? 18 : 16,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              Icon(
                                                Icons.chevron_right_rounded,
                                                color: AppColors.textPrimary,
                                                size: isTablet ? 28 : 24,
                                              ),
                                            ],
                                          ),
                                  ),
                                ),
                              ),

                              SizedBox(height: isTablet ? 28 : 22),

                              // 3 Feature Icons Row
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildFeatureIcon(context, Icons.security, "feature_secure".tr(), isTablet),
                                  _buildFeatureIcon(context, Icons.person_outline, "feature_personalized".tr(), isTablet),
                                  _buildFeatureIcon(context, Icons.spa_outlined, "feature_wisdom".tr(), isTablet),
                                ],
                              ),

                              SizedBox(height: isTablet ? 26 : 20),

                              // Sri Sailam Location Footer
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(width: 24, height: 1, color: AppColors.textMuted),
                                  const SizedBox(width: 8),
                                  Text(
                                    "location".tr(),
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      letterSpacing: 2.5,
                                      fontSize: isTablet ? 12 : 10,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(width: 24, height: 1, color: AppColors.textMuted),
                                ],
                              ),

                              SizedBox(height: isTablet ? 20 : 12),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureIcon(BuildContext context, IconData icon, String text, bool isTablet) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: AppColors.gold, size: isTablet ? 32 : 26),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textPrimary,
              fontSize: isTablet ? 13 : 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
