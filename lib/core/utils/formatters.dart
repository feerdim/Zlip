const _monthsId = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String formatRupiah(int amount, {bool showSign = false}) {
  final sign = amount < 0
      ? '-'
      : (showSign && amount > 0)
          ? '+'
          : '';
  final digits = amount.abs().toString();
  final buffer = StringBuffer();

  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }

  return '${sign}Rp$buffer';
}

int? parseRupiah(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  final isNegative = trimmed.contains('-');
  final digitsOnly = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
  if (digitsOnly.isEmpty) return null;

  final value = int.tryParse(digitsOnly);
  if (value == null) return null;

  return isNegative && value != 0 ? -value : value;
}

String formatDateId(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = _monthsId[date.month - 1];
  return '$day $month ${date.year}';
}

String formatIsoDateId(String isoDate) {
  final parsed = DateTime.tryParse(isoDate);
  if (parsed == null) return isoDate;
  return formatDateId(parsed);
}

String toIsoDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}
