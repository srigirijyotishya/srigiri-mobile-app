// [Chat #25 & #27: Google Sign-In with Firebase Auth & Credential Manager]
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'api_service.dart';

class AuthService {
  // Singleton pattern to ensure single instance across the app
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  // Cached initialization future so GoogleSignIn.instance.initialize is invoked strictly once
  static Future<void>? _initFuture;
  // Guard against duplicate / concurrent sign-in taps
  static bool _isSigningIn = false;

  // Web OAuth Client ID from google-services.json (client_type: 3)
  static const String _webClientId =
      "51277123232-kmnfq9rvs1o89dcf1h10umj59ue7vac3.apps.googleusercontent.com";

  /// Ensures GoogleSignIn.instance is initialized exactly once per app run
  static Future<void> ensureInitialized() {
    _initFuture ??= GoogleSignIn.instance.initialize(
      serverClientId: _webClientId,
    );
    return _initFuture!;
  }

  /// Triggers standard Google Sign-In using Firebase Authentication (ID Token only)
  Future<dynamic> signInWithGoogle() async {
    // Prevent duplicate sign-in calls if already in progress
    if (_isSigningIn) {
      debugPrint("AuthService: Sign-in already in progress, ignoring duplicate call.");
      return "Canceled";
    }

    _isSigningIn = true;

    try {
      // 1. Ensure GoogleSignIn 7.x is initialized exactly once
      await ensureInitialized();

      // 2. Trigger the Google authentication flow
      final GoogleSignInAccount googleUser;
      try {
        googleUser = await _googleSignIn.authenticate();
      } on GoogleSignInException catch (e) {
        if (e.code == GoogleSignInExceptionCode.canceled) {
          debugPrint("AuthService: Devotee canceled Google sign-in.");
          return "Canceled";
        }
        debugPrint("AuthService: GoogleSignInException (${e.code}): ${e.description}");
        return "Google Sign-In Error: ${e.description ?? e.code.name}";
      } catch (e) {
        debugPrint("AuthService: Google authentication error: $e");
        return "Authentication error: $e";
      }

      // 3. Obtain the OpenID Connect ID token from authentication
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;
      final String? idToken = googleAuth.idToken;

      if (idToken == null || idToken.isEmpty) {
        debugPrint("AuthService: No Google ID Token received.");
        return "Failed to retrieve Google ID Token. Please verify Google Play Services.";
      }

      // 4. Create Firebase Auth credential using the ID token (no scopes or access token needed)
      final AuthCredential credential = GoogleAuthProvider.credential(
        idToken: idToken,
      );

      // 5. Authenticate with Firebase
      final UserCredential userCredential = await _auth.signInWithCredential(credential);
      final User? fbUser = userCredential.user;

      // 6. Sync devotee profile with backend MySQL database
      if (fbUser != null) {
        String? googleProviderUid;
        for (final info in fbUser.providerData) {
          if (info.providerId == 'google.com') {
            googleProviderUid = info.uid;
            break;
          }
        }

        // Sync devotee profile with backend MySQL database
        try {
          final syncResult = await ApiService.syncUserWithBackend(
            firebaseUid: fbUser.uid,
            googleId: googleProviderUid ?? googleUser.id,
            name: fbUser.displayName ?? googleUser.displayName ?? 'Devotee',
            email: fbUser.email ?? googleUser.email,
            emailVerified: fbUser.emailVerified,
            phone: fbUser.phoneNumber,
            photoUrl: fbUser.photoURL ?? googleUser.photoUrl,
          );
          debugPrint("AuthService: MySQL user sync response: $syncResult");
        } catch (e) {
          debugPrint("AuthService: Warning - Backend MySQL sync error: $e");
        }
      }

      return userCredential;
    } on FirebaseAuthException catch (e) {
      debugPrint("AuthService: FirebaseAuthException (${e.code}): ${e.message}");
      return "Firebase Auth Error: ${e.message ?? e.code}";
    } catch (e) {
      debugPrint("AuthService: Unexpected error during Google Sign In: $e");
      return "Sign-In Error: $e";
    } finally {
      _isSigningIn = false;
    }
  }

  /// Handle Sign Out
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (e) {
      debugPrint("AuthService: Error during Google sign out: $e");
    }
    await _auth.signOut();
  }
}
