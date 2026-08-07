// lib/core/router/app_router.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/auth/presentation/screens/role_selection_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/profile_screen.dart';
import '../../features/dashboard/presentation/screens/owner_dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/super_admin_dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/manager_dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/reception_dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/washer_dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/iron_staff_dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/packing_dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/delivery_dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/customer_dashboard_screen.dart';
import '../../features/auth/domain/entities/user_entity.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/orders/presentation/screens/order_detail_screen.dart';
import '../../features/customers/presentation/screens/customer_list_screen.dart';
import '../../features/customers/presentation/screens/customer_detail_screen.dart';
import '../../features/customers/presentation/screens/add_customer_screen.dart';
import '../../features/pos/presentation/screens/pos_screen.dart';
import '../../features/pos/presentation/screens/new_order_screen.dart';
import '../../features/employees/presentation/screens/employee_list_screen.dart';
import '../../features/employees/presentation/screens/add_employee_screen.dart';
import '../../features/employees/presentation/screens/employee_detail_screen.dart';
import '../../features/businesses/presentation/screens/branch_list_screen.dart';
import '../../features/businesses/presentation/screens/add_edit_branch_screen.dart';
import '../../features/customers/presentation/screens/nearby_branches_screen.dart';
import '../../features/customers/presentation/screens/branch_detail_screen.dart';
import '../../features/customers/presentation/screens/my_orders_screen.dart';
import '../../features/customers/presentation/screens/order_tracking_screen.dart';
import '../../features/businesses/presentation/screens/business_details_screen.dart';
import '../../features/businesses/presentation/screens/add_business_screen.dart';
import '../../features/orders/presentation/screens/online_order_scheduling_screen.dart';
import '../../features/orders/presentation/screens/pickup_booking_screen.dart';
import '../../features/orders/presentation/screens/order_rating_screen.dart';
import '../../features/finance/presentation/screens/payment_history_screen.dart';
import '../../features/inventory/presentation/screens/inventory_screen.dart';
import '../../features/inventory/presentation/screens/add_inventory_item_screen.dart';
import '../../features/inventory/presentation/screens/supplier_list_screen.dart';
import '../../features/inventory/presentation/screens/purchase_order_screen.dart';
import '../../features/reports/presentation/screens/reports_screen.dart';
import '../../features/workforce/presentation/screens/payroll_screen.dart';
import '../../features/workforce/presentation/screens/attendance_screen.dart';
import '../../features/workforce/presentation/screens/piece_rate_screen.dart';
import '../../features/workforce/presentation/screens/work_assignment_screen.dart';
import '../../features/workforce/presentation/screens/vendor_work_slip_screen.dart';
import '../../features/finance/presentation/screens/finance_screen.dart';
import '../../features/finance/presentation/screens/add_expense_screen.dart';
import '../../features/finance/presentation/screens/payment_method_screen.dart';
import '../../features/finance/presentation/screens/stripe_payment_view.dart';
import '../../features/finance/presentation/screens/mobile_wallet_view.dart';
import '../../features/finance/presentation/screens/payment_result_screen.dart';
import '../../features/ai/presentation/screens/ai_insights_screen.dart';
import '../../features/notifications/presentation/screens/notification_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/settings/presentation/screens/notification_settings_screen.dart';
import '../../features/settings/presentation/screens/printer_settings_screen.dart';
import '../../features/settings/presentation/screens/services_pricing_screen.dart';
import '../../features/settings/presentation/screens/billing_settings_screen.dart';
import '../../features/settings/presentation/screens/receipt_settings_screen.dart';
import '../../features/settings/presentation/screens/whatsapp_settings_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String roleSelection = '/role-selection';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String profile = '/profile';

  // Dashboards
  static const String superAdminDashboard = '/super-admin';
  static const String ownerDashboard = '/owner';
  static const String managerDashboard = '/manager';
  static const String receptionDashboard = '/reception';
  static const String washerDashboard = '/washer';
  static const String ironStaffDashboard = '/iron-staff';
  static const String packingDashboard = '/packing';
  static const String deliveryDashboard = '/delivery';
  static const String customerDashboard = '/customer';

  // Orders
  static const String orderDetail = '/order/:id';
  static const String orderRating = '/order/:id/rate';

  // Customers
  static const String customerList = '/customers';
  static const String customerDetail = '/customers/:id';
  static const String addCustomer = '/customers/add';
  static const String customerPickup = '/customer/pickup';
  static const String customerOrders = '/customer/orders';
  static const String customerTrack = '/customer/track/:id';
  static const String customerPayments = '/customer/payments';
  static const String paymentMethod = '/payment/:id';
  static const String paymentCard = '/payment/:id/card';
  static const String paymentWallet = '/payment/:id/wallet';
  static const String paymentResult = '/payment/:id/result';

  // POS
  static const String pos = '/pos';
  static const String newOrder = '/orders/new';

  // Management
  static const String employees = '/employees';
  static const String addEmployee = '/employees/add';
  static const String employeeDetail = '/employees/:id';
  static const String branches = '/branches';
  static const String addBranch = '/branches/add';
  static const String addBusiness = '/businesses/add';
  static const String businessDetail = '/businesses/:id';
  static const String inventory = '/inventory';
  static const String addInventory = '/inventory/add';
  static const String suppliers = '/suppliers';
  static const String reports = '/reports';
  static const String payroll = '/payroll';
  static const String attendance = '/attendance';
  static const String pieceRates = '/piece-rates';
  static const String workAssignments = '/work-assignments';
  static const String vendorWorkSlips = '/outsourced-work';
  static const String purchaseOrders = '/purchase-orders';
  static const String finance = '/finance';
  static const String addExpense = '/finance/add-expense';
  static const String aiInsights = '/ai-insights';
  static const String notifications = '/notifications';
  static const String settings = '/settings';
  static const String notificationSettings = '/settings/notifications';
  static const String printerSettings = '/settings/printers';
  static const String servicesPricing = '/settings/services';
  static const String billingSettings = '/settings/billing';
  static const String receiptSettings = '/settings/receipt';
  static const String whatsappSettings = '/settings/whatsapp';
}

