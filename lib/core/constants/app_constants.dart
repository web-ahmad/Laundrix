// lib/core/constants/app_constants.dart

class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'LaundryPro AI';
  static const String appVersion = '1.0.0';
  static const String appTagline = 'Enterprise Laundry Management';

  // Supabase
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  // Default tenant — 0001_foundation.sql migration mein banaye gaye rows.
  // Purana hardcoded 'biz_1' / 'br_1' ab in real UUIDs pe migrate ho chuka hai.
  // Ye sirf fallback hain jab logged-in user ke paas apna business/branch na ho.
  static const String defaultBusinessId = '00000000-0000-0000-0000-000000000001';
  static const String defaultBranchId = '00000000-0000-0000-0000-000000000101';

  // Storage Keys
  static const String kThemeMode = 'theme_mode';
  static const String kOnboardingDone = 'onboarding_done';
  static const String kUserRole = 'user_role';
  static const String kAuthToken = 'auth_token';
  static const String kBranchId = 'branch_id';
  static const String kBusinessId = 'business_id';
  static const String kUserId = 'user_id';

  // API Timeouts
  static const int connectionTimeout = 30000;
  static const int receiveTimeout = 30000;

  // Pagination
  static const int defaultPageSize = 20;

  // Order Status
  static const String statusPending = 'pending';
  static const String statusWashing = 'washing';
  static const String statusDrying = 'drying';
  static const String statusIroning = 'ironing';
  static const String statusPacking = 'packing';
  static const String statusReady = 'ready';
  static const String statusOutForDelivery = 'out_for_delivery';
  static const String statusDelivered = 'delivered';
  static const String statusCancelled = 'cancelled';

  // User Roles
  static const String roleSuperAdmin = 'super_admin';
  static const String roleBusinessOwner = 'business_owner';
  static const String roleBranchManager = 'branch_manager';
  static const String roleReception = 'reception';
  static const String roleWasher = 'washer';
  static const String roleIronStaff = 'iron_staff';
  static const String rolePackingStaff = 'packing_staff';
  static const String roleDeliveryRider = 'delivery_rider';
  static const String roleCustomer = 'customer';

  // Payment Methods
  static const List<String> paymentMethods = [
    'Cash', 'Card', 'Stripe', 'JazzCash', 'EasyPaisa', 'Bank Transfer', 'Wallet',
  ];

  // Membership Tiers
  static const String tierSilver = 'Silver';
  static const String tierGold = 'Gold';
  static const String tierPlatinum = 'Platinum';

  // Service Types
  static const List<String> serviceTypes = [
    'Normal Wash', 'Premium Wash', 'Dry Cleaning', 'Steam Press', 'Iron',
    'Stain Removal', 'Shoe Cleaning', 'Bag Cleaning', 'Carpet Cleaning',
    'Curtain Cleaning', 'Blanket Cleaning', 'Hotel Laundry', 'Express Service',
    'Home Pickup', 'Home Delivery',
  ];

  // Garment Categories
  static const List<String> garmentCategories = [
    'Shirt', 'Pant', 'Suit', 'Coat', 'Jacket', 'Sweater', 'Dress', 'Abaya',
    'Saree', 'Blanket', 'Bedsheet', 'Curtain', 'Carpet', 'Shoes', 'Bag',
    'School Uniform', 'Hotel Linen', 'Restaurant Linen', 'Custom Item',
  ];

  // Priority Levels
  static const String priorityNormal = 'Normal';
  static const String priorityExpress = 'Express';
  static const String priorityUrgent = 'Urgent';

  // Duration
  static const Duration splashDuration = Duration(seconds: 3);
  static const Duration snackBarDuration = Duration(seconds: 3);
  static const Duration animationDuration = Duration(milliseconds: 300);
  static const Duration longAnimationDuration = Duration(milliseconds: 600);
}
