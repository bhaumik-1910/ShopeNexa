import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

// Auth
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/onboarding_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/email_verification_screen.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

// Main Navigation
import '../../features/home/presentation/screens/main_navigation_screen.dart';

import '../../features/products/presentation/screens/product_detail_screen.dart';
import '../../features/products/presentation/screens/product_listing_screen.dart';
import '../../features/search/presentation/screens/search_screen.dart';
import '../../features/categories/presentation/screens/category_products_screen.dart';

// Cart & Checkout
import '../../features/cart/presentation/screens/cart_screen.dart';
import '../../features/checkout/presentation/screens/checkout_screen.dart';
import '../../features/checkout/presentation/screens/address_selection_screen.dart';
import '../../features/checkout/presentation/screens/add_address_screen.dart';
import '../../features/checkout/presentation/screens/order_success_screen.dart';
import '../../data/models/address_model.dart';

// Orders
import '../../features/orders/presentation/screens/my_orders_screen.dart';
import '../../features/orders/presentation/screens/order_detail_screen.dart';
import '../../features/orders/presentation/screens/order_tracking_screen.dart';

// Profile
import '../../features/profile/presentation/screens/edit_profile_screen.dart';
import '../../features/profile/presentation/screens/my_addresses_screen.dart';
import '../../features/profile/presentation/screens/notifications_screen.dart';
import '../../features/profile/presentation/screens/settings_screen.dart';

// Reviews
import '../../features/reviews/presentation/screens/add_review_screen.dart';

// Admin
import '../../features/admin/dashboard/presentation/screens/admin_shell_screen.dart';
import '../../features/admin/products/presentation/screens/add_edit_product_screen.dart';
import '../../features/admin/categories/presentation/screens/add_edit_category_screen.dart';
import '../../features/admin/orders/presentation/screens/admin_order_detail_screen.dart';
import '../../features/admin/customers/presentation/screens/customer_detail_screen.dart';
import '../../features/admin/coupons/presentation/screens/admin_coupons_screen.dart';
import '../../features/admin/coupons/presentation/screens/add_edit_coupon_screen.dart';
import '../../features/admin/banners/presentation/screens/admin_banners_screen.dart';
import '../../features/admin/notifications/presentation/screens/admin_send_notification_screen.dart';

// Support
import '../../features/support/presentation/screens/support_chat_screen.dart';
import '../../features/admin/support/presentation/screens/admin_support_inbox_screen.dart';
import '../../features/admin/support/presentation/screens/admin_support_chat_screen.dart';
import '../../data/models/support_chat_model.dart';

