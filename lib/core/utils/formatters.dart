import 'package:intl/intl.dart';

final NumberFormat _rupiahFormatter = NumberFormat.decimalPattern('id_ID');

String formatRupiah(int amount) => 'Rp${_rupiahFormatter.format(amount)}';

String formatHour(int hour) => '${hour.toString().padLeft(2, '0')}.00';

String formatHourRange(int startHour, int duration) =>
    '${formatHour(startHour)} - ${formatHour(startHour + duration)}';

String formatDateDisplay(DateTime date) {
  const months = [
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
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
