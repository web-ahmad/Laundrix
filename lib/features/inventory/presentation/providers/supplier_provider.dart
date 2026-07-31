import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/supplier_entity.dart';

class SupplierRepository {
  SupplierRepository(this._ref);

  final Ref _ref;

  SupabaseClient get _client => Supabase.instance.client;
  String get _businessId => _ref.read(currentBusinessIdProvider);

  /// Suppliers apne balance ke saath.
  Future<List<SupplierEntity>> list() async {
    final rows = await _client
        .from('suppliers')
        .select()
        .eq('business_id', _businessId)
        .eq('is_active', true)
        .order('name');

    // Balance alag view se aata hai — ek hi baar sab utha kar map kar lete hain.
    Map<String, Map<String, dynamic>> balances = {};
    try {
      final balanceRows = await _client
          .from('supplier_balances')
          .select()
          .eq('business_id', _businessId);

      balances = {
        for (final row in balanceRows as List)
          row['supplier_id'].toString(): row as Map<String, dynamic>,
      };
    } catch (_) {
      // View na ho to suppliers phir bhi dikhne chahiyen.
    }

    return (rows as List)
        .map((e) => SupplierEntity.fromMap(
              e,
              balanceRow: balances[e['id'].toString()],
            ))
        .toList();
  }

  Future<String?> create({
    required String name,
    String? contactPerson,
    String? phone,
    String? whatsapp,
    String? email,
    String? address,
    String? paymentTerms,
    double openingBalance = 0,
    String? notes,
  }) async {
    try {
      await _client.from('suppliers').insert({
        'business_id': _businessId,
        'name': name.trim(),
        'contact_person': contactPerson,
        'phone': phone,
        'whatsapp': whatsapp ?? phone,
        'email': email,
        'address': address,
        'payment_terms': paymentTerms,
        'opening_balance': openingBalance,
        'notes': notes,
      });
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> update(SupplierEntity supplier) async {
    try {
      await _client.from('suppliers').update({
        'name': supplier.name,
        'contact_person': supplier.contactPerson,
        'phone': supplier.phone,
        'whatsapp': supplier.whatsapp,
        'email': supplier.email,
        'address': supplier.address,
        'payment_terms': supplier.paymentTerms,
        'notes': supplier.notes,
      }).eq('id', supplier.id);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deactivate(String id) async {
    try {
      await _client.from('suppliers').update({'is_active': false}).eq('id', id);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Vendor ko payment — expense bhi khud ban jata hai taake P&L sahi rahe.
  Future<String?> recordPayment({
    required String supplierId,
    required String supplierName,
    required double amount,
    String method = 'Cash',
    String? reference,
    String? note,
    String? poId,
  }) async {
    if (amount <= 0) return 'Amount 0 se zyada honi chahiye';

    try {
      await _client.from('supplier_payments').insert({
        'business_id': _businessId,
        'supplier_id': supplierId,
        'po_id': poId,
        'amount': amount,
        'method': method,
        'reference': reference,
        'note': note,
        'created_by': _ref.read(currentUserProvider)?.id,
      });

      await _client.from('expenses').insert({
        'business_id': _businessId,
        'branch_id': _ref.read(currentBranchIdProvider),
        'title': 'Vendor payment — $supplierName',
        'description': note,
        'category': 'Vendor Payment',
        'amount': amount,
        'payment_method': method,
        'supplier_id': supplierId,
        'created_by': _ref.read(currentUserProvider)?.id,
      });

      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // ── Purchase Orders ───────────────────────────────────────────────────────

  Future<List<PurchaseOrderEntity>> listPurchaseOrders() async {
    final data = await _client
        .from('purchase_orders')
        .select('*, suppliers(name), purchase_order_items(*)')
        .eq('business_id', _businessId)
        .order('created_at', ascending: false);

    return (data as List).map((e) => PurchaseOrderEntity.fromMap(e)).toList();
  }

  /// PO banata hai. `receiveNow` true ho to stock bhi turant barh jata hai.
  Future<String?> createPurchaseOrder({
    required String supplierId,
    required List<PurchaseOrderItem> items,
    DateTime? expectedDate,
    String? notes,
    bool receiveNow = false,
  }) async {
    if (items.isEmpty) return 'Kam se kam ek item add karein';

    try {
      final subtotal = items.fold(0.0, (sum, i) => sum + i.total);

      final po = await _client
          .from('purchase_orders')
          .insert({
            'business_id': _businessId,
            'branch_id': _ref.read(currentBranchIdProvider),
            'supplier_id': supplierId,
            'status': 'ordered',
            'expected_date': expectedDate?.toIso8601String(),
            'subtotal': subtotal,
            'total': subtotal,
            'notes': notes,
            'created_by': _ref.read(currentUserProvider)?.id,
          })
          .select()
          .single();

      final poId = po['id'].toString();

      await _client.from('purchase_order_items').insert(
            items
                .map((i) => {
                      'po_id': poId,
                      'item_id': i.itemId,
                      'name': i.name,
                      'quantity': i.quantity,
                      'unit_cost': i.unitCost,
                      'total': i.total,
                    })
                .toList(),
          );

      if (receiveNow) {
        final ok = await receivePurchaseOrder(poId);
        if (!ok) return 'PO ban gaya magar stock update nahi hua';
      }

      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Stock barhana DB function karta hai — ek transaction mein saari items.
  Future<bool> receivePurchaseOrder(String poId) async {
    try {
      final result = await _client
          .rpc('receive_purchase_order', params: {'p_po_id': poId});
      return result == true;
    } catch (_) {
      return false;
    }
  }

  Future<String?> cancelPurchaseOrder(String poId) async {
    try {
      await _client
          .from('purchase_orders')
          .update({'status': 'cancelled'}).eq('id', poId);
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}

final supplierRepositoryProvider =
    Provider<SupplierRepository>(SupplierRepository.new);

final supplierListProvider = FutureProvider<List<SupplierEntity>>((ref) {
  return ref.watch(supplierRepositoryProvider).list();
});

final purchaseOrderListProvider =
    FutureProvider<List<PurchaseOrderEntity>>((ref) {
  return ref.watch(supplierRepositoryProvider).listPurchaseOrders();
});

/// Kul vendor dues — finance dashboard ke liye.
final vendorDuesProvider = Provider<double>((ref) {
  return ref.watch(supplierListProvider).maybeWhen(
        data: (suppliers) => suppliers.fold(
            0.0, (sum, s) => sum + (s.balance > 0 ? s.balance : 0)),
        orElse: () => 0.0,
      );
});
