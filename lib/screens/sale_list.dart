// lib/screens/sale_list.dart

import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:lpg_station/widget/app_snack.dart';
import 'package:intl/intl.dart';
import 'package:lpg_station/models/sale_model.dart';
import 'package:lpg_station/services/api_service.dart';
import 'package:lpg_station/services/role_config.dart';
import 'package:lpg_station/theme/theme.dart';
import 'package:lpg_station/widget/confirm_box.dart';
import 'package:lpg_station/widget/night_ui.dart';
import 'package:lpg_station/widget/progress_row.dart';
import 'package:lpg_station/widget/dispatch_sheet.dart';

class SaleList extends StatefulWidget {
  final VoidCallback? onNavigateToAdd;
  final void Function(SaleDto sale)? onEditSale;
  final String userRole;

  const SaleList({
    super.key,
    this.onNavigateToAdd,
    this.onEditSale,
    required this.userRole,
  });

  @override
  State<SaleList> createState() => _SaleListState();
}

class _SaleListState extends State<SaleList> {
  bool _isLoadingStations = true;
  bool _isLoadingCustomers = false;
  bool _isLoadingSales = false;
  String? _errorMessage;

  List<StationDto> _stations = [];
  List<CustomerDto> _customers = [];
  List<SaleDto> _sales = [];

  StationDto? _selectedStation;
  CustomerDto? _selectedCustomer;
  String? _statusFilter; // null = all statuses

  static const List<String> _statuses = ['Draft', 'Confirmed', 'Dispatched', 'Delivered'];

  final _currencyFormat = NumberFormat('#,##0', 'en_US');
  final _dateFormat = DateFormat('d/M/yyyy');

  // ── Permission getters ────────────────────────────────────────────────
  // SuperAdmin counts as Admin everywhere (RoleConfig.isAdmin).
  bool get _isDriver => RoleConfig.isDriver(widget.userRole);
  bool get _isManager => RoleConfig.isUser(widget.userRole);
  bool get _isAdmin => RoleConfig.isAdmin(widget.userRole);
  bool get _isSuperOrAdmin => RoleConfig.isAdmin(widget.userRole);
  bool get _canManageSales => _isAdmin || _isManager;

  @override
  void initState() {
    super.initState();

    _loadStations();
  }

  Future<void> _loadStations() async {
    setState(() {
      _isLoadingStations = true;
      _errorMessage = null;
    });
    try {
      final stations = await ApiService.getUserStations();
      setState(() {
        _stations = stations;
        _isLoadingStations = false;
        if (_stations.length == 1) {
          _selectedStation = _stations.first;
          _loadCustomers(_selectedStation!.stationID);
        }
      });
      _loadSales(_selectedStation?.stationID);
    } catch (e) {
      setState(() {
        _isLoadingStations = false;
        _errorMessage = 'Failed to load stations: $e';
      });
    }
  }

  Future<void> _loadCustomers(int stationId) async {
    setState(() {
      _isLoadingCustomers = true;
      _selectedCustomer = null;
    });
    try {
      final customers = await ApiService.getCustomersByStation(stationId);
      setState(() {
        _customers = customers;
        _isLoadingCustomers = false;
      });
    } catch (e) {
      setState(() => _isLoadingCustomers = false);
      log('Error loading customers: $e');
    }
  }

  Future<void> _loadSales(int? stationId) async {
    setState(() {
      _isLoadingSales = true;
      _errorMessage = null;
    });
    try {
      final sales = await ApiService.getStationLpgSales(stationId: stationId);
      setState(() {
        _sales = sales;
        _isLoadingSales = false;
      });
      // for (final s in sales) {
      //   log('Sale ${s.invoiceNo} → ${s.saleDetails.length} items');
      // }
    } catch (e) {
      setState(() {
        _isLoadingSales = false;
        _errorMessage = 'Failed to load sales: $e';
      });
    }
  }

  /// Sales after the customer filter (status chips count from these).
  List<SaleDto> get _customerSales => _sales.where((s) {
    if (_selectedCustomer != null &&
        s.customerID != _selectedCustomer!.customerID) {
      return false;
    }
    return true;
  }).toList();

