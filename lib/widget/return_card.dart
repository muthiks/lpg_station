import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lpg_station/models/cylinder_return.dart';
import 'package:lpg_station/theme/theme.dart';
import 'package:lpg_station/widget/confirm_box.dart';
import 'package:lpg_station/widget/night_ui.dart';
import 'package:lpg_station/widget/progress_row.dart';

/// One customer return: number, status, customer, cylinders by size,
/// scanned / untagged counts and the actions this role may take.
/// Swiping still works (right = next status, left = delete) and the same
/// actions are on buttons.
class ReturnCard extends StatelessWidget {
  final CylinderReturn cylinderReturn;

  /// Tap to open in edit mode. null = tapping does nothing.
  final VoidCallback? onTap;

  /// Called after delete is confirmed. null = no delete.
  final VoidCallback? onDelete;

  /// Called after the next status is confirmed. null = no advance.
  final VoidCallback? onAdvanceStatus;

  /// Whether delete (swipe left / button) is offered.
  final bool canDelete;

  /// Whether advance (swipe right / button) is offered.
  final bool canAdvance;

  const ReturnCard({
    super.key,
    required this.cylinderReturn,
    required this.canDelete,
    required this.canAdvance,
    this.onTap,
    this.onDelete,
    this.onAdvanceStatus,
  });

  String get _advanceLabel {
    switch (cylinderReturn.nextStatus) {
      case 'Received':
        return 'Receive';
      case 'Approved':
        return 'Approve';
      default:
        return cylinderReturn.nextStatus ?? '';
    }
  }

  int get _totalTagged => cylinderReturn.cylinders.fold(0, (s, c) => s + c.taggedCount);
  int get _totalUntagged => cylinderReturn.cylinders.fold(0, (s, c) => s + c.untaggedCount);

  String _formatDate(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    if (day == today) return 'Today ${DateFormat('HH:mm').format(d)}';
    return DateFormat('EEE d MMM').format(d);
  }

  int get _daysOld {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day)
        .difference(DateTime(cylinderReturn.returnDate.year, cylinderReturn.returnDate.month, cylinderReturn.returnDate.day))
        .inDays;
  }

  @override
  Widget build(BuildContext context) {
    final advance = canAdvance && onAdvanceStatus != null;
    final delete = canDelete && onDelete != null;

    final DismissDirection direction;
    if (advance && delete) {
      direction = DismissDirection.horizontal;
    } else if (advance) {
      direction = DismissDirection.startToEnd;
    } else if (delete) {
      direction = DismissDirection.endToStart;
    } else {
      direction = DismissDirection.none;
    }

    return Dismissible(
      key: ValueKey('return_${cylinderReturn.returnId}'),
      direction: direction,
      confirmDismiss: (dir) async {
        if (dir == DismissDirection.startToEnd) {
          return await _confirmAdvance(context);
        } else {
          return await _confirmDelete(context);
        }
      },
      onDismissed: (dir) {
        if (dir == DismissDirection.startToEnd) {
          onAdvanceStatus?.call();
        } else {
          onDelete?.call();
        }
      },
      background: _swipeBg(
        color: AppColors.successBorder,
        icon: Icons.move_to_inbox,
        label: cylinderReturn.nextStatus ?? '',
        alignLeft: true,
      ),
      secondaryBackground: _swipeBg(
        color: AppColors.deleteButton,
        icon: Icons.delete_outline,
        label: 'Delete',
        alignLeft: false,
      ),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IdPill('RET-${cylinderReturn.returnId}'),
                    const SizedBox(width: 8),
                    if (cylinderReturn.status == 'New' && _daysOld >= 2)
                      StatusPill('$_daysOld days old')
                    else
                      SaleStatusPill(cylinderReturn.status),
                    const Spacer(),
                    Text(
                      _formatDate(cylinderReturn.returnDate),
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  cylinderReturn.customerName,
                  style: const TextStyle(color: AppColors.text, fontSize: 16, fontWeight: FontWeight.w700),
                ),
                if (cylinderReturn.stationName.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    cylinderReturn.stationName,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                ],
                if (cylinderReturn.cylinders.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: cylinderReturn.cylinders
                        .map(
                          (c) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: AppTheme.card(color: AppColors.raised, borderColor: AppColors.borderStrong, radius: 10),
                            child: Text(
                              '${c.lubName} × ${c.totalCount}',
                              style: const TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (_totalTagged > 0) ...[
                        const Icon(Icons.qr_code_scanner, size: 14, color: AppColors.success),
                        const SizedBox(width: 5),
                        Text('$_totalTagged scanned', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                        const SizedBox(width: 14),
                      ],
                      if (_totalUntagged > 0)
                        Text('$_totalUntagged untagged', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    ],
                  ),
                ],
                if (advance || delete || onTap != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (delete) ...[
                        SquareIconButton(
                          icon: Icons.delete_outline,
                          tooltip: 'Delete return',
                          color: AppColors.danger,
                          background: AppColors.dangerBg,
                          borderColor: AppColors.dangerBorder,
                          onTap: () async {
                            if (await _confirmDelete(context)) onDelete?.call();
                          },
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (onTap != null) ...[
                        Expanded(child: GhostButton(label: 'Edit', onPressed: onTap)),
                        const SizedBox(width: 8),
                      ],
                      if (advance)
                        Expanded(
                          child: AccentButton(
                            label: _advanceLabel,
                            onPressed: () async {
                              if (await _confirmAdvance(context)) onAdvanceStatus?.call();
                            },
                          ),
                        )
                      else
                        const Spacer(),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _swipeBg({required Color color, required IconData icon, required String label, required bool alignLeft}) {
    return Container(
      alignment: alignLeft ? Alignment.centerLeft : Alignment.centerRight,
      padding: EdgeInsets.only(left: alignLeft ? 20 : 0, right: alignLeft ? 0 : 20),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Future<bool> _confirmAdvance(BuildContext context) => showConfirmBox(
        context,
        title: 'Mark as ${cylinderReturn.nextStatus}?',
        message: 'RET-${cylinderReturn.returnId} · ${cylinderReturn.customerName} moves to ${cylinderReturn.nextStatus}.',
        confirmLabel: _advanceLabel,
        icon: Icons.move_to_inbox,
      );

  Future<bool> _confirmDelete(BuildContext context) => showConfirmBox(
        context,
        title: 'Delete return?',
        message: 'Delete the return for ${cylinderReturn.customerName}? This cannot be undone.',
        confirmLabel: 'Delete',
        destructive: true,
      );
}
