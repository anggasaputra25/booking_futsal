import 'package:booking_futsal/core/theme/app_colors.dart';
import 'package:booking_futsal/core/theme/app_spacing.dart';
import 'package:booking_futsal/models/booking_model.dart';
import 'package:flutter/material.dart';

enum StatusBadgeType {
  success,
  warning,
  danger,
  neutral,
  primary,
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.type = StatusBadgeType.neutral,
  });

  factory StatusBadge.fromPaymentStatus(PaymentStatus status) {
    switch (status) {
      case PaymentStatus.unpaid:
        return StatusBadge(label: status.label, type: StatusBadgeType.danger);
      case PaymentStatus.dp:
        return StatusBadge(label: status.label, type: StatusBadgeType.warning);
      case PaymentStatus.paid:
        return StatusBadge(label: status.label, type: StatusBadgeType.success);
    }
  }

  factory StatusBadge.fromBookingStatus(BookingStatus status) {
    switch (status) {
      case BookingStatus.active:
        return StatusBadge(label: status.label, type: StatusBadgeType.primary);
      case BookingStatus.cancelled:
        return StatusBadge(label: status.label, type: StatusBadgeType.neutral);
    }
  }

  final String label;
  final StatusBadgeType type;

  Color get _color {
    switch (type) {
      case StatusBadgeType.success:
        return AppColors.success;
      case StatusBadgeType.warning:
        return AppColors.warning;
      case StatusBadgeType.danger:
        return AppColors.danger;
      case StatusBadgeType.neutral:
        return AppColors.textSecondary;
      case StatusBadgeType.primary:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final badgeColor = _color;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: badgeColor.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: badgeColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