  List<SaleDto> get _filteredSales => _customerSales
      .where((s) => _statusFilter == null || s.status == _statusFilter)
      .toList();

  // ════════════════════════════ NAVIGATION ═════════════════════════════

  void _openEditSale(SaleDto sale) {
    if (!_canManageSales) {
      _showSnack('No permission to edit', isError: true);
      return;
    }
    if (widget.onEditSale != null) {
      widget.onEditSale!(sale);
    } else {
      _showSnack('Edit not configured', isError: true);
    }
  }

  // ════════════════════════════ ACTIONS ════════════════════════════════

  Future<void> _confirmDelete(SaleDto sale) async {
    // Driver cannot delete
    if (_isDriver) {
      _showSnack('Drivers cannot delete sales', isError: true);
      return;
    }

    // Manager can only delete Draft
    if (_isManager && sale.status != 'Draft') {
      _showSnack('Managers can only delete Draft sales', isError: true);
      return;
    }

    // Admin can delete Draft, Confirmed, or Delivered
    if (_isAdmin) {
      final allowedStatuses = ['Draft', 'Confirmed', 'Delivered'];
      if (!allowedStatuses.contains(sale.status)) {
        _showSnack(
          'Cannot delete sale in ${sale.status} status',
          isError: true,
        );
        return;
      }
    }

    final ok = await showConfirmBox(
      context,
      title: 'Delete sale?',
      message: 'Delete invoice ${sale.invoiceNo}? This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );

    if (ok == true) {
      try {
        await ApiService.deleteSale(sale.lpgSaleID);
        setState(
          () => _sales.removeWhere((s) => s.lpgSaleID == sale.lpgSaleID),
        );
        _showSnack('Sale deleted');
      } catch (e) {
        _showSnack('Failed: $e', isError: true);
      }
    }
  }

  Future<void> _confirmAdvanceStage(SaleDto sale) async {
    // ── Permission check ────────────────────────────────────────────────

    // Driver can ONLY:
    // - Dispatch (Confirmed → Dispatched)
    // - Deliver (Dispatched → Delivered)
    if (_isDriver) {
      if (sale.status == 'Draft') {
        _showSnack('Drivers cannot confirm sales', isError: true);
        return;
      }
      // Driver CAN dispatch and deliver - allow those to proceed
    }

    // Manager/Admin can do everything
    if (!_canManageSales && !_isDriver) {
      _showSnack('No permission to update status', isError: true);
      return;
    }

    if (!sale.canAdvanceStage) return;

    final ok = await showConfirmBox(
      context,
      title: sale.nextStatus == 'Delivered'
          ? 'Mark as delivered?'
          : 'Move to ${sale.nextStatus}?',
      message: sale.nextStatus == 'Delivered'
          ? '${sale.invoiceNo} · ${sale.customerName}. Collect KSh ${_currencyFormat.format(sale.total)}.'
          : 'Update ${sale.invoiceNo} from ${sale.status} to ${sale.nextStatus}.',
      confirmLabel: sale.nextStatus == 'Delivered' ? 'Delivered' : sale.nextStatus,
      icon: _stageIcon(sale.nextStatus),
    );

    if (ok != true) return;

    // Dispatched → open the dispatch sheet for scanning/tagging
    if (sale.nextStatus == 'Dispatched') {
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => DispatchSheet(
          sale: sale,
          onDispatched: () {
            _loadSales(_selectedStation?.stationID);
            _showSnack('Sale dispatched');
          },
        ),
      );
      return;
    }

    // All other statuses (Confirmed, Delivered) — straight API call
    try {
      await ApiService.updateSaleStatus(sale.lpgSaleID, sale.nextStatus);
      await _loadSales(_selectedStation?.stationID);
      _showSnack('Moved to ${sale.nextStatus}');
    } catch (e) {
      _showSnack('Failed: $e', isError: true);
    }
  }

