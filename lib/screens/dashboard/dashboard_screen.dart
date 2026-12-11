import 'package:booking_futsal/core/router/app_router.dart';
import 'package:booking_futsal/core/theme/app_colors.dart';
import 'package:booking_futsal/core/theme/app_spacing.dart';
import 'package:booking_futsal/core/utils/formatters.dart';
import 'package:booking_futsal/models/booking_model.dart';
import 'package:booking_futsal/providers/booking_provider.dart';
import 'package:booking_futsal/widgets/app_card.dart';
import 'package:booking_futsal/widgets/empty_state.dart';
import 'package:booking_futsal/widgets/error_state.dart';
import 'package:booking_futsal/widgets/loading_state.dart';
import 'package:booking_futsal/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingsAsync = ref.watch(bookingsProvider);
    final now = DateTime.now();
    final todayKey = BookingModel.formatDateKey(now);

    return Scaffold(
      appBar: AppBar(title: const Text('Booking Futsal')),
      body: SafeArea(
        child: bookingsAsync.when(
          loading: () => const LoadingState(
            message: 'Memuat ringkasan booking hari ini...',
          ),
          error: (error, _) => ErrorState(
            message: error.toString(),
            onRetry: () => ref.invalidate(bookingsProvider),
          ),
          data: (bookings) {
            final todayActive = bookings
                .where(
                  (b) =>
                      !b.isCancelled &&
                      BookingModel.formatDateKey(b.bookingDate) == todayKey,
                )
                .toList()
              ..sort((a, b) => a.startHour.compareTo(b.startHour));

            final paidCount = todayActive
                .where((b) => b.paymentStatus == PaymentStatus.paid)
                .length;
            final dpCount = todayActive
                .where((b) => b.paymentStatus == PaymentStatus.dp)
                .length;
            final unpaidCount = todayActive
                .where((b) => b.paymentStatus == PaymentStatus.unpaid)
                .length;

            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(bookingsProvider),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  _TodaySummaryCard(
                    today: now,
                    totalActive: todayActive.length,
                    paidCount: paidCount,
                    dpCount: dpCount,
                    unpaidCount: unpaidCount,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Menu Utama',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  GridView(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: AppSpacing.md,
                          crossAxisSpacing: AppSpacing.md,
                          mainAxisExtent: 120,
                        ),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _MenuCard(
                        icon: Icons.calendar_month_outlined,
                        title: 'Jadwal Lapangan',
                        subtitle: 'Cek slot tersedia',
                        onTap: () => context.push(AppRoutes.schedule),
                      ),
                      _MenuCard(
                        icon: Icons.add_circle_outline,
                        title: 'Buat Booking',
                        subtitle: 'Tambah pesanan baru',
                        onTap: () => context.push(AppRoutes.bookingForm),
                      ),
                      _MenuCard(
                        icon: Icons.stadium_outlined,
                        title: 'Kelola Lapangan',
                        subtitle: 'Daftar & jenis rumput',
                        onTap: () => context.push(AppRoutes.fields),
                      ),
                      _MenuCard(
                        icon: Icons.history,
                        title: 'Riwayat Booking',
                        subtitle: 'Cari tim & detail',
                        onTap: () => context.push(AppRoutes.history),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Booking Hari Ini',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (todayActive.isEmpty)
                    const EmptyState(
                      icon: Icons.event_available_outlined,
                      title: 'Belum ada booking hari ini',
                      subtitle:
                          'Pilih menu Buat Booking atau Jadwal Lapangan untuk memesan slot.',
                    )
                  else
                    ...todayActive.map(
                      (booking) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: AppCard(
                          onTap: booking.id == null
                              ? null
                              : () => context.push(
                                  AppRoutes.bookingDetailPath(booking.id!),
                                ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.sm,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.08,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.sm,
                                  ),
                                ),
                                child: Text(
                                  formatHour(booking.startHour),
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(color: AppColors.primary),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      booking.teamName,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      '${booking.fieldName ?? 'Lapangan'} • ${formatHourRange(booking.startHour, booking.duration)}',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              StatusBadge.fromPaymentStatus(
                                booking.paymentStatus,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TodaySummaryCard extends StatelessWidget {
  const _TodaySummaryCard({
    required this.today,
    required this.totalActive,
    required this.paidCount,
    required this.dpCount,
    required this.unpaidCount,
  });

  final DateTime today;
  final int totalActive;
  final int paidCount;
  final int dpCount;
  final int unpaidCount;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.primary,
      borderColor: AppColors.primary,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Ringkasan Hari Ini',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.white,
                ),
              ),
              Text(
                formatDateDisplay(today),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.white.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '$totalActive Booking Aktif',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: AppColors.accent,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              _SummaryStat(label: 'Lunas', count: paidCount),
              const SizedBox(width: AppSpacing.sm),
              _SummaryStat(label: 'DP', count: dpCount),
              const SizedBox(width: AppSpacing.sm),
              _SummaryStat(label: 'Belum Bayar', count: unpaidCount),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.label,
    required this.count,
  });

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$count',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.white,
              ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.white.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon, size: 22, color: AppColors.primary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
