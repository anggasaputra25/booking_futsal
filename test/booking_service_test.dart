import 'package:booking_futsal/models/booking_model.dart';
import 'package:booking_futsal/services/booking_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Harga dan DP', () {
    test('10.00-12.00: Rp200.000, DP Rp60.000', () {
      final total = calculatePrice(10, 2);
      expect(total, 200000);
      expect(calculateDeposit(total), 60000);
    });

    test('16.00-18.00: Rp250.000, DP Rp75.000', () {
      final total = calculatePrice(16, 2);
      expect(total, 250000);
      expect(calculateDeposit(total), 75000);
    });

    test('jam puncak 17.00-22.00 dihitung Rp150.000/jam dan 22.00-23.00 normal', () {
      // 21.00-23.00 -> 21-22 peak (150rb) + 22-23 normal (100rb) = 250rb
      expect(calculatePrice(21, 2), 250000);
      // 17.00-19.00 -> 2 jam peak = 300rb
      expect(calculatePrice(17, 2), 300000);
    });

    test('DP 30% dibulatkan ke atas ke kelipatan Rp1.000', () {
      // 30% dari 101.000 = 30.300 -> dibulatkan ke atas menjadi 31.000
      expect(calculateDeposit(101000), 31000);
      expect(calculateDeposit(250000), 75000);
    });
  });

  group('Jam buka', () {
    test('22.00-00.00 ditolak', () {
      expect(isWithinOpeningHours(22, 2), isFalse);
      expect(() => calculatePrice(22, 2), throwsArgumentError);
    });

    test('sebelum 08.00 atau durasi <= 0 ditolak', () {
      expect(isWithinOpeningHours(7, 1), isFalse);
      expect(isWithinOpeningHours(10, 0), isFalse);
    });

    test('batas jam buka 08.00-23.00 diterima', () {
      expect(isWithinOpeningHours(8, 1), isTrue);
      expect(isWithinOpeningHours(22, 1), isTrue);
      expect(isWithinOpeningHours(8, 15), isTrue);
    });
  });

  group('Bentrok jadwal', () {
    test('jadwal yang beririsan dianggap bentrok', () {
      expect(isOverlapping(10, 2, 11, 2), isTrue);
    });

    test('jadwal yang bersambungan tidak bentrok', () {
      expect(isOverlapping(10, 2, 12, 1), isFalse);
    });

    test('pengecekan bentrok mengabaikan booking batal, edit diri sendiri, dan lapangan lain', () {
      final date = DateTime(2026, 12, 15);
      final existing = [
        BookingModel(
          id: 1,
          fieldId: 1,
          teamName: 'Tim A',
          phoneNumber: '0811111111',
          bookingDate: date,
          startHour: 10,
          duration: 2,
          totalPrice: 200000,
          depositAmount: 60000,
          paidAmount: 60000,
          status: BookingStatus.active,
          createdAt: date,
        ),
        BookingModel(
          id: 2,
          fieldId: 1,
          teamName: 'Tim Batal',
          phoneNumber: '0822222222',
          bookingDate: date,
          startHour: 14,
          duration: 2,
          totalPrice: 200000,
          depositAmount: 60000,
          paidAmount: 60000,
          status: BookingStatus.cancelled,
          createdAt: date,
        ),
      ];

      // Bentrok di lapangan 1 jam 11-13
      expect(
        hasBookingConflict(
          existingBookings: existing,
          fieldId: 1,
          bookingDate: date,
          startHour: 11,
          duration: 2,
        ),
        isTrue,
      );

      // Mengedit booking id 1 tidak bentrok dengan dirinya sendiri
      expect(
        hasBookingConflict(
          existingBookings: existing,
          fieldId: 1,
          bookingDate: date,
          startHour: 10,
          duration: 2,
          ignoreBookingId: 1,
        ),
        isFalse,
      );

      // Lapangan berbeda pada jam sama tidak bentrok
      expect(
        hasBookingConflict(
          existingBookings: existing,
          fieldId: 2,
          bookingDate: date,
          startHour: 10,
          duration: 2,
        ),
        isFalse,
      );

      // Slot bekas booking yang dibatalkan bebas kembali
      expect(
        hasBookingConflict(
          existingBookings: existing,
          fieldId: 1,
          bookingDate: date,
          startHour: 14,
          duration: 2,
        ),
        isFalse,
      );
    });
  });

  group('Pembayaran dan status bayar', () {
    test('status bayar: 0 = Belum Bayar, < total = DP, == total = Lunas', () {
      expect(determinePaymentStatus(0, 200000), PaymentStatus.unpaid);
      expect(determinePaymentStatus(60000, 200000), PaymentStatus.dp);
      expect(determinePaymentStatus(200000, 200000), PaymentStatus.paid);
    });

    test('pembayaran awal boleh 0, jika bayar minimal DP 30% dan tidak lebih dari total', () {
      expect(validateInitialPayment(0, 200000), isNull);
      expect(validateInitialPayment(50000, 200000), isNotNull);
      expect(validateInitialPayment(60000, 200000), isNull);
      expect(validateInitialPayment(200000, 200000), isNull);
      expect(validateInitialPayment(250000, 200000), isNotNull);
    });

    test('pembayaran tambahan: belum pernah bayar minimal DP, sudah bayar bebas hingga sisa', () {
      // Belum pernah bayar (currentPaid == 0): harus minimal DP 30%
      expect(
        validateAdditionalPayment(
          currentPaid: 0,
          additionalAmount: 50000,
          totalPrice: 200000,
        ),
        isNotNull,
      );
      expect(
        validateAdditionalPayment(
          currentPaid: 0,
          additionalAmount: 60000,
          totalPrice: 200000,
        ),
        isNull,
      );

      // Sudah pernah bayar: nominal bebas sampai sisa tagihan
      expect(
        validateAdditionalPayment(
          currentPaid: 60000,
          additionalAmount: 20000,
          totalPrice: 200000,
        ),
        isNull,
      );
      expect(
        validateAdditionalPayment(
          currentPaid: 60000,
          additionalAmount: 140000,
          totalPrice: 200000,
        ),
        isNull,
      );
      expect(
        validateAdditionalPayment(
          currentPaid: 60000,
          additionalAmount: 150000,
          totalPrice: 200000,
        ),
        isNotNull,
      );
    });

    test('edit booking: total turun memunculkan kembalian; total naik mempertahankan pembayaran lama', () {
      // Total turun dari 300rb menjadi 200rb saat sudah bayar 250rb
      final downResult = resolveEditedPayment(
        existingPaid: 250000,
        newTotal: 200000,
      );
      expect(downResult.hasChange, isTrue);
      expect(downResult.changeAmount, 50000);
      expect(downResult.adjustedPaidAmount, 200000);

      // Total naik dari 200rb menjadi 300rb saat sudah bayar 60rb (< 90rb DP baru)
      final upResult = resolveEditedPayment(
        existingPaid: 60000,
        newTotal: 300000,
      );
      expect(upResult.hasChange, isFalse);
      expect(upResult.changeAmount, 0);
      expect(upResult.adjustedPaidAmount, 60000);
    });
  });

  group('Validasi waktu lampau', () {
    final now = DateTime(2026, 12, 11, 14, 10);

    test('hari ini jam mulai <= jam sekarang ditolak, jam berikutnya diterima', () {
      final today = DateTime(2026, 12, 11);
      expect(isBookingInPast(today, 14, now: now), isTrue);
      expect(isBookingInPast(today, 13, now: now), isTrue);
      expect(isBookingInPast(today, 15, now: now), isFalse);
    });

    test('tanggal kemarin ditolak dan tanggal besok diterima', () {
      expect(isBookingInPast(DateTime(2026, 12, 10), 20, now: now), isTrue);
      expect(isBookingInPast(DateTime(2026, 12, 12), 8, now: now), isFalse);
    });

    test('edit hanya cek waktu lampau jika tanggal atau jam mulai berubah', () {
      final originalDate = DateTime(2026, 12, 11);
      expect(
        shouldCheckPastTime(
          isEditing: true,
          originalDate: originalDate,
          originalStartHour: 10,
          newDate: DateTime(2026, 12, 11),
          newStartHour: 10,
        ),
        isFalse,
      );
      expect(
        shouldCheckPastTime(
          isEditing: true,
          originalDate: originalDate,
          originalStartHour: 10,
          newDate: DateTime(2026, 12, 11),
          newStartHour: 11,
        ),
        isTrue,
      );
      expect(
        shouldCheckPastTime(
          isEditing: false,
          newDate: originalDate,
          newStartHour: 15,
        ),
        isTrue,
      );
    });
  });
}
