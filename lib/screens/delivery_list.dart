// lib/screens/delivery_list.dart

import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:lpg_station/widget/app_snack.dart';
import 'package:intl/intl.dart';
import 'package:lpg_station/models/sale_model.dart';
import 'package:lpg_station/services/api_service.dart';
import 'package:lpg_station/theme/theme.dart';
import 'package:lpg_station/widget/confirm_box.dart';
import 'package:lpg_station/widget/night_ui.dart';
import 'package:lpg_station/widget/dispatch_sheet.dart';

class DeliveryList extends StatefulWidget {
  const DeliveryList({super.key});

  @override
  State<DeliveryList> createState() => _DeliveryListState();
}

class _DeliveryListState extends State<DeliveryList> {
  bool _isLoadingSales = false;
  String? _errorMessage;
  List<SaleDto> _sales = [];

  final _currencyFormat = NumberFormat('#,##0', 'en_US');
  final _dateFormat = DateFormat('d/M/yyyy');

  @override
  void initState() {
    super.initState();
    _loadSales();
  }

  Future<void> _loadSales() async {
    setState(() {
      _isLoadingSales = true;
      _errorMessage = null;
    });
    try {
      // Dedicated driver endpoint — returns only Confirmed/Dispatched sales
      // assigned to the authenticated driver. Delivered sales are excluded server-side.
      final sales = await ApiService.getDriverDeliveries();
      setState(() {
        // Belt-and-suspenders: also drop anything already Delivered client-side
        _sales = sales.where((s) => s.status != 'Delivered').toList();
        _isLoadingSales = false;
      });
      for (final s in _sales) {
        log('Delivery ${s.invoiceNo} → ${s.saleDetails.length} items');
      }
    } catch (e) {
      setState(() {
        _isLoadingSales = false;
        _errorMessage = 'Failed to load deliveries: $e';
      });
    }
  }

  // ════════════════════════════ ACTIONS ════════════════════════════════

  Future<void> _confirmAdvanceStage(SaleDto sale) async {
    if (!sale.canAdvanceStage) return;

    final delivering = sale.nextStatus == 'Delivered';
    final ok = await showConfirmBox(
      context,
      title: delivering ? 'Mark as delivered?' : 'Dispatch this sale?',
      message: delivering
          ? '${sale.invoiceNo} · ${sale.customerName}. Collect KSh ${_currencyFormat.format(sale.total)}.'
          : '${sale.invoiceNo} · ${sale.customerName}. You will scan the cylinders next.',
      confirmLabel: delivering ? 'Delivered' : 'Dispatch',
      icon: _stageIcon(sale.nextStatus),
    );

    if (ok != true) return;

    // Confirmed → Dispatched: open dispatch sheet
    if (sale.nextStatus == 'Dispatched') {
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => DispatchSheet(
          sale: sale,
          onDispatched: () {
            _loadSales();
            _showSnack('Sale dispatched');
          },
        ),
      );
      return;
    }

    // Dispatched → Delivered
    try {
      await ApiService.updateSaleStatus(sale.lpgSaleID, sale.nextStatus);
      // Remove immediately from list — delivered sales don't belong here
      setState(() => _sales.removeWhere((s) => s.lpgSaleID == sale.lpgSaleID));
      _showSnack('${sale.invoiceNo} delivered');
    } catch (e) {
      _showSnack('Failed: $e', isError: true);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      appSnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  IconData _stageIcon(String status) {
    switch (status) {
      case 'Draft':
        return Icons.edit_note;
      case 'Confirmed':
        return Icons.check_circle_outline;
      case 'Dispatched':
        return Icons.local_shipping;
      case 'Delivered':
        return Icons.verified;
      default:
        return Icons.circle;
    }
  }

  // ════════════════════════════ BUILD ══════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final toLoad = _sales.where((s) => s.status == 'Confirmed').length;
    final onRoad = _sales.where((s) => s.status == 'Dispatched').length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScreenHeader(
          title: 'My deliveries',
          subtitle: _isLoadingSales
              ? 'Loading…'
              : '${_sales.length} open ${_sales.length == 1 ? 'delivery' : 'deliveries'}',
          actions: const [NotificationBell()],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Container(
            decoration: AppTheme.card(radius: 16),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _stat(_isLoadingSales ? '–' : '$toLoad', 'To load', AppColors.info, divider: true),
                  _stat(_isLoadingSales ? '–' : '$onRoad', 'On the road', AppColors.accentText),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(child: _buildContent()),
      ],
    );
  }

