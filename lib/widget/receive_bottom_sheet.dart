import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:lpg_station/widget/app_snack.dart';
import 'package:lpg_station/models/receive_cylinder_badge.dart';
import 'package:lpg_station/models/receive_model.dart';
import 'package:lpg_station/services/api_service.dart';
import 'package:lpg_station/theme/theme.dart';
import 'package:lpg_station/widget/night_ui.dart';
import 'package:lpg_station/widget/success_dialog.dart';

class ReceiveStockBottomSheet extends StatefulWidget {
  final Receive receive;
  final VoidCallback onSuccess;

  const ReceiveStockBottomSheet({
    super.key,
    required this.receive,
    required this.onSuccess,
  });

  @override
  State<ReceiveStockBottomSheet> createState() =>
      _ReceiveStockBottomSheetState();
}

class _ReceiveStockBottomSheetState extends State<ReceiveStockBottomSheet> {
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, bool> _hasError = {};
  bool _isSubmitting = false;

  bool get _hasAnyInput =>
      _controllers.values.any((c) => c.text.trim().isNotEmpty);

  bool _hasErrors() => _hasError.values.any((e) => e);

  @override
  void initState() {
    super.initState();
    for (final c in widget.receive.cylinders) {
      final controller = TextEditingController(text: '');
      controller.addListener(() => setState(() {}));
      _controllers[c.cylinderType] = controller;
      _hasError[c.cylinderType] = false;
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  int get _receivingNow => _controllers.values
      .map((c) => int.tryParse(c.text.trim()) ?? 0)
      .fold(0, (a, b) => a + b);

  void _fillAllLeft() {
    for (final c in widget.receive.cylinders) {
      if (c.undeliveredCount > 0) {
        _controllers[c.cylinderType]!.text = c.undeliveredCount.toString();
        _hasError[c.cylinderType] = false;
      }
    }
    setState(() {});
  }

  void _step(String key, int delta, int max) {
    final ctrl = _controllers[key]!;
    final v = ((int.tryParse(ctrl.text) ?? 0) + delta).clamp(0, 9999);
    ctrl.text = v == 0 ? '' : '$v';
    setState(() => _hasError[key] = v > max);
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.receive.cylinders.fold<int>(0, (a, c) => a + c.undeliveredCount);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        child: SheetFrame(
          title: 'Receive stock',
          subtitle: [
            if (widget.receive.truckNo.isNotEmpty) widget.receive.truckNo,
            widget.receive.invoiceNo,
            '$left still to receive',
          ].join(' · '),
          footer: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Receiving now', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    Text(
                      '$_receivingNow cylinders',
                      style: const TextStyle(color: AppColors.text, fontSize: 22, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _hasAnyInput && !_hasErrors() && !_isSubmitting ? _submit : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.onAccent,
                    disabledBackgroundColor: AppColors.accent.withValues(alpha: 0.45),
                    disabledForegroundColor: AppColors.onAccent.withValues(alpha: 0.7),
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: AppColors.onAccent, strokeWidth: 2),
                        )
                      : const Text('Confirm receipt', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                ),
              ),
            ],
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: GhostButton(
                  label: 'Fill in everything left',
                  foreground: AppColors.accentText,
                  height: 40,
                  onPressed: left > 0 ? _fillAllLeft : null,
                ),
              ),
              const SizedBox(height: 14),
              for (final c in widget.receive.cylinders) ...[
                _row(c),
                const SizedBox(height: 10),
              ],
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.raised, borderRadius: BorderRadius.circular(14)),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: AppColors.info, size: 18),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Part loads are added up. Receive what is on the ground now; the rest stays open.',
                        style: TextStyle(color: AppColors.textSoft, fontSize: 13, height: 1.45),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(CylinderBadge c) {
    final String key = c.cylinderType;
    final int leftHere = c.undeliveredCount;
    final bool locked = leftHere == 0;
    final bool error = _hasError[key] ?? false;

    return Opacity(
      opacity: locked ? 0.5 : 1,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: AppTheme.card(
          color: error ? AppColors.dangerBg : AppColors.background,
          borderColor: error ? AppColors.dangerBorder : AppColors.border,
          radius: 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(key, style: const TextStyle(color: AppColors.text, fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        locked ? 'All ${c.totalCount} in' : '${c.receivedCount} of ${c.totalCount} in · $leftHere left',
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: error ? AppColors.danger : AppColors.borderStrong,
                      width: error ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _stepBtn(Icons.remove, locked ? null : () => _step(key, -1, leftHere), 'Less'),
                      SizedBox(
                        width: 44,
                        child: TextField(
                          controller: _controllers[key],
                          enabled: !locked,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          cursorColor: AppColors.accent,
                          style: TextStyle(
                            color: error ? AppColors.dangerText : AppColors.text,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                          decoration: const InputDecoration(
                            hintText: '0',
                            hintStyle: TextStyle(color: AppColors.textMuted),
                            isDense: true,
                            border: InputBorder.none,
                          ),
                          onTap: () {
                            if (_controllers[key]!.text.isEmpty) {
                              _controllers[key]!.text = leftHere.toString();
                            }
                          },
                          onChanged: (val) {
                            final entered = int.tryParse(val) ?? 0;
                            setState(() => _hasError[key] = entered > leftHere);
                          },
                        ),
                      ),
                      _stepBtn(Icons.add, locked ? null : () => _step(key, 1, leftHere), 'More'),
                    ],
                  ),
                ),
              ],
            ),
            if (error) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.error_outline, size: 16, color: AppColors.dangerText),
                  const SizedBox(width: 6),
                  Text(
                    'Only $leftHere left on this load',
                    style: const TextStyle(color: AppColors.dangerText, fontSize: 13),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback? onTap, String label) {
    return Material(
      color: AppColors.raised,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 20, color: onTap == null ? AppColors.textMuted : AppColors.text, semanticLabel: label),
        ),
      ),
    );
  }

  // ✅ Build payload matching StationInventorySupplyModel exactly
  Map<String, dynamic> _buildPayload() {
    final supplyDetails = <Map<String, dynamic>>[];

    for (final c in widget.receive.cylinders) {
      final text = _controllers[c.cylinderType]?.text.trim() ?? '';
      if (text.isNotEmpty) {
        final qty = int.tryParse(text) ?? 0;
        if (qty > 0) {
          supplyDetails.add({
            'SaleDetailID': c.saleDetailId, // ✅ maps to SaleDetailID
            'LubId': c.cylinderId, // ✅ CylinderID becomes LubId
            'ReceiveQty': qty,
            'Price': c.price, // ✅ from sale detail
          });
        }
      }
    }

    return {
      'SupplyDate': DateTime.now().toUtc().toIso8601String(),
      'SaleID': widget.receive.saleID,
      'StationID': widget.receive.stationID,
      'AddedBy': 'user',
      'SupplyDetails': supplyDetails,
      // StationID and AddedBy injected by backend from auth token ✅
    };
  }

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);

    try {
      final payload = _buildPayload();

      log('STATUS: ${payload}');

      final result = await ApiService.receiveLpgSupply(payload);

      if (!mounted) return;

      if (result) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => const SuccessDialog(),
        );
        Navigator.pop(context);
        widget.onSuccess();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          appSnackBar(
            content: Text('Failed to receive stock. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        appSnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}
