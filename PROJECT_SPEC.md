# PROJECT SPECIFICATION
# BOOKING LAPANGAN FUTSAL

## 1. Identity
- Project: Booking Lapangan Futsal
- Nama: I Ketut Angga Saputra
- NIM: 2401020053
- Mata kuliah: Pemrograman Mobile (IF23P1903)

## 2. Technology
- Flutter Stable
- Dart 3
- Riverpod
- go_router
- SQLite (sqflite)

## 3. Required Features

### A. Field Management
- Create, read, update, delete field
- Store field name and grass type
- A field with bookings cannot be deleted

### B. Schedule
- Display schedule by date
- Display available and booked slots
- Prevent overlapping bookings

### C. Booking
- Team name, phone number, field, date, start time, duration
- Create, read, update, delete booking
- Start time and duration use whole hours
- Recalculate total and deposit after an update
- Overlap check ignores the booking being edited

### D. Payment
- Calculate total price and 30% deposit
- Record deposit and remaining payment
- Payment status: Belum Bayar, DP, Lunas

### E. Booking History
- Search by team
- View booking details
- Cancel booking
- Cancelled bookings stay in history and free their slots

## 4. Business Rules
- Operating hours: 08:00-23:00
- Normal rate: Rp100,000/hour
- Peak rate: Rp150,000/hour
- Peak hours: 17:00-22:00
- Bookings crossing a rate boundary are priced per hour
- Deposit: 30%, rounded UP to nearest Rp1,000
- Reject bookings outside operating hours
- Reject overlapping bookings on the same field and date
- Different fields can be booked simultaneously

## 5. Required Architecture
lib/
  core/
  models/
  services/
  providers/
  screens/
  widgets/
test/

Business rules are plain Dart functions or classes without widgets.

## 6. Technical Requirements
- Models implement fromMap and toMap
- Local persistent storage (data survives app restart)
- Form validation with clear error messages
- Minimum 4 connected screens
- Loading, empty and error states
- flutter analyze without errors

## 7. Unit Tests (minimum 5)
- 10:00-12:00: Rp200,000, deposit Rp60,000
- 16:00-18:00: Rp250,000, deposit Rp75,000
- 22:00-00:00: rejected
- 10:00-12:00 vs 11:00-13:00: overlapping
- 10:00-12:00 vs 12:00-13:00: not overlapping

## 8. UI Rules
- Use DESIGN_SYSTEM.md
- Use reusable components
- Consistent colors and typography
- Mobile-first design
- No arbitrary visual changes

## 9. Deliverables
- Flutter source code
- GitHub repository (public or invite the lecturer)
- README: name, NIM, app title, how to run, minimum 4 screenshots
- Release APK
- Demo video (3-5 minutes) showing all required features

## 10. Scope Restrictions
- No Supabase
- No unnecessary authentication
- No unrelated features
- No unnecessary dependencies
- No overengineering

## 11. Bonus (only after all required features work)
- Send booking confirmation to WhatsApp with url_launcher

## 12. Keputusan Tambahan
- Batal: tim tidak jadi main, data tetap di riwayat
- Hapus: hanya untuk salah input, perlu konfirmasi
- Pembayaran disimpan sebagai jumlah uang yang sudah dibayar
- Status bayar: 0 = Belum Bayar; kurang dari total = DP;
  sama dengan total = Lunas
- Booking baru boleh bayar 0; jika membayar, minimal sebesar DP 30%
- Pembayaran tidak boleh melebihi total
- Pembayaran tambahan bebas nominalnya sampai sisa tagihan,
  dan sediakan tombol "Lunasi"
- Jika booking diubah dan total baru lebih kecil dari yang
  sudah dibayar, tampilkan selisih sebagai kembalian, lalu
  jumlah dibayar menjadi sama dengan total
- DP booking yang batal tetap tercatat (tanpa fitur refund)
- Booking baru tidak boleh pada waktu yang sudah lewat; untuk
  hari ini jam mulai harus lebih besar dari jam sekarang
  (mis. pukul 14.10 paling cepat 15.00); saat edit, cek waktu
  lampau hanya jika tanggal atau jam mulai diubah
- Lapangan dengan riwayat booking apa pun tidak boleh dihapus
- Jenis rumput lapangan berupa dropdown: Sintetis, Vinyl, Matras
- Database awal kosong, tanpa seed data
- Riwayat per tim tidak membedakan huruf besar/kecil
- Dashboard hanya berisi ringkasan booking hari ini dan menu
- Navigasi dari Dashboard menggunakan push route, tanpa BottomNavigationBar
- Font Inter (Regular, SemiBold, Bold) di `assets/fonts/` dan didaftarkan di `pubspec.yaml`
- Komponen `EmptyState`, `LoadingState`, dan `ErrorState` diletakkan di `lib/widgets/` (`empty_state.dart`, `loading_state.dart`, `error_state.dart`)