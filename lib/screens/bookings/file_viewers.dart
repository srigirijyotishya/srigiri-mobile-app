import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdfx/pdfx.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../utils/app_colors.dart';

/// Opens [url] in the right in-app viewer (photo or PDF).
Future<void> openBookingFile(BuildContext context, {required Uri url, required Uri downloadUrl, required String name, required bool isImage}) {
  return Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => isImage
          ? PhotoViewerScreen(url: url, downloadUrl: downloadUrl, title: name)
          : PdfViewerScreen(url: url, downloadUrl: downloadUrl, title: name),
    ),
  );
}

Future<void> _save(Uri downloadUrl) => launchUrl(downloadUrl, mode: LaunchMode.externalApplication);

AppBar _viewerBar(BuildContext context, String title, Uri downloadUrl, {bool dark = false}) {
  final fg = dark ? AppColors.surface : AppColors.textPrimary;
  final bg = dark ? AppColors.textPrimary : AppColors.surface;
  return AppBar(
    backgroundColor: bg,
    surfaceTintColor: bg,
    foregroundColor: fg,
    systemOverlayStyle: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: bg),
    title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: fg)),
    actions: [
      IconButton(tooltip: 'Save', icon: Icon(Icons.download_rounded, color: fg), onPressed: () => _save(downloadUrl)),
    ],
  );
}

/// Full-screen photo with pinch-zoom.
class PhotoViewerScreen extends StatelessWidget {
  final Uri url;
  final Uri downloadUrl;
  final String title;

  const PhotoViewerScreen({super.key, required this.url, required this.downloadUrl, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.textPrimary,
      appBar: _viewerBar(context, title, downloadUrl, dark: true),
      body: Center(
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          child: Image.network(
            url.toString(),
            fit: BoxFit.contain,
            loadingBuilder: (_, child, p) => p == null ? child : const CircularProgressIndicator(color: AppColors.primary),
            errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined, color: AppColors.surface, size: 48),
          ),
        ),
      ),
    );
  }
}

/// In-app PDF reader (Android/iOS native renderer): pinch-zoom, scroll, page counter.
class PdfViewerScreen extends StatefulWidget {
  final Uri url;
  final Uri downloadUrl;
  final String title;

  const PdfViewerScreen({super.key, required this.url, required this.downloadUrl, required this.title});

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  PdfControllerPinch? _controller;
  String? _error;
  int _page = 1;
  int _pages = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.getUrl(widget.url);
      final response = await request.close().timeout(const Duration(seconds: 40));
      if (response.statusCode != 200) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in response) {
        builder.add(chunk);
      }
      final bytes = builder.takeBytes();
      if (!mounted) return;
      final controller = PdfControllerPinch(document: PdfDocument.openData(bytes));
      setState(() => _controller = controller);
    } catch (e) {
      debugPrint('PDF load failed: $e');
      if (mounted) setState(() => _error = 'Could not open this document.');
    } finally {
      client.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final controller = _controller;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _viewerBar(context, widget.title, widget.downloadUrl),
      body: _error != null
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(_error!, style: text.bodyMedium),
                const SizedBox(height: 12),
                ElevatedButton(onPressed: _load, child: const Text('Try again')),
              ]),
            )
          : controller == null
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : Stack(children: [
                  PdfViewPinch(
                    controller: controller,
                    onDocumentLoaded: (doc) => setState(() => _pages = doc.pagesCount),
                    onPageChanged: (p) => setState(() => _page = p),
                  ),
                  if (_pages > 1)
                    Positioned(
                      bottom: 16,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(color: AppColors.textPrimary.withValues(alpha: 0.75), borderRadius: BorderRadius.circular(12)),
                          child: Text('$_page / $_pages', style: text.bodySmall?.copyWith(color: AppColors.surface)),
                        ),
                      ),
                    ),
                ]),
    );
  }
}
