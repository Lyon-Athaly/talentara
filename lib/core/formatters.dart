const fullMonthNames = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];
const monthNames = [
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
String dateLabel(DateTime value) =>
    '${value.day} ${monthNames[value.month - 1]} ${value.year}';
String currency(num value) =>
    'Rp ${value.round().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
String compactMoney(num value) => value >= 1000000
    ? 'Rp ${(value / 1000000).toStringAsFixed(1).replaceAll('.', ',')} jt'
    : currency(value);
String numberLabel(num value) => value.toStringAsFixed(1).replaceAll('.', ',');
String? requiredText(String? value) =>
    value == null || value.trim().isEmpty ? 'Wajib diisi' : null;
String? emailValidator(String? value) =>
    value == null ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())
    ? 'Masukkan email yang valid'
    : null;
