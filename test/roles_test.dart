import 'package:flutter_test/flutter_test.dart';
import 'package:laundrypro/features/auth/domain/entities/user_entity.dart';

void main() {
  test('each stored role returns to its dashboard', () {
    const routes = {
      'super_admin': '/super-admin',
      'business_owner': '/owner',
      'branch_manager': '/manager',
      'reception': '/reception',
      'washer': '/washer',
      'iron_staff': '/iron-staff',
      'packing_staff': '/packing',
      'delivery_rider': '/delivery',
      'customer': '/customer',
    };
    expect(UserRole.values.length, routes.length);
    for (final role in UserRole.values) {
      expect(UserRoleExtension.fromKey(role.key), role);
      expect(role.dashboardRoute, routes[role.key]);
    }
  });

  test('unknown role does not select a staff dashboard', () {
    expect(UserRoleExtension.fromKey('unknown'), UserRole.customer);
  });
}
