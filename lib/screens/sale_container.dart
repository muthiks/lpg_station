import 'package:flutter/material.dart';
import 'package:lpg_station/models/sale_model.dart';
import 'package:lpg_station/screens/add_sale.dart';
import 'package:lpg_station/screens/sale_list.dart';
import 'package:lpg_station/services/auth_service.dart';

class SaleContainer extends StatefulWidget {
  /// When true on open, go straight to "New sale" (Home's big button).
  final ValueNotifier<bool>? newSaleRequest;
  const SaleContainer({super.key, this.newSaleRequest});

  @override
  State<SaleContainer> createState() => _SaleContainerState();
}

class _SaleContainerState extends State<SaleContainer> {
  bool _showAddScreen = false;
  SaleDto? _editSale; // null = Add New Sale, non-null = Edit Sale

  @override
  void initState() {
    super.initState();
    if (widget.newSaleRequest?.value == true) {
      widget.newSaleRequest!.value = false;
      _showAddScreen = true;
    }
  }

  void _navigateToAdd() {
    setState(() {
      _showAddScreen = true;
      _editSale = null; // always clear when adding new
    });
  }

  void _navigateToEdit(SaleDto sale) {
    setState(() {
      _showAddScreen = true;
      _editSale = sale; // pre-fill with existing sale data
    });
  }

  void _navigateToList() {
    setState(() {
      _showAddScreen = false;
      _editSale = null; // clear on return
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_showAddScreen) {
      return AddSale(
        onBack: _navigateToList,
        editSale: _editSale, // null → "Add New Sale", SaleDto → "Edit Sale"
      );
    }

    return SaleList(
      onNavigateToAdd: _navigateToAdd,
      onEditSale: _navigateToEdit,
      userRole:
          AuthService.instance.userRole ??
          'Driver', // card tap → edit mode (no Navigator.push)
    );
  }
}
