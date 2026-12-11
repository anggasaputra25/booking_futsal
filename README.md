# Booking Lapangan Futsal

- **Nama:** I Ketut Angga Saputra
- **NIM:** 2401020053
- **Mata Kuliah:** Pemrograman Mobile (IF23P1903)

Aplikasi manajemen booking lapangan futsal berbasis Flutter dengan penyimpanan lokal SQLite (`sqflite`), state management Riverpod, dan navigasi `go_router`.

## Fitur Utama
- **Kelola Lapangan:** Tambah, ubah, dan hapus lapangan (Sintetis, Vinyl, Matras). Lapangan yang memiliki riwayat booking tidak dapat dihapus.
- **Jadwal Lapangan:** Melihat slot tersedia dan terisi berdasarkan tanggal (`08.00 - 23.00`) serta mencegah jadwal bentrok.
- **Booking & Pembayaran:** Perhitungan tarif normal (`Rp100.000/jam`) dan jam puncak `17.00 - 22.00` (`Rp150.000/jam`), DP 30% dibulatkan ke atas ke kelipatan `Rp1.000`, status bayar (`Belum Bayar`, `DP`, `Lunas`), pelunasan, dan penyesuaian kembalian saat edit.
- **Riwayat Booking:** Pencarian nama tim (case-insensitive), detail booking, pembatalan (membebaskan slot tanpa menghapus riwayat), dan penghapusan data salah input.

## Cara Menjalankan
1. Pastikan Flutter SDK stable sudah terpasang.
2. Pastikan file font Inter (`Inter-Regular.ttf`, `Inter-SemiBold.ttf`, `Inter-Bold.ttf`) tersedia di `assets/fonts/` dan terdaftar di `pubspec.yaml`.
3. Ambil dependensi:
   ```bash
   flutter pub get
   ```
4. Jalankan aplikasi:
   ```bash
   flutter run
   ```
5. Jalankan analisis dan pengujian:
   ```bash
   flutter analyze
   flutter test
   ```

## Screenshot
1. **Dashboard**  
   `<!-- Tambahkan screenshot Dashboard di sini -->`

2. **Jadwal Lapangan**  
   `<!-- Tambahkan screenshot Jadwal Lapangan di sini -->`

3. **Form & Detail Booking**  
   `<!-- Tambahkan screenshot Form / Detail Booking di sini -->`

4. **Riwayat & Kelola Lapangan**  
   `<!-- Tambahkan screenshot Riwayat / Kelola Lapangan di sini -->`
