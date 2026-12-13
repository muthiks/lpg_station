import 'package:flutter/material.dart';
import 'package:lpg_station/theme/theme.dart';

/// App shell: the dark Night Shift background (no gradient any more).
/// The name stays so existing screens keep working.
class GradientScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? floatingActionButton;
  final Widget? navigationBar;
  final bool extendBody;
  const GradientScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.floatingActionButton,
    this.navigationBar,
    this.extendBody = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: extendBody,
      appBar: appBar,
      body: body,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: navigationBar,
    );
  }
}
