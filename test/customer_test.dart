import 'package:flutter_test/flutter_test.dart';
import 'package:laundrypro/features/customers/domain/entities/customer_entity.dart';

void main() {
  test('recording an order preserves the original customer and shop', () {
    final created = DateTime.utc(2026, 1, 1);
    final ordered = DateTime.utc(2026, 1, 3);
    final customer = CustomerEntity(
      id: 'buyer',
      businessId: 'shop',
      name: 'Test customer',
      createdAt: created,
    );
    final updated = customer.copyWith(lastOrderDate: ordered, totalOrders: 1);
    expect(customer.lastOrderDate, isNull);
    expect(updated.copyWith(name: 'New name').lastOrderDate, ordered);
    expect(updated.businessId, customer.businessId);
    expect(updated.createdAt, created);
  });
}
