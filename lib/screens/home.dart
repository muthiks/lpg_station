import 'package:flutter/material.dart';
import 'package:lpg_station/models/cylinder_return.dart';
import 'package:lpg_station/models/receive_model.dart';
import 'package:lpg_station/models/sale_model.dart';
import 'package:lpg_station/screens/profile.dart';
import 'package:lpg_station/services/api_service.dart';
import 'package:lpg_station/services/auth_service.dart';
import 'package:lpg_station/services/role_config.dart';
import 'package:lpg_station/theme/theme.dart';
import 'package:lpg_station/widget/night_ui.dart';

/// Home (Option A, depot style): today's numbers, a big "New sale" button,
/// a tile per section and the stock at the user's first station.
class HomeScreen extends StatefulWidget {
  /// Switch the bottom bar to a page (RoleConfig.*Page).
  final void Function(int page) onNavigate;

  /// Open the Sales page straight into "New sale".
  final VoidCallback onNewSale;

  const HomeScreen({super.key, required this.onNavigate, required this.onNewSale});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _StockLine {
  final String name;
  final int filled;
  final int empty;
  _StockLine(this.name, this.filled, this.empty);
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loading = true;
  String? _error;

  StationDto? _station;
  int _stationCount = 0;
  int _toDeliver = 0; // Confirmed
  int _onRoad = 0; // Dispatched
  int _deliveredToday = 0;
  int _openSales = 0; // Draft + Confirmed
  int _toReceive = 0;
  int _returnsPending = 0;
  List<_StockLine> _stock = [];

  /// Filled count at or below this shows as low.
  static const int _lowStock = 5;

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool _isToday(DateTime? d) {
    if (d == null) return false;
    final n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final stations = await ApiService.getUserStations();
      final station = stations.isNotEmpty ? stations.first : null;

      // Each source is loaded on its own so one failure does not blank the page.
      final results = await Future.wait<dynamic>([
        ApiService.getStationLpgSales(stationId: station?.stationID).catchError((_) => <SaleDto>[]),
        ApiService.fetchPendingReceipts().catchError((_) => <Receive>[]),
        ApiService.fetchPendingReturns(stationId: station?.stationID).catchError((_) => <CylinderReturn>[]),
        if (station != null)
          ApiService.getStationStock(station.stationID).then<StationStockDto?>((s) => s).catchError((_) => null),
      ]);

      final sales = results[0] as List<SaleDto>;
      final receipts = results[1] as List;
      final returns = results[2] as List;
      final StationStockDto? stock = station != null ? results[3] as StationStockDto? : null;

      if (!mounted) return;
      setState(() {
        _station = station;
        _stationCount = stations.length;
        _toDeliver = sales.where((s) => s.status == 'Confirmed').length;
        _onRoad = sales.where((s) => s.status == 'Dispatched').length;
        _deliveredToday = sales
            .where((s) => s.status == 'Delivered' && _isToday(s.dateDelivered ?? s.saleDate))
            .length;
        _openSales = sales.where((s) => s.status == 'Draft' || s.status == 'Confirmed').length;
        _toReceive = receipts.length;
        _returnsPending = returns.length;
        _stock = (stock?.cylinders ?? [])
            .map((c) => _StockLine(
                  c.cylinderName,
                  c.items.fold<int>(0, (a, i) => a + i.filled),
                  c.items.fold<int>(0, (a, i) => a + i.empty),
                ))
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceAll('Exception:', '').trim();
        _loading = false;
      });
    }
  }

  bool _can(int page) => RoleConfig.hasAccessToPage(AuthService.instance.userRole, page);

  @override
  Widget build(BuildContext context) {
    final role = RoleConfig.label(AuthService.instance.userRole);
    final name = AuthService.instance.userName ?? role;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.accent,
        backgroundColor: AppColors.surface,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            _header(name, role),
            const SizedBox(height: 16),
            if (_error != null) ...[
              _errorBox(),
              const SizedBox(height: 14),
            ],
            _todayStrip(),
            const SizedBox(height: 14),
            if (_can(RoleConfig.salesPage)) ...[
              _heroNewSale(),
              const SizedBox(height: 14),
            ],
            _tiles(),
            if (_stock.isNotEmpty || _loading) ...[
              const SectionLabel('Stock at this station'),
              _stockList(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _header(String name, String role) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13)),
          child: Image.asset('assets/images/logo.png', fit: BoxFit.contain),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _station?.stationName ?? 'Luqman Gas',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.text, fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(color: AppColors.badgeBg, borderRadius: BorderRadius.circular(6)),
                    child: Text(
                      role,
                      style: const TextStyle(color: AppColors.warnText, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (_stationCount > 1) ...[
                    const SizedBox(width: 6),
                    Text(
                      '+${_stationCount - 1} more',
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const NotificationBell(),
        const SizedBox(width: 8),
        SquareIconButton(
          icon: Icons.person_outline,
          tooltip: 'Profile',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProfileScreen(showBack: true)),
          ),
        ),
      ],
    );
  }

