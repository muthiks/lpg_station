import 'package:flutter/material.dart';
import 'package:lpg_station/theme/theme.dart';

/// One cylinder type on a delivery or a load: "13 kg   12 of 20 done" with a bar.
class ProgressRow extends StatelessWidget {
  final String label;
  final String detail;
  final int done;
  final int total;
  final Color doneColor;
  final Color trackColor;

  const ProgressRow({
    super.key,
    required this.label,
    required this.detail,
    required this.done,
    required this.total,
    this.doneColor = AppColors.success,
    this.trackColor = AppColors.border,
  });

  @override
  Widget build(BuildContext context) {
    final f = total <= 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            Flexible(
              child: Text(
                detail,
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: f,
            minHeight: 8,
            backgroundColor: trackColor,
            valueColor: AlwaysStoppedAnimation<Color>(doneColor),
          ),
        ),
      ],
    );
  }
}

/// Small status pill ("13 left", "Not started").
class StatusPill extends StatelessWidget {
  final String text;
  final bool warn;
  const StatusPill(this.text, {super.key, this.warn = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: warn ? AppColors.badgeBg : AppColors.raised,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: warn ? AppColors.warnText : AppColors.textSoft,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
