import 'package:flutter/material.dart';
import 'package:lpg_station/widget/night_ui.dart';
import 'package:lpg_station/screens/stock_balance.dart';
import 'package:lpg_station/screens/receive_stock.dart';

class StockTabsContainer extends StatefulWidget {
  const StockTabsContainer({super.key});

  @override
  State<StockTabsContainer> createState() => _StockTabsContainerState();
}

class _StockTabsContainerState extends State<StockTabsContainer>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  bool _loadStockBalance = false;

  // Only receive stock has a badge now
  int receiveStockCount = 0;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      setState(() {
        if (_tabController.index == 1) {
          _loadStockBalance = true;
        }
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Called by ReceiveStockScreen once it loads its data
  void _onReceiveStockCountLoaded(int count) {
    setState(() {
      receiveStockCount = count;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const ScreenHeader(title: 'Stock'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: AnimatedBuilder(
              animation: _tabController,
              builder: (context, _) => SegmentedTabs(
                labels: const ['Receive', 'Balance'],
                badges: [receiveStockCount, null],
                selected: _tabController.index,
                onChanged: (i) => _tabController.animateTo(i),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // Receive is first: it is the job that needs doing.
                ReceiveStockScreen(onCountLoaded: _onReceiveStockCountLoaded),
                _loadStockBalance
                    ? const StockBalanceScreen()
                    : const SizedBox(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
