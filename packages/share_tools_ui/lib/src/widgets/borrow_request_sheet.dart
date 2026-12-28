import 'package:flutter/material.dart';

import 'package:share_tools_core/share_tools_core.dart';

import '../theme/app_theme.dart';

class BorrowRequestResult {
  const BorrowRequestResult({required this.days, this.note});

  final int days;
  final String? note;
}

class BorrowRequestSheet extends StatefulWidget {
  const BorrowRequestSheet({super.key, required this.tool});

  final ToolItem tool;

  static Future<BorrowRequestResult?> show(
    BuildContext context, {
    required ToolItem tool,
  }) {
    return showModalBottomSheet<BorrowRequestResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BorrowRequestSheet(tool: tool),
    );
  }

  @override
  State<BorrowRequestSheet> createState() => _BorrowRequestSheetState();
}

class _BorrowRequestSheetState extends State<BorrowRequestSheet> {
  late int _days;
  final TextEditingController _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _days = widget.tool.maxBorrowDays >= 3 ? 3 : widget.tool.maxBorrowDays;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final maxDays = widget.tool.maxBorrowDays;
    final estimatedReturn = DateTime.now().add(Duration(days: _days));
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final presetOptions = [1, 2, 3, 5, 7, 14, 30]
        .where((d) => d <= maxDays)
        .toList();
    if (!presetOptions.contains(maxDays)) {
      presetOptions.add(maxDays);
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Borrow ${widget.tool.title}',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Owner allows up to $maxDays day${maxDays == 1 ? '' : 's'} per loan.',
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'How long do you need it?',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '$_days day${_days == 1 ? '' : 's'}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            if (maxDays > 1) ...[
              Slider(
                value: _days.toDouble(),
                min: 1,
                max: maxDays.toDouble(),
                divisions: maxDays - 1,
                activeColor: AppColors.primary,
                onChanged: (val) => setState(() => _days = val.round()),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: presetOptions.map((d) {
                  final selected = _days == d;
                  return ChoiceChip(
                    label: Text('${d}d'),
                    selected: selected,
                    onSelected: (_) => setState(() => _days = d),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.event_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Expected return: ${DateFormatters.shortDate(estimatedReturn)} (if approved today)',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _noteController,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Note to neighbor (optional)',
                hintText: 'e.g., Need it for a backyard shelf project. Can pick up after 5 PM.',
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop(
                  BorrowRequestResult(
                    days: _days,
                    note: _noteController.text.trim(),
                  ),
                );
              },
              icon: const Icon(Icons.send_rounded, size: 18),
              label: const Text('Send Borrow Request'),
            ),
          ],
        ),
      ),
    );
  }
}
