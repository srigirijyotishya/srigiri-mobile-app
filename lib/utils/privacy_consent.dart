import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

/// Privacy policy link (Play Store requires a public page), from PRIVACY_POLICY_URL in .env.
class PrivacyConsent {
  static Uri? get policyUri {
    final url = (dotenv.env['PRIVACY_POLICY_URL'] ?? '').trim();
    return url.isEmpty ? null : Uri.tryParse(url);
  }

  static Future<void> openPolicy() async {
    final uri = policyUri;
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

/// Camera access via the standard Android system permission dialog.
///
/// Only the camera needs a permission. The gallery uses Android's Photo Picker and documents use the
/// system file chooser, which need no permission (as required by Play's Photo and Video Permissions policy).
/// On iOS, image_picker shows the system prompt itself with the reason from Info.plist.
class CameraPermission {
  static const _reasonTitle = 'Allow camera access';
  static const _reason =
      'Shrigiri Jyotishya uses the camera only when you tap it, to take a photo you choose to send to your '
      'astrologer (for example, a house plan for Vastu). Photos are never taken in the background.';
  static const _blockedTitle = 'Camera access is off';
  static const _blocked = 'To take a photo, allow Camera for Shrigiri Jyotishya in Settings.';

  /// True when the camera may be used now.
  static Future<bool> ensure(BuildContext context) async {
    if (!Platform.isAndroid) return true;

    var status = await Permission.camera.status;
    if (status.isGranted) return true;

    if (status.isPermanentlyDenied) {
      if (context.mounted) await _openSettingsDialog(context);
      return false;
    }

    // Denied once before → explain why, then show the system dialog again
    if (await Permission.camera.shouldShowRequestRationale) {
      if (!context.mounted) return false;
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text(_reasonTitle),
          content: const Text(_reason),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Continue')),
          ],
        ),
      );
      if (go != true) return false;
    }

    status = await Permission.camera.request(); // standard system dialog: Allow / Don't allow
    if (status.isGranted) return true;
    if (status.isPermanentlyDenied && context.mounted) await _openSettingsDialog(context);
    return false;
  }

  static Future<void> _openSettingsDialog(BuildContext context) async {
    final open = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(_blockedTitle),
        content: const Text(_blocked),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Open Settings')),
        ],
      ),
    );
    if (open == true) await openAppSettings();
  }
}
