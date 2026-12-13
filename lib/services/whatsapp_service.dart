import 'package:booking_futsal/core/utils/formatters.dart';
import 'package:booking_futsal/models/booking_model.dart';
import 'package:url_launcher/url_launcher.dart';

/// Mengubah nomor HP lokal ke format internasional WhatsApp (kode negara 62).
String formatWhatsAppNumber(String phoneNumber) {
  final digits = phoneNumber.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) {
    throw ArgumentError('Nomor HP tidak valid untuk WhatsApp.');
  }
  if (digits.startsWith('0')) {
    return '62${digits.substring(1)}';
  }
  if (digits.startsWith('8')) {
    return '62$digits';
  }
  return digits;
}

String buildBookingConfirmationMessage(BookingModel booking) {
  final fieldLabel = booking.fieldName ?? 'Lapangan #${booking.fieldId}';
  return [
    'Halo Tim ${booking.teamName}, berikut konfirmasi booking futsal Anda:',
    '',
    'Lapangan: $fieldLabel',
    'Tanggal: ${formatDateDisplay(booking.bookingDate)}',
    'Jam: ${formatHourRange(booking.startHour, booking.duration)} (${booking.duration} jam)',
    'Total: ${formatRupiah(booking.totalPrice)}',
    'Sudah Dibayar: ${formatRupiah(booking.paidAmount)} (${booking.paymentStatus.label})',
    'Sisa Tagihan: ${formatRupiah(booking.remainingAmount)}',
    '',
    'Terima kasih!',
  ].join('\n');
}

Uri buildWhatsAppConfirmationUri(BookingModel booking) {
  final phone = formatWhatsAppNumber(booking.phoneNumber);
  final message = buildBookingConfirmationMessage(booking);
  return Uri.https('wa.me', '/$phone', {'text': message});
}

Future<bool> launchBookingConfirmationWhatsApp(BookingModel booking) async {
  final uri = buildWhatsAppConfirmationUri(booking);
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}
