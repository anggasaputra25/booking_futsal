import 'package:booking_futsal/models/booking_model.dart';

// Aturan bisnis booking. Dart biasa, tanpa widget.
const openHour = 8;
const closeHour = 23;
const peakStart = 17;
const peakEnd = 22;
const normalRate = 100000;
const peakRate = 150000;
const depositPercent = 30;

bool isWithinOpeningHours(int startHour, int duration) =>
    duration >= 1 &&
    startHour >= openHour &&
    startHour + duration <= closeHour;

int calculatePrice(int startHour, int duration) {
  if (!isWithinOpeningHours(startHour, duration)) {
    throw ArgumentError('Booking harus antara 08.00 dan 23.00');
  }
  var total = 0;
  for (var h = startHour; h < startHour + duration; h++) {
    total += (h >= peakStart && h < peakEnd) ? peakRate : normalRate;
  }
  return total;
}

// DP dibulatkan ke atas ke kelipatan Rp1.000
int calculateDeposit(int total) =>
    (total * depositPercent + 99999) ~/ 100000 * 1000;

// Hanya untuk booking di lapangan dan tanggal yang sama
bool isOverlapping(int startA, int durA, int startB, int durB) =>
    startA < startB + durB && startB < startA + durA;

bool hasBookingConflict({
  required Iterable<BookingModel> existingBookings,
  required int fieldId,
  required DateTime bookingDate,
  required int startHour,
  required int duration,
  int? ignoreBookingId,
}) {
  final targetDateKey = BookingModel.formatDateKey(bookingDate);
  for (final booking in existingBookings) {
    if (booking.isCancelled) continue;
    if (ignoreBookingId != null && booking.id == ignoreBookingId) continue;
    if (booking.fieldId != fieldId) continue;
    if (BookingModel.formatDateKey(booking.bookingDate) != targetDateKey) {
      continue;
    }
    if (isOverlapping(
      startHour,
      duration,
      booking.startHour,
      booking.duration,
    )) {
      return true;
    }
  }
  return false;
}

/// Untuk hari ini, jam mulai harus lebih besar dari jam sekarang
/// (mis. pukul 14.10 paling cepat 15.00).
bool isBookingInPast(DateTime bookingDate, int startHour, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);
  final targetDate = DateTime(
    bookingDate.year,
    bookingDate.month,
    bookingDate.day,
  );
  if (targetDate.isBefore(today)) return true;
  if (targetDate.isAfter(today)) return false;
  return startHour <= current.hour;
}

/// Saat edit, cek waktu lampau hanya jika tanggal atau jam mulai diubah.
bool shouldCheckPastTime({
  required bool isEditing,
  DateTime? originalDate,
  int? originalStartHour,
  required DateTime newDate,
  required int newStartHour,
}) {
  if (!isEditing) return true;
  if (originalDate == null || originalStartHour == null) return true;
  final isSameDate =
      originalDate.year == newDate.year &&
      originalDate.month == newDate.month &&
      originalDate.day == newDate.day;
  return !(isSameDate && originalStartHour == newStartHour);
}

PaymentStatus determinePaymentStatus(int paidAmount, int totalPrice) {
  if (paidAmount <= 0) return PaymentStatus.unpaid;
  if (paidAmount < totalPrice) return PaymentStatus.dp;
  return PaymentStatus.paid;
}

/// Validasi pembayaran saat membuat booking baru.
/// Boleh 0; jika membayar, minimal sebesar DP 30% dan maksimal total tagihan.
String? validateInitialPayment(int paidAmount, int totalPrice) {
  if (paidAmount < 0) {
    return 'Jumlah pembayaran tidak boleh negatif';
  }
  if (paidAmount > totalPrice) {
    return 'Pembayaran tidak boleh melebihi total tagihan';
  }
  final minDeposit = calculateDeposit(totalPrice);
  if (paidAmount > 0 && paidAmount < minDeposit) {
    return 'Pembayaran pertama minimal sebesar DP 30%';
  }
  return null;
}

/// Validasi pembayaran tambahan pada detail booking.
/// Jika belum pernah membayar (currentPaid == 0), pembayaran pertama minimal DP 30%.
/// Jika sudah pernah membayar, nominal bebas selama tidak melebihi sisa tagihan.
String? validateAdditionalPayment({
  required int currentPaid,
  required int additionalAmount,
  required int totalPrice,
}) {
  if (additionalAmount <= 0) {
    return 'Nominal pembayaran harus lebih dari 0';
  }
  final remaining = totalPrice > currentPaid ? totalPrice - currentPaid : 0;
  if (additionalAmount > remaining) {
    return 'Pembayaran tidak boleh melebihi sisa tagihan';
  }
  if (currentPaid == 0) {
    final minDeposit = calculateDeposit(totalPrice);
    if (additionalAmount < minDeposit) {
      return 'Pembayaran pertama minimal sebesar DP 30%';
    }
  }
  return null;
}

class EditPaymentResult {
  const EditPaymentResult({
    required this.adjustedPaidAmount,
    required this.changeAmount,
  });

  final int adjustedPaidAmount;
  final int changeAmount;

  bool get hasChange => changeAmount > 0;
}

/// Menyesuaikan jumlah dibayar saat booking diedit.
/// - Jika total baru lebih kecil dari yang sudah dibayar: kembalikan selisihnya,
///   lalu jumlah dibayar menjadi sama dengan total baru.
/// - Jika total baru naik/tetap: pembayaran lama tetap tersimpan walaupun
///   kurang dari DP 30% total baru.
EditPaymentResult resolveEditedPayment({
  required int existingPaid,
  required int newTotal,
}) {
  if (existingPaid > newTotal) {
    return EditPaymentResult(
      adjustedPaidAmount: newTotal,
      changeAmount: existingPaid - newTotal,
    );
  }
  return EditPaymentResult(
    adjustedPaidAmount: existingPaid,
    changeAmount: 0,
  );
}