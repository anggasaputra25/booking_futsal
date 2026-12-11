import 'package:booking_futsal/core/router/app_router.dart';
import 'package:booking_futsal/core/theme/app_colors.dart';
import 'package:booking_futsal/core/theme/app_spacing.dart';
import 'package:booking_futsal/core/utils/formatters.dart';
import 'package:booking_futsal/models/booking_model.dart';
import 'package:booking_futsal/models/field_model.dart';
import 'package:booking_futsal/providers/booking_provider.dart';
import 'package:booking_futsal/providers/field_provider.dart';
import 'package:booking_futsal/screens/booking/booking_form_screen.dart';
import 'package:booking_futsal/services/booking_service.dart';
import 'package:booking_futsal/widgets/app_button.dart';
import 'package:booking_futsal/widgets/app_card.dart';
import 'package:booking_futsal/widgets/empty_state.dart';
import 'package:booking_futsal/widgets/error_state.dart';
import 'package:booking_futsal/widgets/loading_state.dart';
import 'package:booking_futsal/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(scheduleDateProvider);
    final fieldsAsync = ref.watch(fieldsProvider);
    final bookingsAsync = ref.watch(bookingsProvider);
    final selectedDateKey = BookingModel.formatDateKey(selectedDate);

    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal Lapangan')),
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
              child: _DateSelectorCard(
                selectedDate: selectedDate,
                onPrevious: () =>
                    ref.read(scheduleDateProvider.notifier).shiftDays(-1),
                onNext: () =>
                    ref.read(scheduleDateProvider.notifier).shiftDays(1),
                onPickDate: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime(2024),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null && context.mounted) {
                    ref.read(scheduleDateProvider.notifier).setDate(picked);
                  }
                },
                onToday: () =>
                    ref.read(scheduleDateProvider.notifier).resetToToday(),
              ),
            ),
            Expanded(
              child: fieldsAsync.when(
                loading: () =>
                    const LoadingState(message: 'Memuat data lapangan...'),
                error: (error, _) => ErrorState(
                  message: error.toString(),
                  onRetry: () => ref.invalidate(fieldsProvider),
                ),
                data: (fields) {
                  if (fields.isEmpty) {
                    return EmptyState(
                      icon: Icons.stadium_outlined,
                      title: 'Belum ada lapangan',
                      subtitle:
                          'Tambahkan lapangan terlebih dahulu untuk melihat jadwal slot.',
                      actionLabel: 'Kelola Lapangan',
                      onAction: () => context.push(AppRoutes.fields),
                    );
                  }

                  return bookingsAsync.when(
                    loading: () =>
                        const LoadingState(message: 'Memuat jadwal booking...'),
                    error: (error, _) => ErrorState(
                      message: error.toString(),
                      onRetry: () => ref.invalidate(bookingsProvider),
                    ),
                    data: (bookings) {
                      final activeDayBookings = bookings
                          .where(
                            (b) =>
                                !b.isCancelled &&
                                BookingModel.formatDateKey(b.bookingDate) ==
                                    selectedDateKey,
                          )
                          .toList();

                      return ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        itemCount: fields.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.lg),
                        itemBuilder: (context, index) {
                          final field = fields[index];
                          final fieldBookings = activeDayBookings
                              .where((b) => b.fieldId == field.id)
                              .toList();
                          return _FieldScheduleCard(
                            field: field,
                            selectedDate: selectedDate,
                            bookings: fieldBookings,
                          );
                        },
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

class _DateSelectorCard extends StatelessWidget {
  const _DateSelectorCard({
    required this.selectedDate,
    required this.onPrevious,
    required this.onNext,
    required this.onPickDate,
    required this.onToday,
  });

  final DateTime selectedDate;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPickDate;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday =
        BookingModel.formatDateKey(selectedDate) ==
        BookingModel.formatDateKey(now);

    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Hari sebelumnya',
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left, color: AppColors.primary),
          ),
          Expanded(
            child: InkWell(
              onTap: onPickDate,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      formatDateDisplay(selectedDate),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!isToday) ...[
            SecondaryButton(
              label: 'Hari Ini',
              isFullWidth: false,
              onPressed: onToday,
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          IconButton(
            tooltip: 'Hari berikutnya',
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _FieldScheduleCard extends StatelessWidget {
  const _FieldScheduleCard({
    required this.field,
    required this.selectedDate,
    required this.bookings,
  });

  final FieldModel field;
  final DateTime selectedDate;
  final List<BookingModel> bookings;

  BookingModel? _bookingForHour(int hour) {
    for (final booking in bookings) {
      if (hour >= booking.startHour && hour < booking.endHour) {
        return booking;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final hours = List<int>.generate(
      closeHour - openHour,
      (index) => openHour + index,
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  field.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusBadge(
                label: field.grassType,
                type: StatusBadgeType.primary,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ...hours.map((hour) {
            final booking = _bookingForHour(hour);
            final isBooked = booking != null;
            final isPast = isBookingInPast(selectedDate, hour);
            final isPeak = hour >= peakStart && hour < peakEnd;

            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.md),
                onTap: () {
                  if (isBooked) {
                    if (booking.id != null) {
                      context.push(AppRoutes.bookingDetailPath(booking.id!));
                    }
                    return;
                  }
                  if (isPast) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Slot waktu ini sudah lewat.'),
                      ),
                    );
                    return;
                  }
                  context.push(
                    AppRoutes.bookingForm,
                    extra: BookingFormArgs(
                      initialFieldId: field.id,
                      initialDate: selectedDate,
                      initialStartHour: hour,
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: isBooked
                        ? AppColors.primary.withValues(alpha: 0.06)
                        : isPast
                        ? AppColors.background
                        : AppColors.white,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: isBooked
                          ? AppColors.primary.withValues(alpha: 0.25)
                          : AppColors.textSecondary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 108,
                        child: Text(
                          formatHourRange(hour, 1),
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: isPast && !isBooked
                                    ? AppColors.textSecondary
                                    : AppColors.textPrimary,
                              ),
                        ),
                      ),
                      Expanded(
                        child: isBooked
                            ? Text(
                                booking.teamName,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                                overflow: TextOverflow.ellipsis,
                              )
                            : Text(
                                isPast
                                    ? 'Lewat'
                                    : 'Tersedia • ${formatRupiah(isPeak ? peakRate : normalRate)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                      ),
                      if (isBooked)
                        StatusBadge.fromPaymentStatus(booking.paymentStatus)
                      else if (!isPast)
                        const StatusBadge(
                          label: 'Kosong',
                          type: StatusBadgeType.success,
                        )
                      else
                        const StatusBadge(
                          label: 'Tutup',
                          type: StatusBadgeType.neutral,
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
