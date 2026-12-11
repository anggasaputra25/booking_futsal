enum BookingStatus {
  active('active', 'Aktif'),
  cancelled('cancelled', 'Batal');

  const BookingStatus(this.value, this.label);

  final String value;
  final String label;

  static BookingStatus fromValue(String value) {
    return BookingStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => BookingStatus.active,
    );
  }
}

enum PaymentStatus {
  unpaid('Belum Bayar'),
  dp('DP'),
  paid('Lunas');

  const PaymentStatus(this.label);

  final String label;
}

class BookingModel {
  const BookingModel({
    this.id,
    required this.fieldId,
    this.fieldName,
    required this.teamName,
    required this.phoneNumber,
    required this.bookingDate,
    required this.startHour,
    required this.duration,
    required this.totalPrice,
    required this.depositAmount,
    required this.paidAmount,
    this.status = BookingStatus.active,
    required this.createdAt,
  });

  final int? id;
  final int fieldId;

  /// Opsional dari hasil JOIN tabel lapangan untuk keperluan tampilan.
  final String? fieldName;
  final String teamName;
  final String phoneNumber;

  /// Tanggal main (dinormalisasi ke tahun-bulan-hari tanpa komponen waktu).
  final DateTime bookingDate;
  final int startHour;
  final int duration;
  final int totalPrice;
  final int depositAmount;
  final int paidAmount;
  final BookingStatus status;
  final DateTime createdAt;

  int get endHour => startHour + duration;

  int get remainingAmount => totalPrice > paidAmount ? totalPrice - paidAmount : 0;

  bool get isCancelled => status == BookingStatus.cancelled;

  PaymentStatus get paymentStatus {
    if (paidAmount <= 0) return PaymentStatus.unpaid;
    if (paidAmount < totalPrice) return PaymentStatus.dp;
    return PaymentStatus.paid;
  }

  static String formatDateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  static DateTime parseDateKey(String dateKey) {
    final parts = dateKey.split('-');
    if (parts.length != 3) {
      throw FormatException('Format tanggal tidak valid: $dateKey');
    }
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  factory BookingModel.fromMap(Map<String, dynamic> map) {
    return BookingModel(
      id: map['id'] as int?,
      fieldId: map['field_id'] as int,
      fieldName: map['field_name'] as String?,
      teamName: map['team_name'] as String,
      phoneNumber: map['phone_number'] as String,
      bookingDate: parseDateKey(map['booking_date'] as String),
      startHour: map['start_hour'] as int,
      duration: map['duration'] as int,
      totalPrice: map['total_price'] as int,
      depositAmount: map['deposit_amount'] as int,
      paidAmount: map['paid_amount'] as int,
      status: BookingStatus.fromValue(map['status'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'field_id': fieldId,
      'team_name': teamName,
      'phone_number': phoneNumber,
      'booking_date': formatDateKey(bookingDate),
      'start_hour': startHour,
      'duration': duration,
      'total_price': totalPrice,
      'deposit_amount': depositAmount,
      'paid_amount': paidAmount,
      'status': status.value,
      'created_at': createdAt.toIso8601String(),
    };
  }

  BookingModel copyWith({
    int? id,
    int? fieldId,
    String? fieldName,
    String? teamName,
    String? phoneNumber,
    DateTime? bookingDate,
    int? startHour,
    int? duration,
    int? totalPrice,
    int? depositAmount,
    int? paidAmount,
    BookingStatus? status,
    DateTime? createdAt,
  }) {
    return BookingModel(
      id: id ?? this.id,
      fieldId: fieldId ?? this.fieldId,
      fieldName: fieldName ?? this.fieldName,
      teamName: teamName ?? this.teamName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      bookingDate: bookingDate ?? this.bookingDate,
      startHour: startHour ?? this.startHour,
      duration: duration ?? this.duration,
      totalPrice: totalPrice ?? this.totalPrice,
      depositAmount: depositAmount ?? this.depositAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BookingModel &&
        other.id == id &&
        other.fieldId == fieldId &&
        other.fieldName == fieldName &&
        other.teamName == teamName &&
        other.phoneNumber == phoneNumber &&
        formatDateKey(other.bookingDate) == formatDateKey(bookingDate) &&
        other.startHour == startHour &&
        other.duration == duration &&
        other.totalPrice == totalPrice &&
        other.depositAmount == depositAmount &&
        other.paidAmount == paidAmount &&
        other.status == status &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    fieldId,
    fieldName,
    teamName,
    phoneNumber,
    formatDateKey(bookingDate),
    startHour,
    duration,
    totalPrice,
    depositAmount,
    paidAmount,
    status,
    createdAt,
  );
}
