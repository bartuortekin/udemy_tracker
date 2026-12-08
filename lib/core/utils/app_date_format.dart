const _monthNames = [
  'Oca',
  'Şub',
  'Mar',
  'Nis',
  'May',
  'Haz',
  'Tem',
  'Ağu',
  'Eyl',
  'Eki',
  'Kas',
  'Ara',
];

/// Formats a date as "16 Eyl", adding the year when it differs from
/// [referenceDate] (defaults to today), e.g. "3 Oca 2027".
String formatCompactDate(DateTime date, [DateTime? referenceDate]) {
  final reference = referenceDate ?? DateTime.now();
  final year = date.year == reference.year ? '' : ' ${date.year}';
  return '${date.day} ${_monthNames[date.month - 1]}$year';
}
