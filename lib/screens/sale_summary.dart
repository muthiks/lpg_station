import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:lpg_station/models/sale_model.dart';
import 'package:lpg_station/models/sale_summary_model.dart';
import 'package:lpg_station/services/api_service.dart';
import 'package:intl/intl.dart';
import 'package:lpg_station/theme/theme.dart';
import 'package:lpg_station/widget/night_ui.dart';

// ─────────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────────

class SaleSummary extends StatefulWidget {
  const SaleSummary({super.key});

  @override
  State<SaleSummary> createState() => _SaleSummaryState();
}

class _SaleSummaryState extends State<SaleSummary> {
  // ── loading ─────────────────────────────────────────
  bool _isLoadingStations = true;
  bool _isLoadingData = false;
  String? _errorMessage;

  // ── data ────────────────────────────────────────────
  List<StationDto> _stations = [];
  SaleSummaryResponse? _summaryData;

  // ── selection ───────────────────────────────────────
  StationDto? _selectedStation;
  DateTime _selectedDate = DateTime.now();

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
        if (_stations.length == 1) {
          _selectedStation = _stations.first;
          _loadSummary();
        }
      });
    } catch (e) {
      setState(() {
        _isLoadingStations = false;
        _errorMessage = 'Failed to load stations: $e';
      });
      log('Error loading stations: $e');
    }
  }

  Future<void> _loadSummary() async {
    if (_selectedStation == null) return;

    setState(() {
      _isLoadingData = true;
      _summaryData = null;
      _errorMessage = null;
    });

    try {
      final data = await ApiService.getItemsSaleSummary(
        stationId: _selectedStation!.stationID,
        saleDate: _selectedDate,
      );
      setState(() {
        _summaryData = data;
        _isLoadingData = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingData = false;
        _errorMessage = 'Failed to load summary: $e';
      });
      log('Error loading sale summary: $e');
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
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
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
                // List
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
                                  Navigator.pop(ctx);
                                  _loadSummary();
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

  // ═══════════════════════════ DATE PICKER ═════════════════════════════

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppColors.accent,
            onPrimary: AppColors.onAccent,
            surface: AppColors.raised,
            onSurface: AppColors.text,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _loadSummary();
    }
  }

  // ═══════════════════════════ BUILD ═══════════════════════════════════

  String get _dateLabel {
    final now = DateTime.now();
    final d = _selectedDate;
    if (d.year == now.year && d.month == now.month && d.day == now.day) {
      return 'Today · ${DateFormat('d MMM').format(d)}';
    }
    return DateFormat('EEE d MMM yyyy').format(d);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingStations) {
      return const Center(child: CircularProgressIndicator(color: AppColors.accent));
    }

    if (_errorMessage != null && _stations.isEmpty) {
      return _errorView(_errorMessage!, _loadStations);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: PickerButton(
                  icon: Icons.location_on_outlined,
                  iconColor: AppColors.accentText,
                  label: _selectedStation?.stationName ?? 'Select station',
                  showChevron: _stations.length > 1,
                  onTap: _stations.length > 1 ? _showStationSelector : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PickerButton(
                  icon: Icons.calendar_today_outlined,
                  label: _dateLabel,
                  showChevron: false,
                  onTap: _pickDate,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Expanded(child: _buildContent()),
      ],
    );
  }

  Widget _statusView() {
    if (_selectedStation == null) {
      return const EmptyState(
        icon: Icons.warehouse_outlined,
        title: 'Pick a station',
        message: 'Tap the station box above to see its report.',
      );
    }
    if (_isLoadingData) {
      return const Center(child: CircularProgressIndicator(color: AppColors.accent));
    }
    return _errorView(_errorMessage!, _loadSummary);
  }

  Widget _rowsCard(List<Widget> rows) {
    return Container(
      decoration: AppTheme.card(radius: 16),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                border: i == rows.length - 1
                    ? null
                    : const Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: rows[i],
            ),
        ],
      ),
    );
  }

  Widget _qtyRow(String name, int qty, {String? detail}) {
    return Row(
      children: [
        Expanded(
          child: Text(name, style: const TextStyle(color: AppColors.text, fontSize: 14, fontWeight: FontWeight.w600)),
        ),
        if (detail != null) ...[
          Flexible(
            child: Text(
              detail,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ),
          const SizedBox(width: 14),
        ],
        Text('$qty', style: const TextStyle(color: AppColors.text, fontSize: 15, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _errorView(String message, VoidCallback onRetry) => EmptyState(
    icon: Icons.cloud_off,
    title: 'Could not load the report',
    message: message,
    action: AccentButton(label: 'Try again', onPressed: onRetry),
  );

  Widget _buildContent() {
    if (_selectedStation == null || _isLoadingData || _errorMessage != null) {
      return _statusView();
    }

    final data = _summaryData;
    if (data == null || data.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadSummary,
        color: AppColors.accent,
        backgroundColor: AppColors.surface,
        child: ListView(
          children: const [
            SizedBox(height: 60),
            EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No sales found',
              message: 'No delivered sales for this day and station.',
            ),
          ],
        ),
      );
    }

    final cylinders = data.cylinders.fold<int>(0, (a, i) => a + i.quantity);
    final accessories = data.accessories.fold<int>(0, (a, i) => a + i.quantity);

    return RefreshIndicator(
      onRefresh: _loadSummary,
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: AppTheme.card(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('DELIVERED SALES', style: AppTheme.sectionLabel),
                const SizedBox(height: 6),
                Text(
                  '$cylinders cylinders',
                  style: const TextStyle(color: AppColors.text, fontSize: 32, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _miniStat('${data.cylinders.length}', 'sizes', AppColors.info),
                    _miniStat('$accessories', 'accessories', AppColors.accentText),
                  ],
                ),
              ],
            ),
          ),
          if (data.cylinders.isNotEmpty) ...[
            const SectionLabel('Cylinders'),
            _rowsCard(data.cylinders.map((i) => _qtyRow(i.lubName, i.quantity)).toList()),
          ],
          if (data.accessories.isNotEmpty) ...[
            const SectionLabel('Accessories'),
            _rowsCard(data.accessories.map((i) => _qtyRow(i.lubName, i.quantity)).toList()),
          ],
        ],
      ),
    );
  }

  Widget _miniStat(String value, String label, Color color) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w700)),
        Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
      ],
    ),
  );
}
