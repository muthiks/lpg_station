import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:lpg_station/widget/app_snack.dart';
import 'package:lpg_station/models/cylinder_return.dart';
import 'package:lpg_station/services/api_service.dart';
import 'package:lpg_station/services/auth_service.dart';
import 'package:lpg_station/services/role_config.dart';
import 'package:lpg_station/theme/theme.dart';
import 'package:lpg_station/widget/night_ui.dart';
import 'package:lpg_station/widget/return_card.dart';

class ReturnsList extends StatefulWidget {
  final void Function()? onNavigateToAdd;
  final void Function(CylinderReturn)? onNavigateToEdit;

  const ReturnsList({super.key, this.onNavigateToAdd, this.onNavigateToEdit});

  @override
  State<ReturnsList> createState() => _ReturnsListState();
}

class _ReturnsListState extends State<ReturnsList>
    with SingleTickerProviderStateMixin {
  // ── Role helpers ─────────────────────────────────────────────────────────
  // No role at all is treated as Driver (least access). SuperAdmin counts as Admin.
  String get _role => AuthService.instance.userRole ?? RoleConfig.driver;
  bool get _isDriver => RoleConfig.isDriver(_role);
  bool get _isManager => RoleConfig.isUser(_role);
  bool get _isAdmin => RoleConfig.isAdmin(_role);

  // Driver  → 1 tab : My Returns (New only)
  // Manager → 2 tabs: New | Received
  // Admin   → 2 tabs: New | Received  (+ can approve from Received)
  int get _tabCount => _isDriver ? 1 : 2;

  late TabController _tabController;

  bool _isLoadingReturns = false;
  String? _errorMessage;
  List<CylinderReturn> _returns = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabCount, vsync: this);
    _tabController.addListener(() => setState(() {}));
    _loadReturns();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ═══════════════════════════ DATA LOADING ════════════════════════════

  Future<void> _loadReturns() async {
    setState(() {
      _isLoadingReturns = true;
      _errorMessage = null;
    });
    try {
      final all = await ApiService.fetchAllReturns();
      setState(() {
        _returns = all;
        _isLoadingReturns = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingReturns = false;
        _errorMessage = 'Failed to load returns: $e';
      });
      log('Error loading returns: $e');
    }
  }

  // ═══════════════════════════ FILTERED LISTS ══════════════════════════

  /// Driver sees only their own New returns
  List<CylinderReturn> get _myNewReturns => _returns
      .where(
        (r) => r.status == 'New' && r.addedBy == AuthService.instance.userId,
      )
      .toList();

  /// Manager/Admin see all New returns
  List<CylinderReturn> get _allNewReturns =>
      _returns.where((r) => r.status == 'New').toList();

  /// Manager/Admin see all Received returns
  List<CylinderReturn> get _receivedReturns =>
      _returns.where((r) => r.status == 'Received').toList();

  // ═══════════════════════════ ACTIONS ════════════════════════════════

  Future<void> _advanceStatus(CylinderReturn r) async {
    final next = r.nextStatus;
    if (next == null) return;
    try {
      await ApiService.advanceReturnStatus(
        returnId: r.returnId,
        newStatus: next,
      );
      // Update in-place for instant badge refresh
      setState(() {
        final idx = _returns.indexWhere((x) => x.returnId == r.returnId);
        if (idx >= 0) {
          _returns[idx] = CylinderReturn(
            returnId: r.returnId,
            returnDate: r.returnDate,
            customerId: r.customerId,
            customerName: r.customerName,
            stationId: r.stationId,
            stationName: r.stationName,
            status: next,
            returnType: r.returnType,
            addedBy: r.addedBy,
            cylinders: r.cylinders,
          );
        }
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          appSnackBar(
            content: Text('Return marked as $next'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          appSnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteReturn(CylinderReturn r) async {
    try {
      await ApiService.deleteReturn(returnId: r.returnId);
      setState(() => _returns.removeWhere((x) => x.returnId == r.returnId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          appSnackBar(
            content: Text('Return deleted'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          appSnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
        // Re-add to list since Dismissible already removed it visually
        setState(() => _returns.add(r));
      }
    }
  }

  // ═══════════════════════════ BUILD ══════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScreenHeader(
          title: 'Returns',
          subtitle: 'Empties coming back from customers',
          actions: [
            AccentButton(label: 'New', icon: Icons.add, onPressed: widget.onNavigateToAdd),
          ],
        ),
        const SizedBox(height: 14),
        if (!_isDriver)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: SegmentedTabs(
              labels: const ['New', 'Received'],
              badges: [_allNewReturns.length, null],
              selected: _tabController.index,
              onChanged: (i) => _tabController.animateTo(i),
            ),
          ),
        Expanded(child: _isDriver ? _buildDriverView() : _buildManagerAdminView()),
      ],
    );
  }

  Widget _body(List<CylinderReturn> list, String empty, Widget Function(CylinderReturn) card) {
    if (_isLoadingReturns && _returns.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: AppColors.accent));
    }
    if (_errorMessage != null) return _errorView();
    return _buildList(returns: list, emptyMessage: empty, cardBuilder: card);
  }

  // ─────────────────────────────────────────────────────────────────────
  // DRIVER VIEW  — plain list of own New returns
  // ─────────────────────────────────────────────────────────────────────
  Widget _buildDriverView() {
    // Driver: delete or tap to edit, no advance
    return _body(
      _myNewReturns,
      'No pending returns',
      (r) => ReturnCard(
        cylinderReturn: r,
        onTap: () => widget.onNavigateToEdit?.call(r),
        onDelete: () => _deleteReturn(r),
        canDelete: true,
        canAdvance: false,
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────
  // MANAGER / ADMIN VIEW  — New | Received
  // ─────────────────────────────────────────────────────────────────────
  Widget _buildManagerAdminView() {
    return TabBarView(
      controller: _tabController,
      children: [
        _body(
          _allNewReturns,
          'No new returns',
          (r) => ReturnCard(
            cylinderReturn: r,
            // Admin can tap to edit New returns
            onTap: _isAdmin ? () => widget.onNavigateToEdit?.call(r) : null,
            onDelete: () => _deleteReturn(r),
            onAdvanceStatus: () => _advanceStatus(r),
            canDelete: true,
            // Manager/Admin can move New → Received
            canAdvance: r.nextStatus != null,
          ),
        ),
        _body(
          _receivedReturns,
          'No received returns',
          (r) => ReturnCard(
            cylinderReturn: r,
            onTap: null, // no edit once received
            onDelete: _isAdmin ? () => _deleteReturn(r) : null,
            onAdvanceStatus: _isAdmin ? () => _advanceStatus(r) : null,
            canDelete: _isAdmin,
            // Only admin can approve (Received → Approved)
            canAdvance: _isAdmin && r.nextStatus != null,
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════ LIST BUILDER ════════════════════════════

  Widget _buildList({
    required List<CylinderReturn> returns,
    required String emptyMessage,
    required Widget Function(CylinderReturn) cardBuilder,
  }) {
    return RefreshIndicator(
      onRefresh: _loadReturns,
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      child: returns.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 60),
                EmptyState(icon: Icons.assignment_return_outlined, title: emptyMessage),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemCount: returns.length,
              itemBuilder: (_, i) => cardBuilder(returns[i]),
            ),
    );
  }

  Widget _errorView() => EmptyState(
    icon: Icons.cloud_off,
    title: 'Could not load returns',
    message: _errorMessage,
    action: AccentButton(label: 'Try again', onPressed: _loadReturns),
  );
}
