import 'package:booking_futsal/app.dart';
import 'package:booking_futsal/core/theme/app_theme.dart';
import 'package:booking_futsal/models/booking_model.dart';
import 'package:booking_futsal/models/field_model.dart';
import 'package:booking_futsal/providers/booking_provider.dart';
import 'package:booking_futsal/providers/field_provider.dart';
import 'package:booking_futsal/screens/booking/booking_detail_screen.dart';
import 'package:booking_futsal/screens/fields/fields_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeFieldsNotifier extends FieldsNotifier {
  _FakeFieldsNotifier([this._initial = const [
    FieldModel(id: 1, name: 'Lapangan A', grassType: 'Sintetis'),
  ]]);

  final List<FieldModel> _initial;
  int _nextId = 2;

  @override
  Future<List<FieldModel>> build() async => List<FieldModel>.from(_initial);

  @override
  Future<void> addField({
    required String name,
    required String grassType,
  }) async {
    final current = state.value ?? <FieldModel>[];
    state = AsyncData([
      ...current,
      FieldModel(id: _nextId++, name: name.trim(), grassType: grassType),
    ]);
  }
}

class _FakeBookingsNotifier extends BookingsNotifier {
  @override
  Future<List<BookingModel>> build() async {
    final now = DateTime.now();
    return [
      BookingModel(
        id: 1,
        fieldId: 1,
        fieldName: 'Lapangan A',
        teamName: 'Garuda FC',
        phoneNumber: '081234567890',
        bookingDate: DateTime(now.year, now.month, now.day),
        startHour: 18,
        duration: 2,
        totalPrice: 300000,
        depositAmount: 90000,
        paidAmount: 90000,
        status: BookingStatus.active,
        createdAt: now,
      ),
    ];
  }

  @override
  Future<void> addPayment({
    required BookingModel booking,
    required int additionalAmount,
  }) async {
    final current = state.value ?? <BookingModel>[];
    state = AsyncData([
      for (final item in current)
        if (item.id == booking.id)
          item.copyWith(paidAmount: item.paidAmount + additionalAmount)
        else
          item,
    ]);
  }
}

void main() {
  testWidgets('Dashboard menampilkan ringkasan hari ini dan menu utama', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fieldsProvider.overrideWith(_FakeFieldsNotifier.new),
          bookingsProvider.overrideWith(_FakeBookingsNotifier.new),
        ],
        child: const BookingFutsalApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Booking Futsal'), findsOneWidget);
    expect(find.text('Ringkasan Hari Ini'), findsOneWidget);
    expect(find.text('1 Booking Aktif'), findsOneWidget);
    expect(find.text('Jadwal Lapangan'), findsOneWidget);
    expect(find.text('Buat Booking'), findsOneWidget);
    expect(find.text('Kelola Lapangan'), findsOneWidget);
    expect(find.text('Riwayat Booking'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Garuda FC'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Garuda FC'), findsOneWidget);
  });

  testWidgets('Form tambah lapangan bisa dibuka, disimpan, dan ditutup tanpa error', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fieldsProvider.overrideWith(() => _FakeFieldsNotifier(const [])),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const FieldsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('Tambah Lapangan'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Lapangan Utama');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Lapangan Utama'), findsOneWidget);
  });

  testWidgets('Dialog pembayaran bisa dibuka, disimpan, dan ditutup tanpa error', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookingsProvider.overrideWith(_FakeBookingsNotifier.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const BookingDetailScreen(bookingId: 1),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Kirim Konfirmasi WhatsApp'), findsOneWidget);

    await tester.tap(find.text('Catat Pembayaran'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '50000');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Pembayaran berhasil dicatat.'), findsOneWidget);
  });
}
