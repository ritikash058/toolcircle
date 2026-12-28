import 'package:flutter/material.dart';

import 'package:share_tools_core/share_tools_core.dart';

import '../theme/app_theme.dart';
import 'status_badge.dart';
import 'tool_image.dart';

class RequestCard extends StatelessWidget {
  const RequestCard({
    super.key,
    required this.request,
    required this.isOwnerView,
    required this.isBusy,
    this.onApprove,
    this.onDecline,
    this.onMarkReturned,
    this.onCancel,
  });

  final BorrowRequest request;
  final bool isOwnerView;
  final bool isBusy;
  final VoidCallback? onApprove;
  final VoidCallback? onDecline;
  final VoidCallback? onMarkReturned;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final otherPersonName = isOwnerView
        ? (request.borrowerName ?? 'Neighbor')
        : (request.ownerName ?? 'Owner');
    final otherContact = isOwnerView
        ? request.borrowerContactNote
        : request.ownerContactNote;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ToolImage(
                  imageUrl: request.toolImageUrl,
                  height: 68,
                  width: 68,
                  borderRadius: BorderRadius.circular(12),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              request.toolTitle ?? 'Tool',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge.borrowStatus(
                            request.status,
                            isOverdue: request.isOverdue,
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        isOwnerView
                            ? 'Requested by $otherPersonName'
                            : 'Owner: $otherPersonName',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${request.requestedDays} day${request.requestedDays == 1 ? '' : 's'} loan • Sent ${DateFormatters.monthDay(request.createdAt)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (request.dueDate != null &&
                request.status == BorrowStatus.approved) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: request.isOverdue
                      ? AppColors.dangerLight
                      : AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      request.isOverdue
                          ? Icons.warning_amber_rounded
                          : Icons.event_available_rounded,
                      size: 16,
                      color: request.isOverdue
                          ? AppColors.danger
                          : AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${DateFormatters.relativeDue(request.dueDate!)} (${DateFormatters.shortDate(request.dueDate!)})',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: request.isOverdue
                              ? AppColors.danger
                              : AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (request.status == BorrowStatus.returned &&
                request.returnedAt != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.verified_outlined,
                    size: 15,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Confirmed returned on ${DateFormatters.shortDate(request.returnedAt!)}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            ],
            if (request.note != null && request.note!.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '"${request.note!.trim()}"',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontStyle: FontStyle.italic,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
            if (request.status == BorrowStatus.approved &&
                otherContact != null &&
                otherContact.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.contact_phone_outlined,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Pickup note: ${otherContact.trim()}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (isOwnerView && request.status == BorrowStatus.pending) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isBusy ? null : onDecline,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: const BorderSide(color: AppColors.danger),
                      ),
                      child: const Text('Decline'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: isBusy ? null : onApprove,
                      child: isBusy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Approve'),
                    ),
                  ),
                ],
              ),
            ] else if (isOwnerView &&
                request.status == BorrowStatus.approved) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isBusy ? null : onMarkReturned,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.success,
                  ),
                  icon: isBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.task_alt_rounded, size: 18),
                  label: const Text('Mark Returned / Received'),
                ),
              ),
            ] else if (!isOwnerView &&
                request.status == BorrowStatus.pending) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: isBusy ? null : onCancel,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                  child: Text(isBusy ? 'Cancelling...' : 'Cancel Request'),
                ),
              ),
            ] else if (!isOwnerView &&
                request.status == BorrowStatus.approved) ...[
              const SizedBox(height: 10),
              const Text(
                'Return the tool directly to your neighbor. Once received, they will confirm it here.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
