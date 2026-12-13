import 'package:flutter/material.dart';
import 'package:lpg_station/models/receive_model.dart';
import 'package:lpg_station/services/api_service.dart';
import 'package:lpg_station/theme/theme.dart';
import 'package:lpg_station/widget/night_ui.dart';
import 'package:lpg_station/widget/receive_bottom_sheet.dart';
import 'package:lpg_station/widget/receive_card.dart';

class ReceiveStockScreen extends StatefulWidget {
  final void Function(int count)? onCountLoaded; // ✅ new

  const ReceiveStockScreen({super.key, this.onCountLoaded}); // ✅ updated

  @override
  State<ReceiveStockScreen> createState() => _ReceiveStockScreenState();
}

class _ReceiveStockScreenState extends State<ReceiveStockScreen> {
  late Future<List<Receive>> receiptsFuture;

  @override
  void initState() {
    super.initState();
    receiptsFuture = _fetchAndReport(); // ✅ use wrapper instead of direct call
  }

  // ✅ Fetches data and fires the count back to the parent tab
  Future<List<Receive>> _fetchAndReport() async {
    final results = await ApiService.fetchPendingReceipts();
    widget.onCountLoaded?.call(results.length);
    return results;
  }

  Future<void> _refresh() async {
    final f = _fetchAndReport(); // ✅ also report on refresh
    setState(() => receiptsFuture = f);
    await f.catchError((_) => <Receive>[]);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Receive>>(
      future: receiptsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppColors.accent));
        }

        if (snapshot.hasError) {
          return EmptyState(
            icon: Icons.cloud_off,
            title: 'Could not load deliveries',
            message: snapshot.error.toString().replaceAll('Exception:', '').trim(),
            action: AccentButton(label: 'Try again', onPressed: _refresh),
          );
        }

        final deliveries = snapshot.data!;

        return RefreshIndicator(
          color: AppColors.accent,
          backgroundColor: AppColors.surface,
          onRefresh: _refresh,
          child: deliveries.isEmpty
              ? ListView(
                  children: const [
                    SizedBox(height: 80),
                    EmptyState(
                      icon: Icons.local_shipping_outlined,
                      title: 'Nothing to receive',
                      message: 'Loads sent from the depot show up here.',
                    ),
                  ],
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemCount: deliveries.length,
                  itemBuilder: (_, index) {
                    return ReceiveCard(
                      delivery: deliveries[index],
                      onTap: () => _openReceiveBottomSheet(deliveries[index]),
                    );
                  },
                ),
        );
      },
    );
  }

  void _openReceiveBottomSheet(Receive receive) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReceiveStockBottomSheet(
        receive: receive,
        onSuccess: () {
          setState(() {
            receiptsFuture = _fetchAndReport(); // ✅ also report after receiving
          });
        },
      ),
    );
  }
}
