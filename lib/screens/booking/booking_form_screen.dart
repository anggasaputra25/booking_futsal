import 'package:booking_futsal/core/router/app_router.dart';
import 'package:booking_futsal/core/theme/app_colors.dart';
import 'package:booking_futsal/core/theme/app_spacing.dart';
import 'package:booking_futsal/core/utils/formatters.dart';
import 'package:booking_futsal/models/booking_model.dart';
import 'package:booking_futsal/models/field_model.dart';
import 'package:booking_futsal/providers/booking_provider.dart';
import 'package:booking_futsal/providers/field_provider.dart';
import 'package:booking_futsal/services/booking_service.dart';
import 'package:booking_futsal/widgets/app_button.dart';
import 'package:booking_futsal/widgets/app_card.dart';
import 'package:booking_futsal/widgets/app_text_field.dart';
import 'package:booking_futsal/widgets/empty_state.dart';
import 'package:booking_futsal/widgets/error_state.dart';
import 'package:booking_futsal/widgets/loading_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class BookingFormArgs {
  const BookingFormArgs({
    this.booking,
    this.initialFieldId,
    this.initialDate,
    this.initialStartHour,
  });

  final BookingModel? booking;
  final int? initialFieldId;
  final DateTime? initialDate;
  final int? initialStartHour;
}

class BookingFormScreen extends ConsumerStatefulWidget {
  const BookingFormScreen({
    super.key,
    this.args = const BookingFormArgs(),
  });

  final BookingFormArgs args;

  @override
  ConsumerState<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends ConsumerState<BookingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _teamController;
  late final TextEditingController _phoneController;
  late final TextEditingController _dateController;
  late final TextEditingController _paidController;

  int? _selectedFieldId;
  late DateTime _selectedDate;
  late int _selectedStartHour;
  late int _selectedDuration;
  bool _isSubmitting = false;

  bool get _isEditing => widget.args.booking != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.args.booking;
    final now = DateTime.now();

    _teamController = TextEditingController(text: existing?.teamName ?? '');
    _phoneController = TextEditingController(text: existing?.phoneNumber ?? '');
    _paidController = TextEditingController(text: '0');

    _selectedFieldId = existing?.fieldId ?? widget.args.initialFieldId;
    _selectedDate =
        existing?.bookingDate ??
        widget.args.initialDate ??
        DateTime(now.year, now.month, now.day);
    _dateController = TextEditingController(
      text: formatDateDisplay(_selectedDate),
    );

    final defaultHour = now.hour + 1;
    final fallbackStart = defaultHour >= openHour && defaultHour < closeHour
        ? defaultHour
        : openHour;
    _selectedStartHour =
        existing?.startHour ?? widget.args.initialStartHour ?? fallbackStart;
    _selectedDuration = existing?.duration ?? 1;

