import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_tools_core/share_tools_core.dart';
import 'package:share_tools_ui/share_tools_ui.dart';

import '../../state/auth_controller.dart';
import '../../state/requests_controller.dart';
import '../../state/tools_controller.dart';

class RequestsScreen extends StatelessWidget {
  const RequestsScreen({super.key});

  Future<void> _refreshAll(BuildContext context) async {
    final profile = context.read<AuthController>().profile;
    if (profile == null) return;
    await Future.wait([
      context.read<RequestsController>().loadAll(profile.id),
      context.read<ToolsController>().loadAll(profile),
    ]);
  }

  Future<void> _handleAction(
    BuildContext context, {
    required Future<bool> Function() action,
    required String successMessage,
  }) async {
    final ok = await action();
    if (!context.mounted) return;
    final reqCtrl = context.read<RequestsController>();
    if (ok) {
      final profile = context.read<AuthController>().profile;
      if (profile != null) {
        await context.read<ToolsController>().loadAll(profile);
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage)),
      );
    } else if (reqCtrl.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(reqCtrl.error!),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _confirmReturn(
    BuildContext context,
    BorrowRequest request,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm tool received?'),
        content: Text(
          'Only confirm once "${request.toolTitle ?? 'this tool'}" is back in your hands from ${request.borrowerName ?? 'your neighbor'}. It will become available to borrow again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Not yet'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.success),
            child: const Text('Yes, Received'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final profile = context.read<AuthController>().profile;
    if (profile == null) return;

    await _handleAction(
      context,
      action: () => context.read<RequestsController>().markReturned(
            userId: profile.id,
            requestId: request.id,
          ),
      successMessage: 'Tool marked as returned and available again!',
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthController>().profile;
    final reqCtrl = context.watch<RequestsController>();

    return DefaultTabController(
      length: 2,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: Text(
                'Borrow Activity',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: TabBar(
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                indicatorColor: AppColors.primary,
                indicatorWeight: 3,
                labelStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
                tabs: [
                  Tab(
                    text: reqCtrl.pendingIncomingCount > 0
                        ? 'Lending (${reqCtrl.pendingIncomingCount} new)'
                        : 'Lending',
                  ),
                  const Tab(text: 'Borrowing'),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: TabBarView(
                children: [
                  _RequestsList(
                    requests: reqCtrl.incoming,
                    isOwnerView: true,
                    loading: reqCtrl.loading,
                    busyRequestId: reqCtrl.busyRequestId,
                    emptyTitle: 'No lending requests yet',
                    emptySubtitle:
                        'When neighbors ask to borrow your tools, you can approve, decline, and confirm returns here.',
                    onRefresh: () => _refreshAll(context),
                    onApprove: (req) {
                      if (profile == null) return;
                      _handleAction(
                        context,
                        action: () => reqCtrl.approve(
                          userId: profile.id,
                          requestId: req.id,
                        ),
                        successMessage:
                            'Request approved! Tool is marked as borrowed.',
                      );
                    },
                    onDecline: (req) {
                      if (profile == null) return;
                      _handleAction(
                        context,
                        action: () => reqCtrl.decline(
                          userId: profile.id,
                          requestId: req.id,
                        ),
                        successMessage: 'Request declined.',
                      );
                    },
                    onMarkReturned: (req) => _confirmReturn(context, req),
                  ),
                  _RequestsList(
                    requests: reqCtrl.outgoing,
                    isOwnerView: false,
                    loading: reqCtrl.loading,
                    busyRequestId: reqCtrl.busyRequestId,
                    emptyTitle: 'Nothing borrowed yet',
                    emptySubtitle:
                        'Browse your neighborhood tool shed to request a tool for your next project.',
                    onRefresh: () => _refreshAll(context),
                    onCancel: (req) {
                      if (profile == null) return;
                      _handleAction(
                        context,
                        action: () => reqCtrl.cancel(
                          userId: profile.id,
                          requestId: req.id,
                        ),
                        successMessage: 'Borrow request cancelled.',
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RequestsList extends StatelessWidget {
  const _RequestsList({
    required this.requests,
    required this.isOwnerView,
    required this.loading,
    required this.busyRequestId,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.onRefresh,
    this.onApprove,
    this.onDecline,
    this.onMarkReturned,
    this.onCancel,
  });

  final List<BorrowRequest> requests;
  final bool isOwnerView;
  final bool loading;
  final String? busyRequestId;
  final String emptyTitle;
  final String emptySubtitle;
  final Future<void> Function() onRefresh;
  final void Function(BorrowRequest)? onApprove;
  final void Function(BorrowRequest)? onDecline;
  final void Function(BorrowRequest)? onMarkReturned;
  final void Function(BorrowRequest)? onCancel;

  @override
  Widget build(BuildContext context) {
    if (loading && requests.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: requests.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                EmptyStateView(
                  icon: isOwnerView
                      ? Icons.inbox_outlined
                      : Icons.handshake_outlined,
                  title: emptyTitle,
                  subtitle: emptySubtitle,
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 100),
              itemCount: requests.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final req = requests[index];
                return RequestCard(
                  request: req,
                  isOwnerView: isOwnerView,
                  isBusy: busyRequestId == req.id,
                  onApprove: onApprove == null ? null : () => onApprove!(req),
                  onDecline: onDecline == null ? null : () => onDecline!(req),
                  onMarkReturned:
                      onMarkReturned == null ? null : () => onMarkReturned!(req),
                  onCancel: onCancel == null ? null : () => onCancel!(req),
                );
              },
            ),
    );
  }
}
