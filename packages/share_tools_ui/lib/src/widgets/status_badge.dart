import 'package:flutter/material.dart';

import 'package:share_tools_core/share_tools_core.dart';

import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.icon,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;

  factory StatusBadge.availability(bool isAvailable) {
    if (isAvailable) {
      return const StatusBadge(
        label: 'Available',
        backgroundColor: AppColors.successLight,
        foregroundColor: AppColors.success,
        icon: Icons.check_circle_rounded,
      );
    }
    return const StatusBadge(
      label: 'Borrowed',
      backgroundColor: AppColors.warningLight,
      foregroundColor: AppColors.warning,
      icon: Icons.schedule_rounded,
    );
  }

  factory StatusBadge.borrowStatus(BorrowStatus status, {bool isOverdue = false}) {
    if (isOverdue && status == BorrowStatus.approved) {
      return const StatusBadge(
        label: 'Overdue',
        backgroundColor: AppColors.dangerLight,
        foregroundColor: AppColors.danger,
        icon: Icons.warning_amber_rounded,
      );
    }

    switch (status) {
      case BorrowStatus.pending:
        return const StatusBadge(
          label: 'Pending',
          backgroundColor: AppColors.warningLight,
          foregroundColor: AppColors.warning,
          icon: Icons.hourglass_top_rounded,
        );
      case BorrowStatus.approved:
        return const StatusBadge(
          label: 'Active Loan',
          backgroundColor: AppColors.primaryLight,
          foregroundColor: AppColors.primary,
          icon: Icons.handshake_outlined,
        );
      case BorrowStatus.returned:
        return const StatusBadge(
          label: 'Returned',
          backgroundColor: AppColors.successLight,
          foregroundColor: AppColors.success,
          icon: Icons.task_alt_rounded,
        );
      case BorrowStatus.declined:
        return const StatusBadge(
          label: 'Declined',
          backgroundColor: AppColors.dangerLight,
          foregroundColor: AppColors.danger,
          icon: Icons.block_rounded,
        );
      case BorrowStatus.cancelled:
        return const StatusBadge(
          label: 'Cancelled',
          backgroundColor: AppColors.neutralLight,
          foregroundColor: AppColors.neutral,
          icon: Icons.close_rounded,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foregroundColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: foregroundColor,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