  Future<void> _revertDispatch(SaleDto sale) async {
    if (!_isAdmin) {
      _showSnack('Only Admin can revert dispatch', isError: true);
      return;
    }

    if (sale.status != 'Dispatched') {
      _showSnack('Can only revert Dispatched sales', isError: true);
      return;
    }

    final ok = await showConfirmBox(
      context,
      title: 'Revert dispatch?',
      message:
          'This moves ${sale.invoiceNo} back to Confirmed and returns all tagged cylinders to the store.',
      confirmLabel: 'Revert',
      icon: Icons.undo,
    );

    if (ok == true) {
      try {
        await ApiService.revertDispatch(sale.lpgSaleID);
        await _loadSales(_selectedStation?.stationID);
        _showSnack('Dispatch reverted successfully');
      } catch (e) {
        _showSnack('Failed: $e', isError: true);
      }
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

  Color _stageColor(String status) {
    switch (status) {
      case 'Draft':
        return AppColors.raised;
      case 'Confirmed':
        return const Color(0xFF1E4A6B);
      case 'Dispatched':
        return const Color(0xFF8A3A12);
      case 'Delivered':
        return AppColors.successBorder;
      default:
        return AppColors.raised;
    }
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

  // ════════════════════════════ STATION SELECTOR ═══════════════════════

  void _showStationSelector() {
    final ctrl = TextEditingController();
    List<StationDto> filtered = _stations;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) {
          return _bottomSheet(
            height: 0.65,
            child: Column(
              children: [
                _sheetHeader('Select Station', Icons.warehouse, ctx),
                _searchField(ctrl, 'Search stations...', (q) {
                  setModal(() {
                    filtered = q.isEmpty
                        ? _stations
                        : _stations
                              .where(
                                (s) => s.stationName.toLowerCase().contains(
                                  q.toLowerCase(),
                                ),
                              )
                              .toList();
                  });
                }),
                _sheetOptionTile(
                  label: 'All Stations',
                  icon: Icons.all_inclusive,
                  isSelected: _selectedStation == null,
                  onTap: () {
                    setState(() {
                      _selectedStation = null;
                      _selectedCustomer = null;
                      _customers = [];
                    });
                    _loadSales(null);
                    Navigator.pop(ctx);
                  },
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final s = filtered[i];
                      final sel = _selectedStation?.stationID == s.stationID;
                      return _sheetItemTile(
                        label: s.stationName,
                        icon: Icons.warehouse,
                        isSelected: sel,
                        onTap: () {
                          setState(() {
                            _selectedStation = s;
                            _selectedCustomer = null;
                          });
                          _loadCustomers(s.stationID);
                          _loadSales(s.stationID);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ════════════════════════════ CUSTOMER SELECTOR ══════════════════════

  void _showCustomerSelector() {
    if (_selectedStation == null) {
      _showSnack('Select a station first', isError: true);
      return;
    }
    if (_customers.isEmpty) {
      _showSnack('No customers for this station', isError: true);
      return;
    }
    final ctrl = TextEditingController();
    List<CustomerDto> filtered = _customers;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) {
          return _bottomSheet(
            height: 0.7,
            child: Column(
              children: [
                _sheetHeader('Filter by Customer', Icons.person, ctx),
                _searchField(ctrl, 'Search customers...', (q) {
                  setModal(() {
                    filtered = q.isEmpty
                        ? _customers
                        : _customers
                              .where(
                                (c) => c.customerName.toLowerCase().contains(
                                  q.toLowerCase(),
                                ),
                              )
                              .toList();
                  });
                }),
                _sheetOptionTile(
                  label: 'All Customers',
                  icon: Icons.people_outline,
                  isSelected: _selectedCustomer == null,
                  onTap: () {
                    setState(() => _selectedCustomer = null);
                    Navigator.pop(ctx);
                  },
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final c = filtered[i];
                      final sel = _selectedCustomer?.customerID == c.customerID;
                      return _sheetItemTile(
                        label: c.customerName,
                        icon: Icons.person_outline,
                        isSelected: sel,
                        subtitle: c.customerPhone,
                        trailing: c.hasBalance
                            ? 'Bal: ${_currencyFormat.format(c.balance)}'
                            : null,
                        onTap: () {
                          setState(() => _selectedCustomer = c);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ════════════════════════════ BUILD ══════════════════════════════════

  @override
  Widget build(BuildContext context) {
    if (_isLoadingStations) {
      return Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }
    return Column(
      children: [
        _buildFilterBar(),
        Expanded(child: _buildSalesContent()),
      ],
    );
  }

  Widget _buildFilterBar() {
    final base = _customerSales;
    int count(String? st) => st == null ? base.length : base.where((x) => x.status == st).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Title + New (hidden for drivers) ─────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                const Expanded(child: Text('Sales', style: AppTheme.screenTitle)),
                if (!_isDriver)
                  AccentButton(label: 'New', icon: Icons.add, onPressed: widget.onNavigateToAdd),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ── Station + customer pickers ────────────────────────────────
          Row(
            children: [
              Expanded(
                child: PickerButton(
                  icon: Icons.location_on_outlined,
                  iconColor: AppColors.accentText,
                  label: _selectedStation?.stationName ??
                      (_stations.length > 1 ? 'All stations' : 'Select station'),
                  showChevron: _stations.length > 1,
                  onTap: _stations.length > 1 ? _showStationSelector : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PickerButton(
                  icon: Icons.person_outline,
                  label: _isLoadingCustomers
                      ? 'Loading…'
                      : (_selectedCustomer?.customerName ?? 'All customers'),
                  onTap: _selectedStation == null || _isLoadingCustomers
                      ? null
                      : _showCustomerSelector,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ── Status chips ──────────────────────────────────────────────
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                FilterChipButton(
                  label: 'All ${count(null)}',
                  selected: _statusFilter == null,
                  onTap: () => setState(() => _statusFilter = null),
                ),
                for (final st in _statuses) ...[
                  const SizedBox(width: 6),
                  FilterChipButton(
                    label: '$st ${count(st)}',
                    selected: _statusFilter == st,
                    onTap: () => setState(() => _statusFilter = st),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSalesContent() {
    if (_isLoadingSales) {
      return const Center(child: CircularProgressIndicator(color: AppColors.accent));
    }
    if (_errorMessage != null) {
      return EmptyState(
        icon: Icons.cloud_off,
        title: 'Could not load sales',
        message: _errorMessage,
        action: AccentButton(
          label: 'Try again',
          onPressed: () => _loadSales(_selectedStation?.stationID),
        ),
      );
    }
    final sales = _filteredSales;
    return RefreshIndicator(
      onRefresh: () => _loadSales(_selectedStation?.stationID),
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      child: sales.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 60),
                EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: _statusFilter == null ? 'No sales yet' : 'No $_statusFilter sales',
                  message: _isDriver ? null : 'Tap New to record a sale.',
                ),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: sales.length,
              itemBuilder: (_, i) => _buildSwipeableCard(sales[i]),
            ),
    );
  }

  Widget _buildSwipeableCard(SaleDto sale) {
    // ── RIGHT SWIPE: Advance stage ────────────────────────────────────────
    // Driver: Can swipe right ONLY for Confirmed (→ Dispatched) or Dispatched (→ Delivered)
    // Manager/Admin: Can swipe right if canAdvanceStage
    final canRight = _isDriver
        ? (sale.status == 'Confirmed' || sale.status == 'Dispatched')
        : (_canManageSales && sale.canAdvanceStage);

    // ── LEFT SWIPE: Delete ────────────────────────────────────────────────
    // Driver: CANNOT delete
    // Manager: Can delete Draft only
    // Admin: Can delete Draft, Confirmed, or Delivered
    final canLeft = _isDriver
        ? false
        : (_isManager && sale.status == 'Draft')
        ? true
        : _isSuperOrAdmin;

    return Dismissible(
      key: Key('sale_${sale.lpgSaleID}'),
      background: Container(
        alignment: Alignment.centerLeft,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.only(left: 20),
        decoration: BoxDecoration(
          color: _stageColor(sale.nextStatus),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(_stageIcon(sale.nextStatus), color: Colors.white, size: 28),
            const SizedBox(height: 4),
            Text(
              sale.nextStatus,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.deleteButton,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delete, color: Colors.white, size: 28),
            SizedBox(height: 4),
            Text(
              'Delete',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          // RIGHT SWIPE: Advance
          if (!canRight) {
            _showSnack(
              _isDriver
                  ? 'Drivers can only dispatch or deliver'
                  : 'Cannot advance',
              isError: true,
            );
            return false;
          }
          await _confirmAdvanceStage(sale);
          return false;
        } else {
          // LEFT SWIPE: Delete
          if (!canLeft) {
            _showSnack(
              _isDriver
                  ? 'Drivers cannot delete sales'
                  : _isManager
                  ? 'Managers can only delete Draft sales'
                  : 'No permission',
              isError: true,
            );
            return false;
          }
          await _confirmDelete(sale);
          return false;
        }
      },
      direction: DismissDirection.horizontal,
      child: _SaleCardBody(
        sale: sale,
        stageColor: _stageColor(sale.status),
        stationName:
            _selectedStation?.stationName ??
            _stations
                .where((st) => st.stationID == sale.stationID)
                .map((st) => st.stationName)
                .firstOrNull,
        currencyFormat: _currencyFormat,
        dateFormat: _dateFormat,
        // Only allow tapping to edit if Manager/Admin (not Driver)
        onTap: _canManageSales ? () => _openEditSale(sale) : null,
        // ── ADD THESE TWO LINES ────────────────────────────────────────────
        showRevertButton: _isAdmin && sale.status == 'Dispatched',
        onRevertDispatch: () => _revertDispatch(sale),
        // Buttons on the card do the same as the swipes (same permission rules).
        onAdvance: canRight ? () => _confirmAdvanceStage(sale) : null,
        onDelete: canLeft ? () => _confirmDelete(sale) : null,
      ),
    );
  }

  // ════════════════════════════ SHEET HELPERS ══════════════════════════

  Widget _bottomSheet({required double height, required Widget child}) {
    return Container(
      height: MediaQuery.of(context).size.height * height,
      decoration: BoxDecoration(
        color: AppTheme.primaryBlue,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: child,
    );
  }

  Widget _sheetHeader(String title, IconData icon, BuildContext ctx) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryOrange),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
      ),
    );
  }

  Widget _searchField(
    TextEditingController ctrl,
    String hint,
    void Function(String) onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        controller: ctrl,
        autofocus: true,
        style: const TextStyle(color: AppColors.text),
        cursorColor: AppColors.accent,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: AppColors.textMuted),
          filled: true,
          fillColor: AppColors.background,
          prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
        onChanged: onChanged,
      ),
    );
  }

  Widget _sheetOptionTile({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        color: isSelected ? AppColors.badgeBg : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: isSelected ? AppColors.accent : AppColors.border),
        ),
        child: ListTile(
          leading: Icon(
            icon,
            color: isSelected ? AppTheme.primaryOrange : Colors.white,
          ),
          title: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          onTap: onTap,
        ),
      ),
    );
  }

  Widget _sheetItemTile({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    String? subtitle,
    String? trailing,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: isSelected ? AppColors.badgeBg : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: isSelected ? AppColors.accent : AppColors.border),
      ),
      child: ListTile(
        leading: Icon(
          isSelected ? Icons.check_circle : icon,
          color: isSelected ? AppTheme.primaryOrange : Colors.white,
        ),
        title: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 12,
                ),
              )
            : null,
        trailing: trailing != null
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  trailing,
                  style: TextStyle(
                    color: AppTheme.primaryOrange,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            : null,
        onTap: onTap,
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
//  Sale Card Body
// ══════════════════════════════════════════════════════════════════════════

class _SaleCardBody extends StatefulWidget {
  final SaleDto sale;
  final Color stageColor;
  final String? stationName;
  final NumberFormat currencyFormat;
  final DateFormat dateFormat;
  final VoidCallback? onTap;
  final VoidCallback? onRevertDispatch;
  final bool showRevertButton;
  final VoidCallback? onAdvance;
  final VoidCallback? onDelete;

  const _SaleCardBody({
    required this.sale,
    required this.stageColor,
    this.stationName,
    required this.currencyFormat,
    required this.dateFormat,
    this.onTap,
    this.onRevertDispatch,
    this.showRevertButton = false,
    this.onAdvance,
    this.onDelete,
  });

  @override
  State<_SaleCardBody> createState() => _SaleCardBodyState();
}

class _SaleCardBodyState extends State<_SaleCardBody> {
  /// Items show in full up to this many lines; more collapse behind a toggle.
  static const int _maxCollapsed = 3;
  bool _expanded = false;

  String _advanceLabel(String next) {
    switch (next) {
      case 'Confirmed':
        return 'Confirm';
      case 'Dispatched':
        return 'Dispatch';
      case 'Delivered':
        return 'Mark delivered';
      default:
        return next;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sale = widget.sale;
    final details = sale.saleDetails;
    final shown = _expanded || details.length <= _maxCollapsed
        ? details
        : details.take(_maxCollapsed).toList();
    final amountColor = sale.status == 'Delivered' ? AppColors.text : AppColors.accentText;

    final meta = <String>[
      if ((sale.stationName ?? widget.stationName) != null) (sale.stationName ?? widget.stationName)!,
      widget.dateFormat.format(sale.saleDate),
      if (sale.deliveryGuy != null && sale.deliveryGuy!.isNotEmpty && sale.deliveryGuy != 'N/A')
        sale.deliveryGuy!,
    ];

    final hasActions = widget.showRevertButton ||
        widget.onDelete != null ||
        widget.onTap != null ||
        (widget.onAdvance != null && sale.canAdvanceStage);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Invoice · status · amount ───────────────────────────
                Row(
                  children: [
                    IdPill(sale.invoiceNo),
                    const SizedBox(width: 8),
                    SaleStatusPill(sale.status),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'KSh ${widget.currencyFormat.format(sale.total)}',
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: amountColor, fontSize: 20, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        sale.customerName,
                        style: const TextStyle(color: AppColors.text, fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (sale.customerType != null && sale.customerType!.isNotEmpty)
                      StatusPill(sale.customerType!, warn: false),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  meta.join(' · '),
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
                if (sale.customerPhone != null && sale.customerPhone!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    sale.customerPhone!,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                ],

                // ── Items ──────────────────────────────────────────────
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: AppColors.border),
                  const SizedBox(height: 10),
                  for (final d in shown) _buildDetailRow(d),
                  if (details.length > _maxCollapsed)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => setState(() => _expanded = !_expanded),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.accentText,
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 36),
                        ),
                        child: Text(
                          _expanded ? 'Show less' : 'Show all ${details.length} items',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                ],

                // ── Actions ────────────────────────────────────────────
                if (hasActions) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (widget.showRevertButton) ...[
                        GhostButton(
                          label: 'Revert',
                          icon: Icons.undo,
                          foreground: AppColors.dangerText,
                          background: AppColors.dangerBg,
                          borderColor: AppColors.dangerBorder,
                          onPressed: widget.onRevertDispatch,
                        ),
                        const SizedBox(width: 8),
                      ] else if (widget.onDelete != null) ...[
                        SquareIconButton(
                          icon: Icons.delete_outline,
                          tooltip: 'Delete sale',
                          color: AppColors.danger,
                          background: AppColors.dangerBg,
                          borderColor: AppColors.dangerBorder,
                          onTap: widget.onDelete,
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (widget.onTap != null && sale.status == 'Draft') ...[
                        Expanded(child: GhostButton(label: 'Edit', onPressed: widget.onTap)),
                        const SizedBox(width: 8),
                      ],
                      if (widget.onAdvance != null && sale.canAdvanceStage)
                        Expanded(
                          child: AccentButton(
                            label: _advanceLabel(sale.nextStatus),
                            onPressed: widget.onAdvance,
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

  Widget _buildDetailRow(SaleDetailDto d) {
    final status = d.cylStatus.isNotEmpty && d.cylStatus != 'N/A' ? ' ${d.cylStatus}' : '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${d.lubName}$status × ${d.quantity}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textSoft, fontSize: 13),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _fmt(d.amount),
            style: const TextStyle(color: AppColors.text, fontSize: 13),
          ),
        ],
      ),
    );
  }

  String _fmt(double v) => NumberFormat('#,##0', 'en_US').format(v);
}
