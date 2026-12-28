import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_tools_core/share_tools_core.dart';
import 'package:share_tools_ui/share_tools_ui.dart';

import '../../state/auth_controller.dart';
import '../../state/requests_controller.dart';
import '../../state/tools_controller.dart';
import 'add_edit_tool_screen.dart';

class ToolDetailScreen extends StatelessWidget {
  const ToolDetailScreen({super.key, required this.toolId});

  final String toolId;

  Future<void> _requestBorrow(BuildContext context, ToolItem tool) async {
    final profile = context.read<AuthController>().profile;
    if (profile == null) return;

    final result = await BorrowRequestSheet.show(context, tool: tool);
    if (result == null || !context.mounted) return;

    final reqCtrl = context.read<RequestsController>();
    final ok = await reqCtrl.requestToBorrow(
      userId: profile.id,
      toolId: tool.id,
      requestedDays: result.days,
      note: result.note,
    );

    if (!context.mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Request sent to ${tool.ownerName ?? 'your neighbor'}!',
          ),
        ),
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

  Future<void> _deleteTool(BuildContext context, ToolItem tool) async {
    if (!tool.isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Mark this tool as returned before removing the listing.',
          ),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove tool listing?'),
        content: Text(
          '"${tool.title}" will be permanently removed from your neighborhood shed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final toolsCtrl = context.read<ToolsController>();
    final ok = await toolsCtrl.deleteTool(tool);
    if (!context.mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tool removed.')),
      );
      Navigator.of(context).pop();
    } else if (toolsCtrl.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(toolsCtrl.error!),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthController>().profile;
    final toolsCtrl = context.watch<ToolsController>();
    final reqCtrl = context.watch<RequestsController>();

    final tool = toolsCtrl.findById(toolId);
    if (tool == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This tool is no longer available.')),
      );
    }

    final isOwner = tool.ownerId == profile?.id;
    final existingReq = reqCtrl.activeRequestForTool(tool.id);

    BorrowRequest? activeOwnerLoan;
    if (isOwner) {
      for (final req in reqCtrl.incoming) {
        if (req.toolId == tool.id && req.status == BorrowStatus.approved) {
          activeOwnerLoan = req;
          break;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tool Details'),
        actions: [
          if (isOwner) ...[
            IconButton(
              tooltip: 'Edit tool',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AddEditToolScreen(existingTool: tool),
                  ),
                );
              },
            ),
            IconButton(
              tooltip: 'Delete tool',
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.danger),
              onPressed: () => _deleteTool(context, tool),
            ),
          ],
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Hero(
              tag: 'tool-image-${tool.id}',
              child: ToolImage(imageUrl: tool.imageUrl, height: 270),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StatusBadge.availability(tool.isAvailable),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.neutralLight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          tool.category,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tool.title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _infoTile(
                          icon: Icons.verified_outlined,
                          label: 'Condition',
                          value: tool.condition,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _infoTile(
                          icon: Icons.schedule_outlined,
                          label: 'Max Loan',
                          value:
                              '${tool.maxBorrowDays} day${tool.maxBorrowDays == 1 ? '' : 's'}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _infoTile(
                    icon: Icons.location_on_outlined,
                    label: 'Neighborhood',
                    value: tool.neighborhood,
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'About this tool',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tool.description,
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.55,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: AppColors.primaryLight,
                            foregroundColor: AppColors.primary,
                            child: Text(
                              _initials(tool.ownerName ?? 'Neighbor'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isOwner
                                      ? 'You own this tool'
                                      : (tool.ownerName ?? 'Neighbor'),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Listed ${DateFormatters.shortDate(tool.createdAt)}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                if (tool.ownerContactNote != null &&
                                    tool.ownerContactNote!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    tool.ownerContactNote!.trim(),
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (activeOwnerLoan != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.warningLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Currently borrowed by ${activeOwnerLoan.borrowerName ?? 'a neighbor'}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.warning,
                            ),
                          ),
                          if (activeOwnerLoan.dueDate != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              DateFormatters.relativeDue(
                                  activeOwnerLoan.dueDate!),
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomSheet: _buildBottomBar(
        context,
        tool: tool,
        isOwner: isOwner,
        existingReq: existingReq,
        activeOwnerLoan: activeOwnerLoan,
        submitting: reqCtrl.submittingBorrow,
        busyRequestId: reqCtrl.busyRequestId,
      ),
    );
  }

  Widget _buildBottomBar(
    BuildContext context, {
    required ToolItem tool,
    required bool isOwner,
    required BorrowRequest? existingReq,
    required BorrowRequest? activeOwnerLoan,
    required bool submitting,
    required String? busyRequestId,
  }) {
    Widget content;

    if (isOwner && activeOwnerLoan != null) {
      final isBusy = busyRequestId == activeOwnerLoan.id;
      content = ElevatedButton.icon(
        style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
        onPressed: isBusy
            ? null
            : () async {
                final profile = context.read<AuthController>().profile;
                if (profile == null) return;
                final ok = await context.read<RequestsController>().markReturned(
                      userId: profile.id,
                      requestId: activeOwnerLoan.id,
                    );
                if (!context.mounted) return;
                if (ok) {
                  await context.read<ToolsController>().loadAll(profile);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Marked returned and available again!'),
                    ),
                  );
                }
              },
        icon: const Icon(Icons.task_alt_rounded),
        label: Text(isBusy ? 'Updating...' : 'Mark Returned / Received'),
      );
    } else if (isOwner) {
      content = OutlinedButton.icon(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => AddEditToolScreen(existingTool: tool),
            ),
          );
        },
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Edit Listing'),
      );
    } else if (existingReq != null) {
      content = Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: existingReq.status == BorrowStatus.approved
              ? AppColors.primaryLight
              : AppColors.warningLight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(
              existingReq.status == BorrowStatus.approved
                  ? Icons.handshake_outlined
                  : Icons.hourglass_top_rounded,
              color: existingReq.status == BorrowStatus.approved
                  ? AppColors.primary
                  : AppColors.warning,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                existingReq.status == BorrowStatus.approved
                    ? 'You are borrowing this tool${existingReq.dueDate != null ? ' • ${DateFormatters.relativeDue(existingReq.dueDate!)}' : ''}'
                    : 'Request pending owner approval (${existingReq.requestedDays}d)',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: existingReq.status == BorrowStatus.approved
                      ? AppColors.primaryDark
                      : AppColors.warning,
                ),
              ),
            ),
          ],
        ),
      );
    } else if (!tool.isAvailable) {
      content = ElevatedButton(
        onPressed: null,
        child: const Text('Currently Borrowed by a Neighbor'),
      );
    } else {
      content = ElevatedButton.icon(
        onPressed: submitting ? null : () => _requestBorrow(context, tool),
        icon: submitting
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.handshake_outlined),
        label: Text(submitting ? 'Sending...' : 'Request to Borrow'),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(top: false, child: content),
    );
  }

  Widget _infoTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'N';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}