    final maxDur = closeHour - _selectedStartHour;
    if (_selectedDuration > maxDur) {
      _selectedDuration = maxDur > 0 ? maxDur : 1;
    }
  }

  @override
  void dispose() {
    _teamController.dispose();
    _phoneController.dispose();
    _dateController.dispose();
    _paidController.dispose();
    super.dispose();
  }

  int get _maxDuration => closeHour - _selectedStartHour;

  int get _totalPrice => calculatePrice(_selectedStartHour, _selectedDuration);

  int get _depositAmount => calculateDeposit(_totalPrice);

  @override
  Widget build(BuildContext context) {
    final fieldsAsync = ref.watch(fieldsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Booking' : 'Buat Booking'),
      ),
      body: SafeArea(
        child: fieldsAsync.when(
          loading: () => const LoadingState(message: 'Memuat data lapangan...'),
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
                    'Tambahkan minimal satu lapangan terlebih dahulu sebelum membuat booking.',
                actionLabel: 'Kelola Lapangan',
                onAction: () => context.push(AppRoutes.fields),
              );
            }

            final validFieldId = fields.any((f) => f.id == _selectedFieldId)
                ? _selectedFieldId
                : fields.first.id;
            _selectedFieldId = validFieldId;

            final hourOptions = List<int>.generate(
              closeHour - openHour,
              (index) => openHour + index,
            );
            final durationOptions = List<int>.generate(
              _maxDuration,
              (index) => index + 1,
            );

            final existingBooking = widget.args.booking;
            final editPaymentPreview = existingBooking == null
                ? null
                : resolveEditedPayment(
                    existingPaid: existingBooking.paidAmount,
                    newTotal: _totalPrice,
                  );

            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppTextField(
                      label: 'Nama Tim',
                      hint: 'Contoh: Garuda FC',
                      controller: _teamController,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama tim wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppTextField(
                      label: 'Nomor HP',
                      hint: 'Contoh: 081234567890',
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        final digits = value?.trim() ?? '';
                        if (digits.isEmpty) {
                          return 'Nomor HP wajib diisi';
                        }
                        if (digits.length < 8) {
                          return 'Nomor HP minimal 8 digit';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Lapangan',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    DropdownButtonFormField<int>(
                      value: validFieldId,
                      items: fields
                          .where((f) => f.id != null)
                          .map(
                            (FieldModel f) => DropdownMenuItem<int>(
                              value: f.id,
                              child: Text('${f.name} (${f.grassType})'),
                            ),
                          )
                          .toList(),
                      onChanged: _isSubmitting
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() => _selectedFieldId = value);
                              }
                            },
                      validator: (value) {
                        if (value == null) return 'Pilih lapangan';
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppTextField(
                      label: 'Tanggal Main',
                      controller: _dateController,
                      readOnly: true,
                      suffixIcon: const Icon(Icons.calendar_today_outlined),
                      onTap: _isSubmitting ? null : _pickDate,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Jam Mulai',
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              DropdownButtonFormField<int>(
                                value: _selectedStartHour,
                                items: hourOptions
                                    .map(
                                      (h) => DropdownMenuItem<int>(
                                        value: h,
                                        child: Text(formatHour(h)),
                                      ),
                                    )
                                    .toList(),
                                onChanged: _isSubmitting
                                    ? null
                                    : (value) {
                                        if (value == null) return;
                                        setState(() {
                                          _selectedStartHour = value;
                                          final maxDur = closeHour - value;
                                          if (_selectedDuration > maxDur) {
                                            _selectedDuration = maxDur;
                                          }
                                        });
                                      },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Durasi',
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              DropdownButtonFormField<int>(
                                value: _selectedDuration,
                                items: durationOptions
                                    .map(
                                      (d) => DropdownMenuItem<int>(
                                        value: d,
                                        child: Text('$d jam'),
                                      ),
                                    )
                                    .toList(),
                                onChanged: _isSubmitting
                                    ? null
                                    : (value) {
                                        if (value != null) {
                                          setState(
                                            () => _selectedDuration = value,
                                          );
                                        }
                                      },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _PriceSummaryCard(
                      startHour: _selectedStartHour,
                      duration: _selectedDuration,
                      totalPrice: _totalPrice,
                      depositAmount: _depositAmount,
                      existingPaid: existingBooking?.paidAmount,
                      editPaymentPreview: editPaymentPreview,
                    ),
                    if (!_isEditing) ...[
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        label: 'Pembayaran Awal (Rp)',
                        hint: 'Isi 0 jika belum bayar',
                        controller: _paidController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: (value) {
                          final raw = value?.trim() ?? '';
                          final amount = raw.isEmpty ? 0 : int.tryParse(raw);
                          if (amount == null) {
                            return 'Nominal pembayaran tidak valid';
                          }
                          return validateInitialPayment(amount, _totalPrice);
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Boleh 0 (Belum Bayar). Jika membayar di awal, minimal DP 30% (${formatRupiah(_depositAmount)}).',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    PrimaryButton(
                      label: _isEditing
                          ? 'Simpan Perubahan'
                          : 'Simpan Booking',
                      isLoading: _isSubmitting,
                      onPressed: () => _submit(validFieldId),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstDate = _selectedDate.isBefore(today) ? _selectedDate : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: firstDate,
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = formatDateDisplay(picked);
      });
    }
  }

  Future<void> _submit(int? fieldId) async {
    if (fieldId == null) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final notifier = ref.read(bookingsProvider.notifier);
      if (_isEditing) {
        final result = await notifier.updateBooking(
          existing: widget.args.booking!,
          fieldId: fieldId,
          teamName: _teamController.text,
          phoneNumber: _phoneController.text,
          bookingDate: _selectedDate,
          startHour: _selectedStartHour,
          duration: _selectedDuration,
        );

        if (!mounted) return;
        if (result.hasChange) {
          await showDialog<void>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('Perubahan Disimpan'),
              content: Text(
                'Total baru lebih kecil dari jumlah yang sudah dibayar.\n\n'
                'Kembalian: ${formatRupiah(result.changeAmount)}\n'
                'Jumlah dibayar disesuaikan menjadi: ${formatRupiah(result.adjustedPaidAmount)}',
              ),
              actions: [
                PrimaryButton(
                  label: 'Mengerti',
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Booking berhasil diperbarui.')),
          );
        }
        if (mounted) context.pop();
      } else {
        final rawPaid = _paidController.text.trim();
        final paidAmount = rawPaid.isEmpty ? 0 : int.parse(rawPaid);
        await notifier.createBooking(
          fieldId: fieldId,
          teamName: _teamController.text,
          phoneNumber: _phoneController.text,
          bookingDate: _selectedDate,
          startHour: _selectedStartHour,
          duration: _selectedDuration,
          paidAmount: paidAmount,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking berhasil dibuat.')),
        );
        context.pop();
      }
    } on ArgumentError catch (e) {
      _showError(e.message.toString());
    } on StateError catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Gagal menyimpan booking: $e');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.danger,
        content: Text(message),
      ),
    );
  }
}