import 'route_names.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  final currentUserState = ref.watch(currentUserProvider);
  final currentUser = currentUserState.valueOrNull;

  return GoRouter(
    initialLocation: RouteNames.splash,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      // Only a live Firebase session counts as signed in. Cached local
      // sessions (SharedPreferences) are display caches and must never grant
      // access on their own - they could outlive an expired/revoked login.
      final isAuthenticated = authState.valueOrNull != null;
      final loc = state.matchedLocation;

      final isPublicRoute = [
            RouteNames.splash,
            RouteNames.onboarding,
            RouteNames.login,
            RouteNames.register,
            RouteNames.forgotPassword,
            RouteNames.emailVerification,
            RouteNames.home,
            RouteNames.categories,
            RouteNames.wishlist,
            RouteNames.cart,
            RouteNames.search,
            RouteNames.productListing,
          ].contains(loc) ||
          loc.startsWith('/products') ||
          loc.startsWith('/product/') ||
          loc.startsWith('/category/');

      if (loc.startsWith('/admin')) {
        if (!isAuthenticated) {
          if (authState.isLoading) return null;
          return '${RouteNames.login}?from=${Uri.encodeComponent(loc)}';
        }
        if (currentUserState.isLoading) return null;
        if (currentUser?.isAdmin != true) {
          return RouteNames.home;
        }
      }

      if (!isAuthenticated && !isPublicRoute) {
        if (authState.isLoading) return null;
        return '${RouteNames.login}?from=${Uri.encodeComponent(loc)}';
      }

      return null;
    },
    routes: [
      // ── Splash & Onboarding ──────────────────────────────────────────────
      GoRoute(
        path: RouteNames.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: RouteNames.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),

      // ── Auth ─────────────────────────────────────────────────────────────
      GoRoute(
        path: RouteNames.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: RouteNames.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: RouteNames.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: RouteNames.emailVerification,
        builder: (context, state) => const EmailVerificationScreen(),
      ),

      // ── Main User App (bottom nav) ────────────────────────────────────────
      GoRoute(
        path: RouteNames.home,
        builder: (context, state) =>
            const MainNavigationScreen(initialIndex: 0),
      ),
      GoRoute(
        path: RouteNames.categories,
        builder: (context, state) =>
            const MainNavigationScreen(initialIndex: 1),
      ),
      GoRoute(
        path: RouteNames.wishlist,
        builder: (context, state) =>
            const MainNavigationScreen(initialIndex: 2),
      ),
      GoRoute(
        path: RouteNames.profile,
        builder: (context, state) =>
            const MainNavigationScreen(initialIndex: 3),
      ),

      // ── Products ─────────────────────────────────────────────────────────
      GoRoute(
        path: '${RouteNames.productDetail}/:productId',
        builder: (context, state) => ProductDetailScreen(
          productId: state.pathParameters['productId']!,
        ),
      ),
      GoRoute(
        path: RouteNames.search,
        builder: (context, state) => const SearchScreen(),
      ),
      GoRoute(
        path: '${RouteNames.categoryProducts}/:categoryId',
        builder: (context, state) => CategoryProductsScreen(
          categoryId: state.pathParameters['categoryId']!,
        ),
      ),
      GoRoute(
        path: RouteNames.productListing,
        builder: (context, state) {
          final type = state.uri.queryParameters['type'];
          final title = state.uri.queryParameters['title'];
          final categoryId = state.uri.queryParameters['categoryId'];
          return ProductListingScreen(
            type: type,
            title: title,
            categoryId: categoryId,
          );
        },
      ),

      // ── Cart ─────────────────────────────────────────────────────────────
      GoRoute(
        path: RouteNames.cart,
        builder: (context, state) => const CartScreen(),
      ),

      // ── Checkout Flow ─────────────────────────────────────────────────────
      GoRoute(
        path: RouteNames.checkout,
        builder: (context, state) => const CheckoutScreen(),
      ),
      GoRoute(
        path: RouteNames.addressSelection,
        builder: (context, state) => const AddressSelectionScreen(),
      ),
      GoRoute(
        path: RouteNames.addAddress,
        builder: (context, state) {
          final extraAddress = state.extra as AddressModel?;
          final addressId = state.uri.queryParameters['addressId'];
          return AddAddressScreen(
            existingAddress: extraAddress,
            addressId: addressId,
          );
        },
      ),
      GoRoute(
        path: '${RouteNames.orderSuccess}/:orderId',
        builder: (context, state) => OrderSuccessScreen(
          orderId: state.pathParameters['orderId']!,
        ),
      ),

      // ── Orders ────────────────────────────────────────────────────────────
      GoRoute(
        path: RouteNames.myOrders,
        builder: (context, state) => const MyOrdersScreen(),
      ),
      GoRoute(
        path: '${RouteNames.orderDetail}/:orderId',
        builder: (context, state) => OrderDetailScreen(
          orderId: state.pathParameters['orderId']!,
        ),
      ),
      GoRoute(
        path: '${RouteNames.orderTracking}/:orderId',
        builder: (context, state) => OrderTrackingScreen(
          orderId: state.pathParameters['orderId']!,
        ),
      ),

      // ── Profile ───────────────────────────────────────────────────────────
      GoRoute(
        path: RouteNames.editProfile,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: RouteNames.myAddresses,
        builder: (context, state) => const MyAddressesScreen(),
      ),
      GoRoute(
        path: RouteNames.notifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: RouteNames.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: RouteNames.helpSupport,
        builder: (context, state) => const SupportChatScreen(),
      ),
      GoRoute(
        path: RouteNames.supportChat,
        builder: (context, state) {
          final chatId = state.uri.queryParameters['chatId'];
          return SupportChatScreen(chatId: chatId);
        },
      ),

      // ── Reviews ───────────────────────────────────────────────────────────
      GoRoute(
        path: '${RouteNames.addReview}/:productId/:orderId',
        builder: (context, state) => AddReviewScreen(
          productId: state.pathParameters['productId']!,
          orderId: state.pathParameters['orderId']!,
        ),
      ),

      // ── Admin App ─────────────────────────────────────────────────────────
      GoRoute(
        path: RouteNames.adminDashboard,
        builder: (context, state) => const AdminShellScreen(initialIndex: 0),
      ),
      GoRoute(
        path: RouteNames.adminProducts,
        builder: (context, state) => const AdminShellScreen(initialIndex: 1),
      ),
      GoRoute(
        path: RouteNames.adminAddProduct,
        builder: (context, state) => const AddEditProductScreen(),
      ),
      GoRoute(
        path: '${RouteNames.adminEditProduct}/:productId',
        builder: (context, state) => AddEditProductScreen(
          productId: state.pathParameters['productId'],
        ),
      ),
      GoRoute(
        path: RouteNames.adminCategories,
        builder: (context, state) => const AdminShellScreen(initialIndex: 2),
      ),
      GoRoute(
        path: RouteNames.adminAddCategory,
        builder: (context, state) => const AddEditCategoryScreen(),
      ),
      GoRoute(
        path: '${RouteNames.adminEditCategory}/:categoryId',
        builder: (context, state) => AddEditCategoryScreen(
          categoryId: state.pathParameters['categoryId'],
        ),
      ),
      GoRoute(
        path: RouteNames.adminOrders,
        builder: (context, state) => const AdminShellScreen(initialIndex: 2),
      ),
      GoRoute(
        path: '${RouteNames.adminOrderDetail}/:orderId',
        builder: (context, state) => AdminOrderDetailScreen(
          orderId: state.pathParameters['orderId']!,
        ),
      ),
      GoRoute(
        path: RouteNames.adminCustomers,
        builder: (context, state) => const AdminShellScreen(initialIndex: 3),
      ),
      GoRoute(
        path: '${RouteNames.adminCustomerDetail}/:customerId',
        builder: (context, state) => CustomerDetailScreen(
          customerId: state.pathParameters['customerId']!,
        ),
      ),
      GoRoute(
        path: RouteNames.adminCoupons,
        builder: (context, state) => const AdminCouponsScreen(),
      ),
      GoRoute(
        path: RouteNames.adminAddCoupon,
        builder: (context, state) => const AddEditCouponScreen(),
      ),
      GoRoute(
        path: '${RouteNames.adminAddCoupon}/:couponId',
        builder: (context, state) => AddEditCouponScreen(
          couponId: state.pathParameters['couponId'],
        ),
      ),
      GoRoute(
        path: RouteNames.adminBanners,
        builder: (context, state) => const AdminBannersScreen(),
      ),
      GoRoute(
        path: RouteNames.adminAddBanner,
        builder: (context, state) => const AddBannerScreen(),
      ),
      GoRoute(
        path: RouteNames.adminMore,
        builder: (context, state) => const AdminShellScreen(initialIndex: 4),
      ),
      GoRoute(
        path: RouteNames.adminReviews,
        builder: (context, state) => const AdminShellScreen(initialIndex: 4),
      ),
      GoRoute(
        path: RouteNames.adminNotifications,
        builder: (context, state) => const AdminSendNotificationScreen(),
      ),
      GoRoute(
        path: RouteNames.adminReports,
        builder: (context, state) => const AdminShellScreen(initialIndex: 4),
      ),
      GoRoute(
        path: RouteNames.adminInventory,
        builder: (context, state) => const AdminShellScreen(initialIndex: 1),
      ),
      GoRoute(
        path: RouteNames.adminSupportInbox,
        builder: (context, state) => const AdminSupportInboxScreen(),
      ),
      GoRoute(
        path: '${RouteNames.adminSupportInbox}/:chatId',
        builder: (context, state) {
          final chatId = state.pathParameters['chatId']!;
          final chat = state.extra as SupportChatModel?;
          return AdminSupportChatScreen(chatId: chatId, chat: chat);
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text('Page not found: ${state.matchedLocation}'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => context.go(RouteNames.home),
              child: const Text('Go Home'),
            ),
          ],
        ),
      ),
    ),
  );
});
