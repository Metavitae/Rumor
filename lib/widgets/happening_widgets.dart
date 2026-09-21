import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../l10n/strings.dart';
import '../models/happening.dart';
import '../theme.dart';

Color _severityColor(HappeningSeverity severity) => switch (severity) {
      HappeningSeverity.green => RumorColors.green,
      HappeningSeverity.yellow => RumorColors.yellow,
      HappeningSeverity.red => RumorColors.red,
    };

String _severityKey(HappeningSeverity severity) => switch (severity) {
      HappeningSeverity.green => 'happening_green',
      HappeningSeverity.yellow => 'happening_yellow',
      HappeningSeverity.red => 'happening_red',
    };

/// A current happening: a tilted severity banner perched on the top edge of
/// a news box. The banner is a signal only — a few short words, never the
/// story; the real written story lives in the box underneath it.
class HappeningNewsBox extends StatelessWidget {
  const HappeningNewsBox({
    super.key,
    required this.happening,
    required this.language,
  });

  final Happening happening;
  final String language;

  static const _bannerTilt = -0.05; // radians, about -3 degrees

  @override
  Widget build(BuildContext context) {
    final color = _severityColor(happening.severity);
    final headline = happening.headline;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          // Top padding clears the banner so it never covers story text.
          padding: const EdgeInsets.fromLTRB(18, 34, 18, 18),
          margin: const EdgeInsets.only(top: 14),
          decoration: BoxDecoration(
            color: RumorColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.6), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (headline != null && headline.isNotEmpty) ...[
                Text(headline, style: RumorText.display(20)),
                const SizedBox(height: 8),
              ],
              Text(
                happening.body,
                style: RumorText.body(15, color: RumorColors.textMuted),
              ),
            ],
          ),
        ),
        Positioned(
          top: 0,
          left: 14,
          child: Transform.rotate(
            angle: _bannerTilt,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                t(_severityKey(happening.severity), language),
                style: RumorText.body(
                  12,
                  color: RumorColors.ink,
                  weight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A historical/legend happening, styled as a Polaroid. There is no photo,
/// so the picture area holds the text; the date is handwritten on the broad
/// white bottom margin. No severity color, no motion — nostalgia, not alert.
class HappeningPolaroid extends StatelessWidget {
  const HappeningPolaroid({
    super.key,
    required this.happening,
    required this.language,
  });

  final Happening happening;
  final String language;

  static const _tilt = 0.015; // radians, a barely-there lean

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: _tilt,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F3EA),
          borderRadius: BorderRadius.circular(3),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 12,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 150),
              padding: const EdgeInsets.all(14),
              color: const Color(0xFF2B2233),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if ((happening.headline ?? '').isNotEmpty) ...[
                    Text(happening.headline!, style: RumorText.display(18)),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    happening.body,
                    style: RumorText.body(14, color: RumorColors.textMuted),
                  ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(4, 16, 4, 12),
              child: Transform.rotate(
                angle: -math.pi / 180 * 1.5,
                child: Text(
                  formatHandwrittenDate(happening.eventDate, language),
                  style: GoogleFonts.caveat(
                    fontSize: 26,
                    height: 1.1,
                    color: const Color(0xFF2E3A66),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _monthsEn = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _monthsEs = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
];

String formatHandwrittenDate(DateTime date, String language) {
  final months = language == 'es' ? _monthsEs : _monthsEn;
  final month = months[date.month - 1];
  return language == 'es'
      ? '${date.day} $month ${date.year}'
      : '$month ${date.day}, ${date.year}';
}