/// Har dashboard route sirf apne role ke liye. Is ke baghair koi bhi
/// logged-in user URL type kar ke owner dashboard khol sakta tha.
const Map<String, List<UserRole>> _routeRoles = {
  AppRoutes.superAdminDashboard: [UserRole.superAdmin],
  AppRoutes.ownerDashboard: [UserRole.superAdmin, UserRole.businessOwner],
  AppRoutes.managerDashboard: [
    UserRole.superAdmin,
    UserRole.businessOwner,
    UserRole.branchManager,
  ],
  AppRoutes.receptionDashboard: [UserRole.branchManager, UserRole.reception],
  AppRoutes.washerDashboard: [UserRole.branchManager, UserRole.washer],
  AppRoutes.ironStaffDashboard: [UserRole.branchManager, UserRole.ironStaff],
  AppRoutes.packingDashboard: [UserRole.branchManager, UserRole.packingStaff],
  AppRoutes.deliveryDashboard: [UserRole.branchManager, UserRole.deliveryRider],
  AppRoutes.customerDashboard: [UserRole.customer],
  AppRoutes.customerOrders: [UserRole.customer],
};

/// Sirf management roles ye screens dekh sakte hain.
const List<String> _managementOnlyRoutes = [
  AppRoutes.employees,
  AppRoutes.addEmployee,
  AppRoutes.branches,
  AppRoutes.addBranch,
  AppRoutes.finance,
  AppRoutes.addExpense,
  AppRoutes.aiInsights,
  AppRoutes.servicesPricing,
  AppRoutes.billingSettings,
  AppRoutes.suppliers,
  AppRoutes.purchaseOrders,
  AppRoutes.payroll,
  AppRoutes.pieceRates,
  AppRoutes.reports,
];

