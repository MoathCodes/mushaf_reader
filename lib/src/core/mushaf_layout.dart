import 'dart:math' as math;

import 'package:mushaf_reader/src/data/models/mushaf_style.dart';

/// Height of a printed page at the reference width of 500.
///
/// A page of the Madinah Mushaf measures 345 × 550.
const double mushafReferencePageHeight = 500 * 550 / 345;

/// Largest scale at which a page is no wider than [availableWidth].
///
/// The width wins over [MushafScale.minScale], so a page never needs sideways
/// scrolling.
double resolveWidthFitScale({
  required MushafScale scale,
  required double availableWidth,
}) => math.min(availableWidth / scale.referenceWidth, scale.maxScale);

/// Largest scale at which the whole page fits without scrolling.
double resolveContainScale({
  required MushafScale scale,
  required double availableWidth,
  required double availableHeight,
}) {
  final widthFit = resolveWidthFitScale(
    scale: scale,
    availableWidth: availableWidth,
  );
  if (!availableHeight.isFinite) return widthFit;
  return (availableHeight / mushafReferencePageHeight).clamp(
    math.min(scale.minScale, widthFit),
    widthFit,
  );
}

/// The scale a page is drawn at.
///
/// A [MushafScale.readingBoost] up to 1 shrinks the page from the size that
/// fits. Above 1 it grows towards the full width, and the page scrolls up and
/// down.
double resolvePageScale({
  required MushafScale scaleConfig,
  required double availableWidth,
  required double availableHeight,
}) {
  final widthFit = resolveWidthFitScale(
    scale: scaleConfig,
    availableWidth: availableWidth,
  );
  final smallest = math.min(scaleConfig.minScale, widthFit);
  if (scaleConfig.factor case final factor?) {
    return factor.clamp(smallest, widthFit);
  }

  final contain = resolveContainScale(
    scale: scaleConfig,
    availableWidth: availableWidth,
    availableHeight: availableHeight,
  );
  if (scaleConfig.ayahFontSize != null) return contain;

  final maxBoost = scaleConfig.maxReadingBoost;
  final boost = scaleConfig.readingBoost.clamp(
    scaleConfig.minReadingBoost,
    maxBoost,
  );
  final scale = boost <= 1
      ? contain * boost
      : contain + (widthFit - contain) * (boost - 1) / (maxBoost - 1);
  return scale.clamp(smallest, widthFit);
}
