const _ones = [
  '',
  'الأول',
  'الثاني',
  'الثالث',
  'الرابع',
  'الخامس',
  'السادس',
  'السابع',
  'الثامن',
  'التاسع',
];
const _tens = [
  '',
  'العاشر',
  'العشرون',
  'الثلاثون',
  'الأربعون',
  'الخمسون',
  'الستون',
];

/// The Arabic ordinal of [number] for 1–60: الأول … الستون.
///
/// Juzs and hizbs are named this way. Throws a [RangeError] outside 1–60.
String arabicOrdinal(int number) {
  RangeError.checkValueInInterval(number, 1, 60, 'number');
  final ten = number ~/ 10;
  final one = number % 10;
  if (one == 0) return _tens[ten];
  if (ten == 0) return _ones[one];
  // 11, 21, 31… say "الحادي", not "الأول".
  final unit = one == 1 ? 'الحادي' : _ones[one];
  return ten == 1 ? '$unit عشر' : '$unit و${_tens[ten]}';
}
