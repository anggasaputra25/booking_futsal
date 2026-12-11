import 'package:booking_futsal/models/booking_model.dart';
import 'package:booking_futsal/providers/field_provider.dart';
import 'package:booking_futsal/services/booking_service.dart';
import 'package:booking_futsal/services/database_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final bookingsProvider =
    AsyncNotifierProvider<BookingsNotifier, List<BookingModel>>(
      BookingsNotifier.new,
    );

final scheduleDateProvider = NotifierProvider<ScheduleDateNotifier, DateTime>(
  ScheduleDateNotifier.new,
);

final historySearchQueryProvider =
    NotifierProvider<HistorySearchQueryNotifier, String>(
      HistorySearchQueryNotifier.new,
    );

class ScheduleDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void setDate(DateTime date) {
    state = DateTime(date.year, date.month, date.day);
  }

  void shiftDays(int delta) {
    final next = state.add(Duration(days: delta));
    state = DateTime(next.year, next.month, next.day);
  }

  void resetToToday() {
    final now = DateTime.now();
    state = DateTime(now.year, now.month, now.day);
  }
}

class HistorySearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) {
    state = query;
  }

  void clear() {
    state = '';
  }
}

class BookingsNotifier extends AsyncNotifier<List<BookingModel>> {
  DatabaseService get _db => ref.read(databaseServiceProvider);

  @override
  Future<List<BookingModel>> build() => _db.getBookings();

  Future<BookingModel> createBooking({
    required int fieldId,
    required String teamName,
    required String phoneNumber,
    required DateTime bookingDate,
    required int startHour,
    required int duration,
    required int paidAmount,
  }) async {
    final normalizedDate = DateTime(
      bookingDate.year,
      bookingDate.month,
      bookingDate.day,
    );

    if (!isWithinOpeningHours(startHour, duration)) {
      throw ArgumentError('Booking harus antara 08.00 dan 23.00.');
    }
    if (isBookingInPast(normalizedDate, startHour)) {
      throw ArgumentError('Booking baru tidak boleh pada waktu yang sudah lewat.');
    }

    final totalPrice = calculatePrice(startHour, duration);
    final depositAmount = calculateDeposit(totalPrice);
    final paymentError = validateInitialPayment(paidAmount, totalPrice);
    if (paymentError != null) {
      throw ArgumentError(paymentError);
    }

    final existingBookings = await _db.getBookings();
    final conflict = hasBookingConflict(
      existingBookings: existingBookings,
      fieldId: fieldId,
      bookingDate: normalizedDate,
      startHour: startHour,
      duration: duration,
    );
    if (conflict) {
      throw StateError('Jadwal bentrok dengan booking lain pada lapangan ini.');
    }

    final created = await _db.insertBooking(
      BookingModel(
        fieldId: fieldId,
        teamName: teamName.trim(),
        phoneNumber: phoneNumber.trim(),
        bookingDate: normalizedDate,
        startHour: startHour,
        duration: duration,
        totalPrice: totalPrice,
        depositAmount: depositAmount,
        paidAmount: paidAmount,
        status: BookingStatus.active,
        createdAt: DateTime.now(),
      ),
    );

    state = AsyncData(await _db.getBookings());
    return created;
  }

  Future<EditPaymentResult> updateBooking({
    required BookingModel existing,
    required int fieldId,
    required String teamName,
    required String phoneNumber,
    required DateTime bookingDate,
    required int startHour,
    required int duration,
  }) async {
    if (existing.isCancelled) {
      throw StateError('Booking yang sudah dibatalkan tidak dapat diubah.');
    }

    final normalizedDate = DateTime(
      bookingDate.year,
      bookingDate.month,
      bookingDate.day,
    );

    if (!isWithinOpeningHours(startHour, duration)) {
      throw ArgumentError('Booking harus antara 08.00 dan 23.00.');
    }

    final checkPast = shouldCheckPastTime(
      isEditing: true,
      originalDate: existing.bookingDate,
      originalStartHour: existing.startHour,
      newDate: normalizedDate,
      newStartHour: startHour,
    );
    if (checkPast && isBookingInPast(normalizedDate, startHour)) {
      throw ArgumentError('Jadwal baru tidak boleh pada waktu yang sudah lewat.');
    }

    final existingBookings = await _db.getBookings();
    final conflict = hasBookingConflict(
      existingBookings: existingBookings,
      fieldId: fieldId,
      bookingDate: normalizedDate,
      startHour: startHour,
      duration: duration,
      ignoreBookingId: existing.id,
    );
    if (conflict) {
      throw StateError('Jadwal bentrok dengan booking lain pada lapangan ini.');
    }

    final newTotal = calculatePrice(startHour, duration);
    final newDeposit = calculateDeposit(newTotal);
    final paymentResult = resolveEditedPayment(
      existingPaid: existing.paidAmount,
      newTotal: newTotal,
    );

    await _db.updateBooking(
      existing.copyWith(
        fieldId: fieldId,
        teamName: teamName.trim(),
        phoneNumber: phoneNumber.trim(),
        bookingDate: normalizedDate,
        startHour: startHour,
        duration: duration,
        totalPrice: newTotal,
        depositAmount: newDeposit,
        paidAmount: paymentResult.adjustedPaidAmount,
      ),
    );

    state = AsyncData(await _db.getBookings());
    return paymentResult;
  }

  Future<void> addPayment({
    required BookingModel booking,
    required int additionalAmount,
  }) async {
    if (booking.id == null) {
      throw ArgumentError('ID booking tidak valid.');
    }
    if (booking.isCancelled) {
      throw StateError('Booking yang sudah dibatalkan tidak dapat dibayar.');
    }

    final error = validateAdditionalPayment(
      currentPaid: booking.paidAmount,
      additionalAmount: additionalAmount,
      totalPrice: booking.totalPrice,
    );
    if (error != null) {
      throw ArgumentError(error);
    }

    await _db.updatePaidAmount(
      booking.id!,
      booking.paidAmount + additionalAmount,
    );
    state = AsyncData(await _db.getBookings());
  }

  Future<void> payRemaining(BookingModel booking) async {
    final remaining = booking.remainingAmount;
    if (remaining <= 0) {
      throw StateError('Booking ini sudah lunas.');
    }
    await addPayment(booking: booking, additionalAmount: remaining);
  }

  Future<void> cancelBooking(int bookingId) async {
    await _db.cancelBooking(bookingId);
    state = AsyncData(await _db.getBookings());
  }

  Future<void> deleteBooking(int bookingId) async {
    await _db.deleteBooking(bookingId);
    state = AsyncData(await _db.getBookings());
  }
}