class _PriceSummaryCard extends StatelessWidget {
  const _PriceSummaryCard({
    required this.startHour,
    required this.duration,
    required this.totalPrice,
    required this.depositAmount,
    this.existingPaid,
    this.editPaymentPreview,
  });

  final int startHour;
  final int duration;
  final int totalPrice;
  final int depositAmount;
  final int? existingPaid;
  final EditPaymentResult? editPaymentPreview;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.primary.withValues(alpha: 0.04),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ringkasan Biaya',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          _SummaryRow(
            label: 'Jam Main',
            value: formatHourRange(startHour, duration),
          ),
          const SizedBox(height: AppSpacing.sm),
          _SummaryRow(
            label: 'Total Harga',
            value: formatRupiah(totalPrice),
            isBold: true,
          ),
          const SizedBox(height: AppSpacing.sm),
          _SummaryRow(
            label: 'Minimal DP (30%)',
            value: formatRupiah(depositAmount),
          ),
          if (existingPaid != null && editPaymentPreview != null) ...[
            const Divider(),
            _SummaryRow(
              label: 'Sudah Dibayar Sebelumnya',
              value: formatRupiah(existingPaid!),
            ),
            if (editPaymentPreview!.hasChange) ...[
              const SizedBox(height: AppSpacing.sm),
              _SummaryRow(
                label: 'Kembalian',
                value: formatRupiah(editPaymentPreview!.changeAmount),
                valueColor: AppColors.warning,
                isBold: true,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Jumlah dibayar akan disesuaikan menjadi ${formatRupiah(editPaymentPreview!.adjustedPaidAmount)}.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ] else if (existingPaid! > 0 &&
                existingPaid! < depositAmount &&
                totalPrice > existingPaid!) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Pembayaran lama tetap tersimpan dan sisa tagihan dapat dilunasi nanti.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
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
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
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
