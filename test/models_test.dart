import 'package:booking_futsal/models/booking_model.dart';
import 'package:booking_futsal/models/field_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FieldModel', () {
    test('toMap dan fromMap mempertahankan data lapangan', () {
      const field = FieldModel(
        id: 1,
        name: 'Lapangan A',
        grassType: 'Sintetis',
      );

      final map = field.toMap();
      final decoded = FieldModel.fromMap(map);

      expect(decoded, field);
      expect(map['grass_type'], 'Sintetis');
    });
  });

  group('BookingModel', () {
    BookingModel createBooking({
      int totalPrice = 200000,
      int paidAmount = 0,
      BookingStatus status = BookingStatus.active,
    }) {
      return BookingModel(
        id: 10,
        fieldId: 2,
        fieldName: 'Lapangan B',
        teamName: 'Garuda FC',
        phoneNumber: '081234567890',
        bookingDate: DateTime(2026, 12, 12),
        startHour: 10,
        duration: 2,
        totalPrice: totalPrice,
        depositAmount: 60000,
        paidAmount: paidAmount,
        status: status,
        createdAt: DateTime(2026, 12, 11, 12, 0),
      );
    }

    test('toMap dan fromMap mempertahankan data booking', () {
      final booking = createBooking(paidAmount: 60000);
      final map = booking.toMap();

      // fieldName hanya untuk tampilan hasil JOIN, tidak disimpan di tabel bookings.
      expect(map.containsKey('field_name'), isFalse);
      expect(map['booking_date'], '2026-12-12');
      expect(map['status'], 'active');

      final decoded = BookingModel.fromMap({
        ...map,
        'field_name': 'Lapangan B',
      });
      expect(decoded, booking);
      expect(decoded.endHour, 12);
    });

    test('paymentStatus menentukan Belum Bayar, DP, dan Lunas dengan benar', () {
      final unpaid = createBooking(paidAmount: 0);
      expect(unpaid.paymentStatus, PaymentStatus.unpaid);
      expect(unpaid.remainingAmount, 200000);

      final dp = createBooking(paidAmount: 60000);
      expect(dp.paymentStatus, PaymentStatus.dp);
      expect(dp.remainingAmount, 140000);

      final paid = createBooking(paidAmount: 200000);
      expect(paid.paymentStatus, PaymentStatus.paid);
      expect(paid.remainingAmount, 0);
    });

    test('status cancelled menandai isCancelled true', () {
      final cancelled = createBooking(status: BookingStatus.cancelled);
      expect(cancelled.isCancelled, isTrue);
      expect(cancelled.status.value, 'cancelled');
    });
  });
}
