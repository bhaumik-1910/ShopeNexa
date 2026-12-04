import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shopnexa/data/services/order_service.dart';
import 'package:shopnexa/data/services/product_service.dart';
import 'package:shopnexa/data/models/order_model.dart';
import 'package:shopnexa/data/models/user_model.dart';
import 'package:shopnexa/core/constants/app_constants.dart';
import 'package:shopnexa/data/services/customer_service.dart';

// Admin orders stream
final adminOrdersProvider = StreamProvider.family<List<OrderModel>, String>((ref, status) {
  return ref.watch(orderServiceProvider).streamAllOrders(
    status: status == 'all' ? null : status,
    limit: 50,
  );
});

// Admin stats provider (100% dynamic real-time data from Firestore)
final adminStatsProvider = StreamProvider<AdminStats>((ref) {
  // Admin-only one-off load so the customer count is populated.
  ref.read(customerServiceProvider).syncWithFirebase();
  return ref.watch(orderServiceProvider).streamAllOrders(limit: 500).map((orders) {
    final customerService = ref.read(customerServiceProvider);
    final productService = ref.read(productServiceProvider);
    final customers = customerService.getAllCustomers();
    final products = productService.getAllProducts();

    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final startOfMonth = DateTime(now.year, now.month, 1);

    // 1. Today's orders & revenue
    final todayOrdersList = orders.where((o) =>
        o.createdAt.isAfter(startOfToday) ||
        (o.createdAt.year == now.year && o.createdAt.month == now.month && o.createdAt.day == now.day)
    ).toList();

    double todayRevenue = 0;
    for (final o in todayOrdersList) {
      if (o.orderStatus.toLowerCase() != AppConstants.statusCancelled.toLowerCase() &&
          o.orderStatus.toLowerCase() != AppConstants.statusReturned.toLowerCase()) {
        todayRevenue += o.totalAmount;
      }
    }

    // 2. Month's orders & revenue
    final monthOrdersList = orders.where((o) =>
        o.createdAt.isAfter(startOfMonth) ||
        (o.createdAt.year == now.year && o.createdAt.month == now.month)
    ).toList();

    double monthRevenue = 0;
    for (final o in monthOrdersList) {
      if (o.orderStatus.toLowerCase() != AppConstants.statusCancelled.toLowerCase() &&
          o.orderStatus.toLowerCase() != AppConstants.statusReturned.toLowerCase()) {
        monthRevenue += o.totalAmount;
      }
    }

    // 3. Pending orders
    final pendingOrders = orders.where((o) =>
        o.orderStatus.toLowerCase() == AppConstants.statusPending.toLowerCase()
    ).length;

    // 4. Low stock products
    final lowStockProducts = products.where((p) =>
        p.stock <= AppConstants.lowStockThreshold && p.isActive
    ).length;

    return AdminStats(
      totalOrders: orders.length,
      totalProducts: products.length,
      totalCustomers: customers.length,
      monthlyRevenue: monthRevenue,
      todayRevenue: todayRevenue,
      pendingOrders: pendingOrders,
      lowStockProducts: lowStockProducts,
      todayOrders: todayOrdersList.length,
    );
  });
});

class AdminStats {
  final int totalOrders;
  final int totalProducts;
  final int totalCustomers;
  final double monthlyRevenue;
  final double todayRevenue;
  final int pendingOrders;
  final int lowStockProducts;
  final int todayOrders;

  const AdminStats({
    required this.totalOrders,
    required this.totalProducts,
    required this.totalCustomers,
    required this.monthlyRevenue,
    required this.todayRevenue,
    required this.pendingOrders,
    required this.lowStockProducts,
    required this.todayOrders,
  });
}

// Admin customers stream
final adminCustomersProvider = StreamProvider<List<UserModel>>((ref) {
  return ref.watch(customerServiceProvider).streamCustomers();
});

final adminCustomerProvider = StreamProvider.family<UserModel?, String>((ref, uid) {
  return ref.watch(customerServiceProvider).streamCustomers().map((list) {
    final match = list.where((c) => c.uid == uid).firstOrNull;
    if (match != null) return match;
    return ref.read(customerServiceProvider).getAllCustomers().where((c) => c.uid == uid).firstOrNull;
  });
});