const List<UserRole> _managementRoles = [
  UserRole.superAdmin,
  UserRole.businessOwner,
  UserRole.branchManager,
];

final routerProvider = Provider<GoRouter>((ref) {
  final currentUser = ref.watch(currentUserProvider);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: true,
    redirect: (context, state) {
      final isLoggedIn = currentUser != null;
      final location = state.matchedLocation;
      final isAuthRoute = location == AppRoutes.login ||
          location == AppRoutes.register ||
          location == AppRoutes.roleSelection ||
          location == AppRoutes.forgotPassword ||
          location == AppRoutes.splash ||
          location == AppRoutes.onboarding;

      if (!isLoggedIn) {
        return isAuthRoute ? null : AppRoutes.login;
      }

      // Logged-in user ko auth screens pe wapas nahi jana chahiye.
      if (location == AppRoutes.login ||
          location == AppRoutes.register ||
          location == AppRoutes.roleSelection) {
        return currentUser.role.dashboardRoute;
      }

      // Role check — apna dashboard hi khul sakta hai.
      final allowed = _routeRoles[location];
      if (allowed != null && !allowed.contains(currentUser.role)) {
        return currentUser.role.dashboardRoute;
      }

      if (_managementOnlyRoutes.contains(location) &&
          !_managementRoles.contains(currentUser.role)) {
        return currentUser.role.dashboardRoute;
      }

      return null;
    },
    routes: [
      // Splash
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),

      // Onboarding
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),

      // Auth
      GoRoute(
        path: AppRoutes.roleSelection,
        builder: (context, state) => const RoleSelectionScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) {
          final role = state.uri.queryParameters['role'] ?? 'customer';
          return LoginScreen(role: role);
        },
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) {
          final role = state.uri.queryParameters['role'] ?? 'customer';
          return RegisterScreen(role: role);
        },
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfileScreen(),
      ),

      // Dashboards
      GoRoute(
        path: AppRoutes.superAdminDashboard,
        builder: (context, state) => const SuperAdminDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.ownerDashboard,
        builder: (context, state) => const OwnerDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.managerDashboard,
        builder: (context, state) => const ManagerDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.receptionDashboard,
        builder: (context, state) => const ReceptionDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.washerDashboard,
        builder: (context, state) => const WasherDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.ironStaffDashboard,
        builder: (context, state) => const IronStaffDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.packingDashboard,
        builder: (context, state) => const PackingDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.deliveryDashboard,
        builder: (context, state) => const DeliveryDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.customerDashboard,
        builder: (context, state) => const CustomerDashboardScreen(),
      ),

      // Orders
      GoRoute(
        path: AppRoutes.orderDetail,
        builder: (context, state) => OrderDetailScreen(
          orderId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.orderRating,
        builder: (context, state) => OrderRatingScreen(
          orderId: state.pathParameters['id']!,
        ),
      ),

      // Customers
      GoRoute(
        path: AppRoutes.customerList,
        builder: (context, state) => const CustomerListScreen(),
      ),
      GoRoute(
        path: AppRoutes.addCustomer,
        builder: (context, state) => const AddCustomerScreen(),
      ),
      GoRoute(
        path: AppRoutes.customerDetail,
        builder: (context, state) => CustomerDetailScreen(
          customerId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/nearby-branches',
        builder: (context, state) => const NearbyBranchesScreen(),
      ),
      GoRoute(
        path: '/branch-detail/:id',
        builder: (context, state) => BranchDetailScreen(
          branchId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/online-order/:id',
        builder: (context, state) => OnlineOrderSchedulingScreen(
          branchId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.customerOrders,
        builder: (context, state) => const MyOrdersScreen(),
      ),
      GoRoute(
        path: AppRoutes.customerTrack,
        builder: (context, state) => OrderTrackingScreen(
          orderId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.customerPickup,
        builder: (context, state) => const PickupBookingScreen(),
      ),
      GoRoute(
        path: AppRoutes.customerPayments,
        builder: (context, state) => const PaymentHistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.paymentMethod,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return PaymentMethodScreen(orderId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.paymentCard,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return StripePaymentView(orderId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.paymentWallet,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          final type = state.uri.queryParameters['type'] ?? 'jazzcash';
          return MobileWalletView(orderId: id, type: type);
        },
      ),
      GoRoute(
        path: AppRoutes.paymentResult,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          final status = state.uri.queryParameters['status'] ?? 'success';
          return PaymentResultScreen(orderId: id, status: status);
        },
      ),

      // POS
      GoRoute(
        path: AppRoutes.pos,
        builder: (context, state) => const PosScreen(),
      ),
      GoRoute(
        path: AppRoutes.newOrder,
        builder: (context, state) => const NewOrderScreen(),
      ),

      // Management
      GoRoute(
        path: AppRoutes.employees,
        builder: (context, state) => const EmployeeListScreen(),
      ),
      GoRoute(
        path: AppRoutes.addEmployee,
        builder: (context, state) => const AddEmployeeScreen(),
      ),
      GoRoute(
        path: AppRoutes.employeeDetail,
        builder: (context, state) => EmployeeDetailScreen(
          employeeId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.branches,
        builder: (context, state) => const BranchListScreen(),
      ),
      GoRoute(
        path: AppRoutes.addBranch,
        builder: (context, state) => const AddEditBranchScreen(),
      ),
      GoRoute(
        path: AppRoutes.addBusiness,
        builder: (context, state) => const AddBusinessScreen(),
      ),
      GoRoute(
        path: AppRoutes.businessDetail,
        builder: (context, state) => BusinessDetailsScreen(
          businessId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.inventory,
        builder: (context, state) => const InventoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.addInventory,
        builder: (context, state) => const AddInventoryItemScreen(),
      ),
      GoRoute(
        path: AppRoutes.suppliers,
        builder: (context, state) => const SupplierListScreen(),
      ),
      GoRoute(
        path: AppRoutes.purchaseOrders,
        builder: (context, state) => const PurchaseOrderScreen(),
      ),

      // Reports
      GoRoute(
        path: AppRoutes.reports,
        builder: (context, state) => const ReportsScreen(),
      ),

      // Workforce & Payroll
      GoRoute(
        path: AppRoutes.payroll,
        builder: (context, state) => const PayrollScreen(),
      ),
      GoRoute(
        path: AppRoutes.attendance,
        builder: (context, state) => const AttendanceScreen(),
      ),
      GoRoute(
        path: AppRoutes.pieceRates,
        builder: (context, state) => const PieceRateScreen(),
      ),
      GoRoute(
        path: AppRoutes.workAssignments,
        builder: (context, state) => const WorkAssignmentScreen(),
      ),
      GoRoute(
        path: AppRoutes.vendorWorkSlips,
        builder: (context, state) => const VendorWorkSlipScreen(),
      ),
      GoRoute(
        path: AppRoutes.finance,
        builder: (context, state) => const FinanceScreen(),
      ),
      GoRoute(
        path: AppRoutes.addExpense,
        builder: (context, state) => const AddExpenseScreen(),
      ),
      GoRoute(
        path: AppRoutes.aiInsights,
        builder: (context, state) => const AIInsightsScreen(),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.notificationSettings,
        builder: (context, state) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.printerSettings,
        builder: (context, state) => const PrinterSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.servicesPricing,
        builder: (context, state) => const ServicesPricingScreen(),
      ),
      GoRoute(
        path: AppRoutes.billingSettings,
        builder: (context, state) => const BillingSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.receiptSettings,
        builder: (context, state) => const ReceiptSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.whatsappSettings,
        builder: (context, state) => const WhatsAppSettingsScreen(),
      ),
    ],

    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Page not found',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(state.error?.message ?? 'Unknown error'),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go(AppRoutes.splash),
              child: const Text('Go Home'),
            ),
          ],
        ),
      ),
    ),
  );
});
