import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopnexa/core/theme/app_colors.dart';
import 'package:shopnexa/core/routes/route_names.dart';
import 'package:shopnexa/features/auth/presentation/providers/auth_provider.dart';
import 'admin_dashboard_screen.dart';
import 'package:shopnexa/features/admin/products/presentation/screens/admin_products_screen.dart';
import 'package:shopnexa/features/admin/orders/presentation/screens/admin_orders_screen.dart';
import 'package:shopnexa/features/admin/customers/presentation/screens/admin_customers_screen.dart';
import 'admin_more_screen.dart';

class AdminShellScreen extends ConsumerStatefulWidget {
  final int initialIndex;
  const AdminShellScreen({super.key, this.initialIndex = 0});

  @override
  ConsumerState<AdminShellScreen> createState() => _AdminShellScreenState();
}

class _AdminShellScreenState extends ConsumerState<AdminShellScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  final List<Widget> _screens = const [
    AdminDashboardScreen(),
    AdminProductsScreen(),
    AdminOrdersScreen(),
    AdminCustomersScreen(),
    AdminMoreScreen(),
  ];

  final List<BottomNavigationBarItem> _navItems = const [
    BottomNavigationBarItem(
      icon: Icon(Icons.dashboard_outlined),
      activeIcon: Icon(Icons.dashboard_rounded),
      label: 'Dashboard',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.inventory_2_outlined),
      activeIcon: Icon(Icons.inventory_2_rounded),
      label: 'Products',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.receipt_long_outlined),
      activeIcon: Icon(Icons.receipt_long_rounded),
      label: 'Orders',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.people_outline_rounded),
      activeIcon: Icon(Icons.people_rounded),
      label: 'Customers',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.more_horiz_rounded),
      activeIcon: Icon(Icons.more_horiz_rounded),
      label: 'More',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: AppColors.white,
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        type: BottomNavigationBarType.fixed,
        items: _navItems,
      ),
    );
  }
}
