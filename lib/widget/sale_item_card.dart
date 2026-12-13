import 'package:flutter/material.dart';
import 'package:lpg_station/models/sale_item.dart';
import 'package:lpg_station/theme/theme.dart';

class SaleItemCard extends StatelessWidget {
  final SaleItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final Function(String) onBarcodeDeleted;
  final String Function(num) formatCurrency;
  final bool hideActions;

  const SaleItemCard({
    super.key,
    required this.item,
    required this.onEdit,
    required this.onDelete,
    required this.onBarcodeDeleted,
    required this.formatCurrency,
    this.hideActions = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool isAccessoryOnly = item.cylinderTypeName == 'Accessory Only';

    final String badge = isAccessoryOnly ? '' : item.cylinderTypeName;
    final String title = isAccessoryOnly
        ? '${item.accessoryName ?? 'Accessory'} × ${item.accessoryQuantity}'
        : item.isTagged
        ? '${item.cylinderStatus} × ${item.taggedBarcodes.length} scanned'
        : '${item.cylinderStatus} × ${item.quantity}';
    final String subtitle = isAccessoryOnly
        ? '${formatCurrency(item.accessoryPrice ?? 0)} each'
        : [
            '${formatCurrency(item.price)} each',
            if (item.hasAccessories && item.accessoryName != null)
              '${item.accessoryName} × ${item.accessoryQuantity}',
          ].join(' · ');

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: AppTheme.card(radius: 16),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.raised,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: isAccessoryOnly
                      ? const Icon(Icons.build_circle_outlined, color: AppColors.info, size: 22)
                      : Text(
                          badge,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.info, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppColors.text, fontSize: 15, fontWeight: FontWeight.w600),
                            ),
                          ),
                          if (item.isTagged) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.successBg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Tagged',
                                style: TextStyle(color: AppColors.successText, fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatCurrency(item.totalAmount),
                  style: const TextStyle(color: AppColors.text, fontSize: 15, fontWeight: FontWeight.w700),
                ),
                if (!hideActions) ...[
                  IconButton(
                    tooltip: 'Edit item',
                    icon: const Icon(Icons.edit_outlined, color: AppColors.textSoft),
                    onPressed: onEdit,
                  ),
                  IconButton(
                    tooltip: 'Remove item',
                    icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                    onPressed: onDelete,
                  ),
                ] else
                  const SizedBox(width: 6),
              ],
            ),
          ),

          // Scanned barcodes for tagged items
          if (item.isTagged && item.taggedBarcodes.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: item.taggedBarcodes.map((barcode) {
                  return Container(
                    padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          barcode,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.text,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => onBarcodeDeleted(barcode),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.close, size: 14, color: AppColors.textMuted),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}
