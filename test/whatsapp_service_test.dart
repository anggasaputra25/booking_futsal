import 'package:booking_futsal/models/booking_model.dart';
import 'package:booking_futsal/services/whatsapp_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WhatsApp confirmation helper', () {
    final booking = BookingModel(
      id: 1,
      fieldId: 1,
      fieldName: 'Lapangan A',
      teamName: 'Garuda FC',
      phoneNumber: '0812-3456-7890',
      bookingDate: DateTime(2026, 12, 15),
      startHour: 18,
      duration: 2,
      totalPrice: 300000,
      depositAmount: 90000,
      paidAmount: 90000,
      status: BookingStatus.active,
      createdAt: DateTime(2026, 12, 13, 10, 0),
    );

    test('formatWhatsAppNumber menormalisasi berbagai format nomor HP', () {
      expect(formatWhatsAppNumber('0812-3456-7890'), '6281234567890');
      expect(formatWhatsAppNumber('+62 812 3456 7890'), '6281234567890');
      expect(formatWhatsAppNumber('81234567890'), '6281234567890');
      expect(() => formatWhatsAppNumber('abc'), throwsArgumentError);
    });

    test('buildBookingConfirmationMessage memuat rincian booking lengkap', () {
      final message = buildBookingConfirmationMessage(booking);
      expect(message, contains('Garuda FC'));
      expect(message, contains('Lapangan A'));
      expect(message, contains('15 Des 2026'));
      expect(message, contains('18.00 - 20.00'));
      expect(message, contains('Rp300.000'));
      expect(message, contains('Rp90.000 (DP)'));
      expect(message, contains('Rp210.000'));
    });

    test('buildWhatsAppConfirmationUri menghasilkan URL wa.me yang valid', () {
      final uri = buildWhatsAppConfirmationUri(booking);
      expect(uri.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.path, '/6281234567890');
      expect(uri.queryParameters['text'], contains('Garuda FC'));
    });
  });
}
