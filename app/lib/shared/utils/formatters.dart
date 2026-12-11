/// Formatea pesos mexicanos sin decimales: 8500 → "$8,500".
String mxn(int amount) {
  final digits = amount.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
    buf.write(digits[i]);
  }
  return '${amount < 0 ? '-' : ''}\$$buf';
}

const _months = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

/// 2027-01-15 → "15 ene 2027".
String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';
