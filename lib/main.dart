import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lpg_station/screens/delivery_list.dart';
import 'package:lpg_station/screens/home.dart';
import 'package:lpg_station/screens/login.dart';
import 'package:lpg_station/screens/profile.dart';
import 'package:lpg_station/screens/return_container.dart';
import 'package:lpg_station/screens/sale_container.dart';
import 'package:lpg_station/screens/splash_screen.dart';
import 'package:lpg_station/screens/store_container.dart';
import 'package:lpg_station/screens/summary_container.dart';
import 'package:lpg_station/services/auth_gate.dart';
import 'package:lpg_station/services/api_config.dart';
import 'package:lpg_station/services/auth_service.dart';
import 'package:lpg_station/services/notification_service.dart';
import 'package:lpg_station/services/role_config.dart';
import 'package:lpg_station/theme/theme.dart';
import 'package:lpg_station/widget/app_snack.dart';
import 'package:lpg_station/widget/gradient_scaffold.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Development or production server (lib/config/environment.dart).
  await ApiConfig.load();

  // Debug builds accept the self-signed certificate of the development API
  // (and only that host). Release builds never do.
  if (!kReleaseMode) {
    HttpOverrides.global = MyHttpOverrides();
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Luqman Gas',
      theme: primaryTheme,
      debugShowCheckedModeBanner: false,
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/auth': (context) => const AuthGate(),
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const MainLayout(),
      },
    );
  }
}

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _NavItem {
  final int page;
  final IconData icon;
  final String label;
  const _NavItem(this.page, this.icon, this.label);
}

class _MainLayoutState extends State<MainLayout> {
  late int selectedIndex;
  late final List<Widget> screens;
  late List<Widget> accessibleScreens;
  late List<int> accessibleIndices;

  final NotificationService _notificationService = NotificationService();

  /// Set by Home's "New sale" button; SaleContainer opens straight into Add.
  final ValueNotifier<bool> _newSaleRequest = ValueNotifier(false);

  // Bottom bar order. Profile only shows for roles without Home (drivers);
  // everyone else reaches it from the Home header.
  static const List<_NavItem> _navItems = [
    _NavItem(RoleConfig.homePage, Icons.home_outlined, 'Home'),
    _NavItem(RoleConfig.salesPage, Icons.receipt_long_outlined, 'Sales'),
    _NavItem(RoleConfig.deliveriesPage, Icons.local_shipping_outlined, 'Deliveries'),
    _NavItem(RoleConfig.stockPage, Icons.inventory_2_outlined, 'Stock'),
    _NavItem(RoleConfig.returnsPage, Icons.assignment_return_outlined, 'Returns'),
    _NavItem(RoleConfig.reportsPage, Icons.bar_chart_rounded, 'Reports'),
    _NavItem(RoleConfig.profilePage, Icons.person_outline, 'Profile'),
  ];

  @override
  void initState() {
    super.initState();
    // Index = RoleConfig.*Page
    screens = [
      const DeliveryList(),
      const StockTabsContainer(),
      const ReturnContainer(),
      SaleContainer(newSaleRequest: _newSaleRequest),
      const SummaryTabsContainer(),
      const ProfileScreen(),
      HomeScreen(onNavigate: navigateToIndex, onNewSale: _openNewSale),
    ];

    final userRole = AuthService.instance.userRole;
    accessibleIndices = RoleConfig.getAccessiblePages(userRole);
    accessibleScreens = accessibleIndices
        .map((index) => screens[index])
        .toList();

    final defaultPage = RoleConfig.getDefaultPage(userRole);
    selectedIndex = accessibleIndices.indexOf(defaultPage);

    if (selectedIndex == -1) {
      selectedIndex = 0;
    }

    // ── Start notification polling ────────────────────────────────────────
    _notificationService.startPolling();
  }

  @override
  void dispose() {
    _notificationService.stopPolling();
    _newSaleRequest.dispose();
    super.dispose();
  }

  void _openNewSale() {
    _newSaleRequest.value = true;
    navigateToIndex(RoleConfig.salesPage);
  }

  /// 🔹 Centralized navigation method (page = RoleConfig.*Page)
  void navigateToIndex(int index) {
    final userRole = AuthService.instance.userRole;
    if (!RoleConfig.hasAccessToPage(userRole, index)) {
      ScaffoldMessenger.of(context).showSnackBar(
        appSnackBar(
          content: const Text('You do not have access to this page'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final accessibleIndex = accessibleIndices.indexOf(index);
    if (accessibleIndex != -1) {
      setState(() {
        selectedIndex = accessibleIndex;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPage = accessibleIndices[selectedIndex];
    final hasHome = accessibleIndices.contains(RoleConfig.homePage);
    final navItems = _navItems
        .where((n) => accessibleIndices.contains(n.page))
        .where((n) => !(hasHome && n.page == RoleConfig.profilePage))
        .toList();

    return GradientScaffold(
      extendBody: true,
      // The floating bar is 64 high with 12 below it (plus the phone's own
      // bottom inset). Screens get exactly that much room and no extra
      // inset of their own, so their bottom buttons sit just above the bar.
      body: Builder(
        builder: (context) {
          final inset = MediaQueryData.fromView(View.of(context)).padding.bottom;
          return MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: Padding(
              padding: EdgeInsets.only(bottom: 64 + 12 + inset),
              // No app bar any more: each page draws its own header under the status bar.
              child: SafeArea(bottom: false, child: accessibleScreens[selectedIndex]),
            ),
          );
        },
      ),
      navigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.raised,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.borderStrong),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: navItems.map((n) {
                final selected = n.page == currentPage;
                return Tooltip(
                  message: n.label,
                  child: Semantics(
                    label: n.label,
                    selected: selected,
                    button: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(15),
                      onTap: () => navigateToIndex(n.page),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: selected ? AppColors.accent : Colors.transparent,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Icon(
                          n.icon,
                          size: 24,
                          color: selected ? AppColors.onAccent : AppColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}

class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) =>
          // Checked on every connection, so switching servers takes effect at once.
          host == ApiConfig.trustedDevHost;
  }
}
