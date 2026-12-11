import 'package:booking_futsal/core/router/app_router.dart';
import 'package:booking_futsal/core/theme/app_spacing.dart';
import 'package:booking_futsal/core/utils/formatters.dart';
import 'package:booking_futsal/providers/booking_provider.dart';
import 'package:booking_futsal/widgets/app_card.dart';
import 'package:booking_futsal/widgets/app_text_field.dart';
import 'package:booking_futsal/widgets/empty_state.dart';
import 'package:booking_futsal/widgets/error_state.dart';
import 'package:booking_futsal/widgets/loading_state.dart';
import 'package:booking_futsal/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(historySearchQueryProvider),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bookingsAsync = ref.watch(bookingsProvider);
    final searchQuery = ref.watch(historySearchQueryProvider);
    final normalizedQuery = searchQuery.trim().toLowerCase();

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Booking')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: AppTextField(
                label: 'Cari Tim',
                hint: 'Masukkan nama tim...',
                controller: _searchController,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Bersihkan pencarian',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          ref
                              .read(historySearchQueryProvider.notifier)
                              .clear();
                        },
                      ),
                onChanged: (value) => ref
                    .read(historySearchQueryProvider.notifier)
                    .setQuery(value),
              ),
            ),
            Expanded(
              child: bookingsAsync.when(
                loading: () =>
                    const LoadingState(message: 'Memuat riwayat booking...'),
                error: (error, _) => ErrorState(
                  message: error.toString(),
                  onRetry: () => ref.invalidate(bookingsProvider),
                ),
                data: (bookings) {
                  final filtered = normalizedQuery.isEmpty
                      ? bookings
                      : bookings
                            .where(
                              (b) => b.teamName
                                  .toLowerCase()
                                  .contains(normalizedQuery),
                            )
                            .toList();

                  if (bookings.isEmpty) {
                    return const EmptyState(
                      icon: Icons.history,
                      title: 'Belum ada riwayat booking',
                      subtitle: 'Semua booking yang dibuat akan muncul di sini.',
                    );
                  }

                  if (filtered.isEmpty) {
                    return EmptyState(
                      icon: Icons.search_off_outlined,
                      title: 'Tim tidak ditemukan',
                      subtitle:
                          'Tidak ada booking untuk nama tim "$searchQuery".',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      final booking = filtered[index];
                      return AppCard(
                        onTap: booking.id == null
                            ? null
                            : () => context.push(
                                AppRoutes.bookingDetailPath(booking.id!),
                              ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    booking.teamName,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                ),
                                StatusBadge.fromBookingStatus(booking.status),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              '${booking.fieldName ?? 'Lapangan'} • ${formatDateDisplay(booking.bookingDate)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              formatHourRange(
                                booking.startHour,
                                booking.duration,
                              ),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  formatRupiah(booking.totalPrice),
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                StatusBadge.fromPaymentStatus(
                                  booking.paymentStatus,
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
