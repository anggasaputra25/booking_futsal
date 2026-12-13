import 'package:booking_futsal/core/router/app_router.dart';
import 'package:booking_futsal/core/theme/app_colors.dart';
import 'package:booking_futsal/core/theme/app_spacing.dart';
import 'package:booking_futsal/core/utils/formatters.dart';
import 'package:booking_futsal/models/booking_model.dart';
import 'package:booking_futsal/providers/booking_provider.dart';
import 'package:booking_futsal/screens/booking/booking_form_screen.dart';
import 'package:booking_futsal/services/booking_service.dart';
import 'package:booking_futsal/services/whatsapp_service.dart';
import 'package:booking_futsal/widgets/app_button.dart';
import 'package:booking_futsal/widgets/app_card.dart';
import 'package:booking_futsal/widgets/app_text_field.dart';
import 'package:booking_futsal/widgets/empty_state.dart';
import 'package:booking_futsal/widgets/error_state.dart';
import 'package:booking_futsal/widgets/loading_state.dart';
import 'package:booking_futsal/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class BookingDetailScreen extends ConsumerWidget {
  const BookingDetailScreen({
    super.key,
    required this.bookingId,
  });

  final int? bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingsAsync = ref.watch(bookingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Booking')),
      body: SafeArea(
        child: bookingsAsync.when(
          loading: () =>
              const LoadingState(message: 'Memuat detail booking...'),
          error: (error, _) => ErrorState(
            message: error.toString(),
            onRetry: () => ref.invalidate(bookingsProvider),
          ),
          data: (bookings) {
            final booking = bookings.cast<BookingModel?>().firstWhere(
              (b) => b?.id == bookingId,
              orElse: () => null,
            );

            if (booking == null) {
              return EmptyState(
                icon: Icons.search_off_outlined,
                title: 'Booking tidak ditemukan',
                subtitle: 'Data booking mungkin sudah dihapus.',
                actionLabel: 'Kembali',
                onAction: () => context.pop(),
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    booking.teamName,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    booking.phoneNumber,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodyMedium?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            StatusBadge.fromBookingStatus(booking.status),
                          ],
                        ),
                        const Divider(),
                        _DetailRow(
                          label: 'Lapangan',
                          value: booking.fieldName ?? 'Lapangan #${booking.fieldId}',
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _DetailRow(
                          label: 'Tanggal',
                          value: formatDateDisplay(booking.bookingDate),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _DetailRow(
                          label: 'Waktu',
                          value:
                              '${formatHourRange(booking.startHour, booking.duration)} (${booking.duration} jam)',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Pembayaran',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            StatusBadge.fromPaymentStatus(
                              booking.paymentStatus,
                            ),
                          ],
                        ),
                        const Divider(),
                        _DetailRow(
                          label: 'Total Harga',
                          value: formatRupiah(booking.totalPrice),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _DetailRow(
                          label: 'Minimal DP (30%)',
                          value: formatRupiah(booking.depositAmount),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _DetailRow(
                          label: 'Sudah Dibayar',
                          value: formatRupiah(booking.paidAmount),
                          valueColor: AppColors.success,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _DetailRow(
                          label: 'Sisa Tagihan',
                          value: formatRupiah(booking.remainingAmount),
                          valueColor: booking.remainingAmount > 0
                              ? AppColors.danger
                              : AppColors.textPrimary,
                          isBold: true,
                        ),
                        if (booking.isCancelled) ...[
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Booking ini telah dibatalkan. Slot waktu sudah dibebaskan dan pembayaran yang tercatat tetap tersimpan di riwayat.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  if (!booking.isCancelled) ...[
                    if (booking.remainingAmount > 0) ...[
                      PrimaryButton(
                        label: 'Catat Pembayaran',
                        icon: Icons.payments_outlined,
                        onPressed: () =>
                            _showPaymentDialog(context, ref, booking),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    SecondaryButton(
                      label: 'Kirim Konfirmasi WhatsApp',
                      icon: Icons.chat_outlined,
                      borderColor: AppColors.success,
                      foregroundColor: AppColors.success,
                      onPressed: () => _sendWhatsAppConfirmation(context, booking),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SecondaryButton(
                      label: 'Edit Booking',
                      icon: Icons.edit_outlined,
                      onPressed: () => context.push(
                        AppRoutes.bookingForm,
                        extra: BookingFormArgs(booking: booking),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SecondaryButton(
                      label: 'Batalkan Booking',
                      icon: Icons.cancel_outlined,
                      borderColor: AppColors.warning,
                      foregroundColor: AppColors.warning,
                      onPressed: () =>
                          _confirmCancelBooking(context, ref, booking),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  SecondaryButton(
                    label: 'Hapus Booking',
                    icon: Icons.delete_outline,
                    borderColor: AppColors.danger,
                    foregroundColor: AppColors.danger,
                    onPressed: () =>
                        _confirmDeleteBooking(context, ref, booking),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _sendWhatsAppConfirmation(
    BuildContext context,
    BookingModel booking,
  ) async {
    try {
      final launched = await launchBookingConfirmationWhatsApp(booking);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.danger,
            content: Text(
              'Tidak dapat membuka WhatsApp. Pastikan WhatsApp atau browser terpasang.',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.danger,
            content: Text('Gagal mengirim konfirmasi WhatsApp: $e'),
          ),
        );
      }
    }
  }

  Future<void> _showPaymentDialog(
    BuildContext context,
    WidgetRef ref,
    BookingModel booking,
  ) async {
    final resultMessage = await showDialog<String>(
      context: context,
      builder: (_) => _PaymentDialog(booking: booking),
    );

    if (resultMessage != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(resultMessage)),
      );
    }
  }

  Future<void> _confirmCancelBooking(
    BuildContext context,
    WidgetRef ref,
    BookingModel booking,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batalkan Booking'),
        content: Text(
          'Batalkan booking tim "${booking.teamName}"? Data tetap tersimpan di riwayat, slot jadwal akan terbuka kembali, dan DP yang sudah dibayar tetap tercatat.',
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Tidak',
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: PrimaryButton(
                  label: 'Ya, Batalkan',
                  backgroundColor: AppColors.warning,
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed != true || booking.id == null || !context.mounted) return;
    await ref.read(bookingsProvider.notifier).cancelBooking(booking.id!);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking berhasil dibatalkan.')),
      );
    }
  }

  Future<void> _confirmDeleteBooking(
    BuildContext context,
    WidgetRef ref,
    BookingModel booking,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Booking'),
        content: Text(
          'Hapus permanen booking "${booking.teamName}"? Gunakan hapus hanya untuk data salah input.',
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Batal',
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: PrimaryButton(
                  label: 'Hapus',
                  backgroundColor: AppColors.danger,
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed != true || booking.id == null || !context.mounted) return;
    await ref.read(bookingsProvider.notifier).deleteBooking(booking.id!);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking berhasil dihapus.')),
      );
      context.pop();
    }
  }
}

class _PaymentDialog extends ConsumerStatefulWidget {
  const _PaymentDialog({required this.booking});

  final BookingModel booking;

  @override
  ConsumerState<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends ConsumerState<_PaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _payAll() async {
    setState(() => _isSaving = true);
    try {
      await ref.read(bookingsProvider.notifier).payRemaining(widget.booking);
      if (!mounted) return;
      Navigator.of(context).pop('Booking berhasil dilunasi.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(e.toString()),
        ),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final amount = int.parse(_amountController.text.trim());
      await ref.read(bookingsProvider.notifier).addPayment(
        booking: widget.booking,
        additionalAmount: amount,
      );
      if (!mounted) return;
      Navigator.of(context).pop('Pembayaran berhasil dicatat.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(e.toString()),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    return AlertDialog(
      title: const Text('Catat Pembayaran'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sisa tagihan: ${formatRupiah(booking.remainingAmount)}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            if (booking.paidAmount == 0) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Pembayaran pertama minimal DP 30% (${formatRupiah(booking.depositAmount)}).',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'Nominal Pembayaran (Rp)',
              hint: 'Masukkan nominal',
              controller: _amountController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (value) {
                final amount = int.tryParse(value?.trim() ?? '');
                if (amount == null) {
                  return 'Masukkan nominal yang valid';
                }
                return validateAdditionalPayment(
                  currentPaid: booking.paidAmount,
                  additionalAmount: amount,
                  totalPrice: booking.totalPrice,
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            SecondaryButton(
              label: 'Lunasi (${formatRupiah(booking.remainingAmount)})',
              onPressed: _isSaving ? null : _payAll,
            ),
          ],
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: 'Batal',
                onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: PrimaryButton(
                label: 'Simpan',
                isLoading: _isSaving,
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
