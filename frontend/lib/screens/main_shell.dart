import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import '../services/permission_service.dart';
import '../widgets/bottom_nav.dart';
import 'customers_screen.dart';
import 'home_screen.dart';
import 'insights_screen.dart';
import 'ledger_screen.dart';
import 'record_sale_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  void _goTo(int index) => setState(() => _index = index);

  @override
  void initState() {
    super.initState();
    // Show one-time notification-access prompt so the merchant knows to
    // grant it for UPI payment auto-detection.
    if (Platform.isAndroid) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        PermissionService.promptNotificationAccessIfNeeded(context);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onNavigate: _goTo),
      const LedgerScreen(),
      RecordSaleScreen(onNavigate: _goTo),
      const InsightsScreen(),
      const CustomersScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: AppBottomNav(currentIndex: _index, onTap: _goTo),
    );
  }
}
