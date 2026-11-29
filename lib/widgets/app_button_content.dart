import 'package:flutter/material.dart';

/// AppButtonContent provides pixel-perfect optical alignment for button content.
///
/// It solves two fundamental Flutter/font alignment challenges:
/// 1. Optical Centerline Alignment: Compensates for Noto Sans Kannada's asymmetric
///    descender metrics so that Latin and Kannada characters align directly along
///    the icon's optical vertical centerline.
/// 2. Horizontal Centering: Guarantees that icon + gap + label stay centered together
///    as a cohesive unit inside full-width and bounded buttons.
class AppButtonContent extends StatelessWidget {
  final Widget? icon;
  final Widget label;
  final Widget? trailing;
  final double spacing;
  final double textOpticalOffset;

  // [Chat #18: "i am not statisfied fonts, due to this everywhere in btn i am able to see alignment missmatch which look like unprofessional, lets change the fonts"]
  const AppButtonContent({
    super.key,
    this.icon,
    required this.label,
    this.trailing,
    this.spacing = 8.0,
    this.textOpticalOffset = 0.0,
  });

  const AppButtonContent.textOnly({
    super.key,
    required this.label,
    this.textOpticalOffset = 0.0,
  })  : icon = null,
        trailing = null,
        spacing = 0.0;

  @override
  Widget build(BuildContext context) {
    if (icon == null && trailing == null) {
      return Padding(
        padding: EdgeInsets.only(top: textOpticalOffset),
        child: label,
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (icon != null) ...[
          icon!,
          SizedBox(width: spacing),
        ],
        Flexible(
          child: Padding(
            padding: EdgeInsets.only(top: textOpticalOffset),
            child: label,
          ),
        ),
        if (trailing != null) ...[
          SizedBox(width: spacing),
          trailing!,
        ],
      ],
    );
  }
}