  Widget _stat(String value, String label, Color color, {bool divider = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: divider ? const Border(right: BorderSide(color: AppColors.border)) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w700)),
            Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoadingSales && _sales.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: AppColors.accent));
    }

    if (_errorMessage != null) {
      return EmptyState(
        icon: Icons.cloud_off,
        title: 'Could not load deliveries',
        message: _errorMessage,
        action: AccentButton(label: 'Try again', onPressed: _loadSales),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSales,
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      child: _sales.isEmpty
          ? ListView(
              children: const [
                SizedBox(height: 60),
                EmptyState(
                  icon: Icons.local_shipping_outlined,
                  title: 'No deliveries assigned',
                  message: 'Pull down to check again.',
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: _sales.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _DeliveryCard(
                sale: _sales[i],
                currencyFormat: _currencyFormat,
                onAdvance: () => _confirmAdvanceStage(_sales[i]),
              ),
            ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
//  Delivery card (read-only details + swipe slider to advance)
// ══════════════════════════════════════════════════════════════════════════

class _DeliveryCard extends StatelessWidget {
  final SaleDto sale;
  final NumberFormat currencyFormat;
  final Future<void> Function() onAdvance;

  const _DeliveryCard({
    required this.sale,
    required this.currencyFormat,
    required this.onAdvance,
  });

  @override
  Widget build(BuildContext context) {
    final details = sale.saleDetails;
    final time = sale.dateDispatched ?? sale.saleDate;
    final dispatched = sale.status == 'Dispatched';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SaleStatusPill(sale.status),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${sale.invoiceNo} · ${DateFormat('HH:mm').format(time)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ),
              if (!dispatched)
                Text(
                  currencyFormat.format(sale.total),
                  style: const TextStyle(color: AppColors.text, fontSize: 15, fontWeight: FontWeight.w700),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            sale.customerName,
            style: const TextStyle(color: AppColors.text, fontSize: 17, fontWeight: FontWeight.w700),
          ),
          if (sale.customerPhone != null && sale.customerPhone!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(Icons.phone_outlined, size: 14, color: AppColors.success),
                const SizedBox(width: 6),
                SelectableText(
                  sale.customerPhone!,
                  style: const TextStyle(color: AppColors.textSoft, fontSize: 13),
                ),
              ],
            ),
          ],
          if (details.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  for (final d in details)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${d.lubName}${d.cylStatus.isNotEmpty && d.cylStatus != 'N/A' ? ' ${d.cylStatus}' : ''} × ${d.quantity}',
                              style: const TextStyle(color: AppColors.textSoft, fontSize: 13),
                            ),
                          ),
                          Text(
                            currencyFormat.format(d.amount),
                            style: const TextStyle(color: AppColors.text, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Divider(height: 1, color: AppColors.border),
                  ),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Collect',
                          style: TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        'KSh ${currencyFormat.format(sale.total)}',
                        style: const TextStyle(color: AppColors.accentText, fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          if (sale.canAdvanceStage) ...[
            const SizedBox(height: 12),
            dispatched
                ? SwipeToConfirm(label: 'Swipe to mark delivered', onConfirmed: onAdvance)
                : SwipeToConfirm.accent(label: 'Swipe to dispatch', onConfirmed: onAdvance),
          ],
        ],
      ),
    );
  }
}
