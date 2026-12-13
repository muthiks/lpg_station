import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lpg_station/models/receive_model.dart';
import 'package:lpg_station/theme/theme.dart';
import 'package:lpg_station/widget/night_ui.dart';
import 'package:lpg_station/widget/progress_row.dart';

/// One load from the depot: truck, delivery note, a progress bar per
/// cylinder type (received of total) and a "Receive load" button.
class ReceiveCard extends StatelessWidget {
  final Receive delivery;
  final VoidCallback? onTap;
  const ReceiveCard({super.key, required this.delivery, this.onTap});

  @override
  Widget build(BuildContext context) {
    final total = delivery.cylinders.fold<int>(0, (a, c) => a + c.totalCount);
    final left = delivery.cylinders.fold<int>(0, (a, c) => a + c.undeliveredCount);
    final partly = left > 0 && left < total;

    return Material(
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
                  if (delivery.truckNo.isNotEmpty) ...[
                    IdPill(delivery.truckNo),
                    const SizedBox(width: 8),
                  ],
                  if (partly)
                    StatusPill('$left left')
                  else
                    Expanded(
                      child: Text(
                        delivery.user,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                      ),
                    ),
                  if (partly) const Spacer(),
                  const SizedBox(width: 8),
                  Text(
                    '$total',
                    style: const TextStyle(
                      color: AppColors.accentText,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${delivery.invoiceNo} · ${delivery.customer}',
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                [
                  DateFormat('EEE d MMM yyyy').format(delivery.saleDate),
                  if (partly && delivery.user.isNotEmpty) delivery.user,
                ].join(' · '),
                style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < delivery.cylinders.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                ProgressRow(
                  label: delivery.cylinders[i].cylinderType,
                  detail: delivery.cylinders[i].isFullyReceived
                      ? '${delivery.cylinders[i].totalCount} of ${delivery.cylinders[i].totalCount} · done'
                      : '${delivery.cylinders[i].receivedCount} of ${delivery.cylinders[i].totalCount}',
                  done: delivery.cylinders[i].receivedCount,
                  total: delivery.cylinders[i].totalCount,
                  trackColor: delivery.cylinders[i].receivedCount == 0
                      ? AppColors.badgeBg
                      : AppColors.border,
                ),
              ],
              const SizedBox(height: 14),
              AccentButton(
                label: partly ? 'Receive the rest' : 'Receive load',
                onPressed: onTap,
                height: 48,
                expand: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
