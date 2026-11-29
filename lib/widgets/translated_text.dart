import 'package:flutter/material.dart';
import '../services/translation_service.dart';

/// Drop-in reactive widget that automatically translates Kannada/backend text
/// into the session's active language using TranslationService.
class TranslatedText extends StatelessWidget {
  final String text;
  final String from;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool softWrap;

  const TranslatedText(
    this.text, {
    super.key,
    this.from = 'kn',
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap = true,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: TranslationService.activeLanguageNotifier,
      builder: (context, activeLang, _) {
        if (text.trim().isEmpty || activeLang == from) {
          return Text(
            text,
            style: style,
            textAlign: textAlign,
            maxLines: maxLines,
            overflow: overflow,
            softWrap: softWrap,
          );
        }

        // Cached translation → show it immediately (no async frame with the original text,
        // which made lists jump when scrolling back up)
        final hit = TranslationService.cached(text, from: from, to: activeLang);
        if (hit != null) {
          return Text(
            hit,
            style: style,
            textAlign: textAlign,
            maxLines: maxLines,
            overflow: overflow,
            softWrap: softWrap,
          );
        }

        return FutureBuilder<String>(
          future: TranslationService.translate(
            text,
            from: from,
            to: activeLang,
          ),
          initialData: text,
          builder: (context, snapshot) {
            final displayText = snapshot.data ?? text;
            return Text(
              displayText,
              style: style,
              textAlign: textAlign,
              maxLines: maxLines,
              overflow: overflow,
              softWrap: softWrap,
            );
          },
        );
      },
    );
  }
}
