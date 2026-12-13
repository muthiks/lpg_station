import 'package:flutter/material.dart';
import 'package:lpg_station/theme/theme.dart';
import 'package:lpg_station/widget/night_ui.dart';
import 'package:lpg_station/screens/sale_summary.dart';
import 'package:lpg_station/screens/return_summary.dart';

class SummaryTabsContainer extends StatefulWidget {
  const SummaryTabsContainer({super.key});

  @override
  State<SummaryTabsContainer> createState() => _SummaryTabsContainerState();
}

class _SummaryTabsContainerState extends State<SummaryTabsContainer>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  bool _loadSaleSummary = true;
  bool _loadReturnSummary = false;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      setState(() {
        if (_tabController.index == 1) {
          _loadReturnSummary = true;
        }
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const ScreenHeader(title: 'Reports'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: AnimatedBuilder(
              animation: _tabController,
              builder: (context, _) => SegmentedTabs(
                labels: const ['Sales', 'Returns'],
                selected: _tabController.index,
                onChanged: (i) => _tabController.animateTo(i),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _loadSaleSummary ? const SaleSummary() : const SizedBox(),
                _loadReturnSummary
                    ? const ReturnSummary()
                    : const Center(child: CircularProgressIndicator(color: AppColors.accent)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
