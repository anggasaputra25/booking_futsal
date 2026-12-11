# DESIGN SYSTEM — BOOKING FUTSAL

## Visual Direction
Modern Sports Management.
Clean, premium, minimal, professional.

## Color
- Primary: #101C2C
- Surface: #1D2D42
- Accent: #B8F34A
- Background: #F4F7FA
- White: #FFFFFF
- Success: #16A34A
- Warning: #F59E0B
- Danger: #DC2626
- Text Primary: #172033
- Text Secondary: #64748B

## Typography
- Font: Inter (bundled as a local asset)
- Heading: SemiBold/Bold
- Body: Regular
- Caption: Regular

## Spacing
- 4, 8, 12, 16, 24, 32

## Radius
- Small: 8
- Medium: 12
- Large: 16
- Extra Large: 24

## Components
- PrimaryButton and SecondaryButton (app_button.dart)
- AppCard
- AppTextField
- StatusBadge
- EmptyState
- LoadingState
- ErrorState

## Rules
1. Semua halaman menggunakan AppTheme.
2. Semua warna berasal dari AppColors.
3. Semua spacing menggunakan skala yang ditentukan.
4. Semua tombol menggunakan komponen reusable.
5. Semua form memiliki validasi.
6. Jangan membuat style baru tanpa alasan.
7. Pertahankan konsistensi pada seluruh halaman.
8. Gunakan SafeArea dan responsive layout.