  Widget _errorBox() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: AppTheme.card(color: AppColors.dangerBg, borderColor: AppColors.dangerBorder, radius: 14),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.danger, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(_error!, style: const TextStyle(color: AppColors.dangerText, fontSize: 13)),
          ),
          TextButton(
            onPressed: _load,
            style: TextButton.styleFrom(foregroundColor: AppColors.accentText),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  String _n(int v) => _loading ? '–' : '$v';

  Widget _todayStrip() {
    Widget cell(String value, String label, Color color, {bool last = false}) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              border: last ? null : const Border(right: BorderSide(color: AppColors.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ],
            ),
          ),
        );

    return Container(
      decoration: AppTheme.card(radius: 16),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            cell(_n(_toDeliver), 'To deliver', AppColors.text),
            cell(_n(_onRoad), 'On the road', AppColors.accentText),
            cell(_n(_deliveredToday), 'Delivered today', AppColors.info, last: true),
          ],
        ),
      ),
    );
  }

  Widget _heroNewSale() {
    return Material(
      color: AppColors.accent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: widget.onNewSale,
        child: Container(
          height: 140,
          padding: const EdgeInsets.all(18),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      'READY TO SELL',
                      style: TextStyle(
                        color: AppColors.onAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  Icon(Icons.add, color: AppColors.onAccent, size: 38),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'New sale',
                    style: TextStyle(
                      color: AppColors.onAccent,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Cylinders · Accessories · Lease',
                    style: TextStyle(color: AppColors.onAccent, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tiles() {
    final tiles = <Widget>[
      if (_can(RoleConfig.salesPage))
        _tile('Sales', _openSales, 'open sales', AppColors.info, RoleConfig.salesPage),
      if (_can(RoleConfig.deliveriesPage))
        _tile('Deliveries', _onRoad, 'dispatched, not delivered', AppColors.info, RoleConfig.deliveriesPage),
      if (_can(RoleConfig.stockPage))
        _tile('Receive', _toReceive, 'loads from depot', AppColors.accentText, RoleConfig.stockPage),
      if (_can(RoleConfig.returnsPage))
        _tile('Returns', _returnsPending, 'not received yet', AppColors.accentText, RoleConfig.returnsPage),
    ];
    final rows = <Widget>[];
    for (var i = 0; i < tiles.length; i += 2) {
      rows.add(Row(
        children: [
          Expanded(child: tiles[i]),
          const SizedBox(width: 10),
          Expanded(child: i + 1 < tiles.length ? tiles[i + 1] : const SizedBox()),
        ],
      ));
      if (i + 2 < tiles.length) rows.add(const SizedBox(height: 10));
    }
    return Column(children: rows);
  }

  Widget _tile(String title, int count, String caption, Color countColor, int page) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => widget.onNavigate(page),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(color: AppColors.text, fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    _n(count),
                    style: TextStyle(color: countColor, fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stockList() {
    if (_loading && _stock.isEmpty) {
      return Container(
        height: 120,
        decoration: AppTheme.card(radius: 14),
        alignment: Alignment.center,
        child: const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.accent),
        ),
      );
    }
    return Container(
      decoration: AppTheme.card(radius: 14),
      child: Column(
        children: [
          for (var i = 0; i < _stock.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                border: i == _stock.length - 1
                    ? null
                    : const Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _stock[i].name,
                      style: const TextStyle(color: AppColors.text, fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    '${_stock[i].filled} filled',
                    style: TextStyle(
                      color: _stock[i].filled <= _lowStock ? AppColors.warnText : AppColors.success,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(
                    width: 76,
                    child: Text(
                      '${_stock[i].empty} empty',
                      textAlign: TextAlign.right,
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
