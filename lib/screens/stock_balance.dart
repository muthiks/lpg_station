// lib/screens/stock_balance.dart

import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:lpg_station/models/sale_model.dart';
import 'package:lpg_station/services/api_service.dart';
import 'package:lpg_station/theme/theme.dart';
import 'package:lpg_station/widget/night_ui.dart';
import 'package:lpg_station/widget/progress_row.dart';

class StockBalanceScreen extends StatefulWidget {
  const StockBalanceScreen({super.key});

  @override
  State<StockBalanceScreen> createState() => _StockBalanceState();
}

class _StockBalanceState extends State<StockBalanceScreen> {
  // ── loading ─────────────────────────────────────────
  bool _isLoadingStations = true;
  bool _isLoadingStock = false;
  String? _errorMessage;

  // ── data ────────────────────────────────────────────
  List<StationDto> _stations = [];
  StationStockDto? _currentStock;

  // ── selection ───────────────────────────────────────
  StationDto? _selectedStation;

  @override
  void initState() {
    super.initState();
    _loadStations();
  }

  // ═══════════════════════════ DATA LOADING ════════════════════════════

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

        // Auto-select if only one station
        if (_stations.length == 1) {
          _selectedStation = _stations.first;
          _loadStock(_selectedStation!.stationID);
        }
      });
    } catch (e) {
      setState(() {
        _isLoadingStations = false;
        _errorMessage = 'Failed to load stations: ${e.toString()}';
      });
      log('Error loading stations: $e');
    }
  }

  Future<void> _loadStock(int stationId) async {
    setState(() {
      _isLoadingStock = true;
      _currentStock = null;
      _errorMessage = null;
    });

    try {
      final stock = await ApiService.getStationStock(stationId);

      setState(() {
        _currentStock = stock;
        _isLoadingStock = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingStock = false;
        _errorMessage = 'Failed to load stock: ${e.toString()}';
      });
      log('Error loading stock: $e');
    }
  }

  // ═══════════════════════════ STATION SELECTOR ════════════════════════

  void _showStationSelector() {
    final TextEditingController search = TextEditingController();
    List<StationDto> filtered = _stations;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.65,
            decoration: BoxDecoration(
              color: AppTheme.primaryBlue,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warehouse, color: AppTheme.primaryOrange),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Select Station',
                          style: TextStyle(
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
                ),
                // Search
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: search,
                    autofocus: true,
                    style: const TextStyle(color: AppColors.text),
                    decoration: InputDecoration(
                      hintText: 'Search stations...',
                      filled: true,
                      fillColor: AppColors.background,
                      prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    onChanged: (q) {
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
                    },
                  ),
                ),
                // Station list
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Text(
                            'No stations found',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: filtered.length,
                          itemBuilder: (_, i) {
                            final s = filtered[i];
                            final isSelected =
                                _selectedStation?.stationID == s.stationID;
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              color: isSelected
                                  ? AppTheme.primaryOrange.withOpacity(0.2)
                                  : Colors.white.withOpacity(0.1),
                              child: ListTile(
                                leading: Icon(
                                  isSelected
                                      ? Icons.check_circle
                                      : Icons.warehouse,
                                  color: isSelected
                                      ? AppTheme.primaryOrange
                                      : Colors.white,
                                ),
                                title: Text(
                                  s.stationName,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                                onTap: () {
                                  setState(() => _selectedStation = s);
                                  _loadStock(s.stationID);
                                  Navigator.pop(ctx);
                                },
                              ),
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

  // ═══════════════════════════ BUILD ═══════════════════════════════════

  /// Filled count at or below this shows as low.
  static const int _lowStock = 5;

  @override
  Widget build(BuildContext context) {
    // ── Initial stations loading
    if (_isLoadingStations) {
      return const Center(child: CircularProgressIndicator(color: AppColors.accent));
    }

    // ── Station load error
    if (_errorMessage != null && _stations.isEmpty) {
      return EmptyState(
        icon: Icons.cloud_off,
        title: 'Could not load stations',
        message: _errorMessage,
        action: AccentButton(label: 'Try again', onPressed: _loadStations),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Station picker (one station: shown, not tappable)
        if (_stations.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: PickerButton(
              icon: Icons.location_on_outlined,
              iconColor: AppColors.accentText,
              label: _selectedStation?.stationName ?? 'Select station',
              showChevron: _stations.length > 1,
              height: 46,
              onTap: _stations.length > 1 ? _showStationSelector : null,
            ),
          ),
        Expanded(child: _buildContent()),
      ],
    );
  }

  Widget _buildContent() {
    if (_selectedStation == null) {
      return const EmptyState(
        icon: Icons.warehouse_outlined,
        title: 'Pick a station',
        message: 'Tap the station box above to see its stock.',
      );
    }

    if (_isLoadingStock) {
      return const Center(child: CircularProgressIndicator(color: AppColors.accent));
    }

    if (_errorMessage != null) {
      return EmptyState(
        icon: Icons.cloud_off,
        title: 'Could not load stock',
        message: _errorMessage,
        action: AccentButton(
          label: 'Try again',
          onPressed: () => _loadStock(_selectedStation!.stationID),
        ),
      );
    }

    final stock = _currentStock;
    if (stock == null || (stock.cylinders.isEmpty && stock.accessories.isEmpty)) {
      return const EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'No stock at this station',
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadStock(_selectedStation!.stationID),
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        children: [
          if (stock.cylinders.isNotEmpty) ...[
            _legend(),
            const SizedBox(height: 8),
            for (final c in stock.cylinders) ...[
              _buildCylinderCard(c),
              const SizedBox(height: 10),
            ],
          ],
          if (stock.accessories.isNotEmpty) ...[
            const SectionLabel('Accessories', padding: EdgeInsets.fromLTRB(4, 6, 4, 8)),
            Container(
              decoration: AppTheme.card(radius: 14),
              child: Column(
                children: [
                  for (var i = 0; i < stock.accessories.length; i++)
                    _buildAccessoryRow(stock.accessories[i], last: i == stock.accessories.length - 1),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ═══════════════════════════ CARD BUILDERS ════════════════════════════

  static const Color _emptyColor = Color(0xFF4A5875);

  Widget _legend() {
    Widget item(Color c, String t) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3)),
            ),
            const SizedBox(width: 6),
            Text(t, style: const TextStyle(color: AppColors.textSoft, fontSize: 12)),
          ],
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Wrap(
        spacing: 14,
        children: [
          item(AppColors.success, 'Filled'),
          item(AppColors.accent, 'Reserved'),
          item(_emptyColor, 'Empty'),
        ],
      ),
    );
  }

  Widget _buildCylinderCard(CylinderTypeDto cylinder) {
    // Sum totals across all items in this cylinder group
    final totalFilled = cylinder.items.fold<int>(0, (s, i) => s + i.filled);
    final totalEmpty = cylinder.items.fold<int>(0, (s, i) => s + i.empty);
    final totalReserved = cylinder.items.fold<int>(0, (s, i) => s + i.reserved);
    final low = totalFilled <= _lowStock;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.card(
        color: low ? AppColors.warnBg : AppColors.surface,
        borderColor: low ? AppColors.warnBorder : AppColors.border,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  cylinder.cylinderName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.text, fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
              if (low) ...[
                const SizedBox(width: 6),
                const StatusPill('Low'),
              ],
              const Spacer(),
              const Text('filled', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
              const SizedBox(width: 8),
              Text(
                '$totalFilled',
                style: TextStyle(
                  color: low ? AppColors.warnText : AppColors.success,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _stackBar(totalFilled, totalReserved, totalEmpty),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            children: [
              _count(totalFilled, 'filled'),
              _count(totalReserved, 'reserved'),
              _count(totalEmpty, 'empty'),
            ],
          ),
          // ── Per-item breakdown (if several brands/items share this size)
          if (cylinder.items.length > 1) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 8),
            for (final item in cylinder.items) _buildCylinderItemRow(item),
          ],
        ],
      ),
    );
  }

  Widget _stackBar(int filled, int reserved, int empty) {
    final total = filled + reserved + empty;
    if (total == 0) {
      return Container(
        height: 12,
        decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4)),
      );
    }
    Widget seg(int v, Color c) => v <= 0
        ? const SizedBox.shrink()
        : Expanded(
            flex: v,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4)),
            ),
          );
    return SizedBox(
      height: 12,
      child: Row(
        children: [
          seg(filled, AppColors.success),
          seg(reserved, AppColors.accent),
          seg(empty, _emptyColor),
        ],
      ),
    );
  }

  Widget _count(int v, String label) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$v ',
            style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
          ),
          TextSpan(text: label),
        ],
      ),
      style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
    );
  }

  Widget _buildCylinderItemRow(CylinderItemDto item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              item.lubName,
              style: const TextStyle(color: AppColors.textSoft, fontSize: 12),
            ),
          ),
          Text(
            '${item.filled} filled · ${item.reserved} res · ${item.empty} empty',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildAccessoryRow(AccessoryDto accessory, {required bool last}) {
    final available = accessory.availableQty;
    final reserved = accessory.reserved;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              accessory.lubName,
              style: const TextStyle(color: AppColors.text, fontSize: 14),
            ),
          ),
          if (reserved > 0) ...[
            Text('$reserved reserved', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            const SizedBox(width: 12),
          ],
          Text(
            '$available',
            style: const TextStyle(color: AppColors.text, fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
