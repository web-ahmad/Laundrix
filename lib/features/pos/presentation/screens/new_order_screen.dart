// lib/features/pos/presentation/screens/new_order_screen.dart
//
// Multi-step order creation wizard:
//   Step 1: Select or create customer
//   Step 2: Add garments with services & pricing
//   Step 3: Order details (priority, delivery date, notes)
//   Step 4: Payment & confirm

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../shared/widgets/lp_image_picker.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../settings/presentation/providers/catalog_provider.dart';
import '../../../customers/domain/entities/customer_entity.dart';
import '../../../customers/presentation/providers/customer_provider.dart';
import '../../../orders/domain/entities/order_entity.dart';
import '../../../orders/presentation/providers/order_provider.dart';
import '../../../employees/presentation/providers/employee_provider.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../businesses/domain/entities/business_entity.dart';
import '../../../businesses/presentation/providers/business_provider.dart';

class NewOrderScreen extends ConsumerStatefulWidget {
  const NewOrderScreen({super.key});

  @override
  ConsumerState<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends ConsumerState<NewOrderScreen> {
  int _step = 0;
  final PageController _pageCtrl = PageController();

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _goToStep(int step) {
    setState(() => _step = step);
    _pageCtrl.animateToPage(
      step,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  Future<bool> _validateStep() async {
    final cart = ref.read(cartProvider);
    switch (_step) {
      case 0:
        if (cart.customer == null) {
          _showError('Please select or add a customer first');
          return false;
        }
        return true;
      case 1:
        if (cart.items.isEmpty) {
          _showError('Please add at least one garment');
          return false;
        }
        return true;
      case 2:
        return true;
      case 3:
        return true;
      default:
        return true;
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _placeOrder() async {
    final cart = ref.read(cartProvider);
    final order = await ref.read(orderListProvider.notifier).createOrder(cart);
    ref.read(cartProvider.notifier).clearCart();

    if (!mounted) return;

    if (order != null) {
      ref.read(cartProvider.notifier).clear();
      context.pushReplacement('/order/${order.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cart = ref.watch(cartProvider);

    final steps = ['Customer', 'Garments', 'Details', 'Payment'];

    return Scaffold(
      body: Column(
        children: [
          // Header + step indicator
          Container(
            padding: EdgeInsets.fromLTRB(
                20, MediaQuery.of(context).padding.top + 12, 20, 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primaryDark],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (_step > 0) {
                          _goToStep(_step - 1);
                        } else {
                          ref.read(cartProvider.notifier).clearCart();
                          context.pop();
                        }
                      },
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white, size: 16),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('New Laundry Order',
                              style: AppTextStyles.titleMedium
                                  .copyWith(color: Colors.white)),
                          Text('Step ${_step + 1} of ${steps.length}',
                              style: AppTextStyles.bodySmall.copyWith(
                                  color: Colors.white.withValues(alpha: 0.75))),
                        ],
                      ),
                    ),
                    // Cart item count badge
                    if (cart.totalItems > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.shopping_bag_rounded,
                                color: Colors.white, size: 14),
                            const SizedBox(width: 4),
                            Text('${cart.totalItems} items',
                                style: AppTextStyles.labelSmall
                                    .copyWith(color: Colors.white)),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                // Progress steps
                Row(
                  children: steps.asMap().entries.map((e) {
                    final isActive = _step == e.key;
                    final isDone = _step > e.key;
                    return Expanded(
                      child: Row(
                        children: [
                          Column(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: isDone
                                      ? Colors.white
                                      : isActive
                                          ? Colors.white
                                          : Colors.white.withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: isDone
                                      ? const Icon(Icons.check_rounded,
                                          color: AppColors.primary, size: 16)
                                      : Text(
                                          '${e.key + 1}',
                                          style: AppTextStyles.labelSmall.copyWith(
                                            color: isActive
                                                ? AppColors.primary
                                                : Colors.white.withValues(alpha: 0.6),
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                e.value,
                                style: AppTextStyles.badge.copyWith(
                                  color: isActive || isDone
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.5),
                                ),
                              ),
                            ],
                          ),
                          if (e.key < steps.length - 1)
                            Expanded(
                              child: Container(
                                height: 2,
                                margin: const EdgeInsets.only(bottom: 18),
                                color: _step > e.key
                                    ? Colors.white.withValues(alpha: 0.7)
                                    : Colors.white.withValues(alpha: 0.2),
                              ),
                            ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          // Step pages
          Expanded(
            child: PageView(
              controller: _pageCtrl,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _Step1Customer(isDark: isDark),
                _Step2Garments(isDark: isDark),
                _Step3Details(isDark: isDark),
                _Step4Payment(isDark: isDark),
              ],
            ),
          ),

          // Bottom nav
          Container(
            padding: EdgeInsets.fromLTRB(
                20, 12, 20, MediaQuery.of(context).padding.bottom + 12),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              border: Border(
                  top: BorderSide(
                      color: isDark
                          ? AppColors.borderDark
                          : AppColors.borderLight)),
            ),
            child: Column(
              children: [
                // Order total summary
                if (cart.items.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Order Total:',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          )),
                      Text(
                        'Rs. ${cart.totalAmount.toStringAsFixed(0)}',
                        style: AppTextStyles.titleMedium
                            .copyWith(color: AppColors.primary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                LPButton(
                  label: _step == 3 ? 'Place Order & Generate Receipt' : 'Continue',
                  prefixIcon: _step == 3
                      ? Icons.check_circle_rounded
                      : Icons.arrow_forward_rounded,
                  isLoading:
                      ref.watch(orderListProvider).isLoading,
                  onPressed: () async {
                    final valid = await _validateStep();
                    if (!valid) return;
                    if (_step == 3) {
                      await _placeOrder();
                    } else {
                      _goToStep(_step + 1);
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Step 1: Customer Selection ───────────────────────────────────────────────

class _Step1Customer extends ConsumerStatefulWidget {
  final bool isDark;
  const _Step1Customer({required this.isDark});

  @override
  ConsumerState<_Step1Customer> createState() => _Step1CustomerState();
}

class _Step1CustomerState extends ConsumerState<_Step1Customer> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final custState = ref.watch(customerProvider);
    final cart = ref.watch(cartProvider);
    final customers = custState.filtered;

    return Column(
      children: [
        // Selected customer card
        if (cart.customer != null) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: _SelectedCustomerCard(
              customer: cart.customer!,
              isDark: widget.isDark,
              onRemove: () => ref.read(cartProvider.notifier).setCustomer(null),
            ),
          ),
        ],

        // Search
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (q) =>
                      ref.read(customerProvider.notifier).setSearch(q),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: widget.isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search customer...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    filled: true,
                    fillColor: widget.isDark
                        ? AppColors.surfaceDark
                        : AppColors.surfaceLight,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: widget.isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight),
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () async {
                  final newCustomer = await context.push('/customers/add');
                  if (newCustomer != null && newCustomer is CustomerEntity) {
                    ref.read(cartProvider.notifier).setCustomer(newCustomer);
                  }
                },
                child: Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.person_add_rounded,
                      color: Colors.white, size: 22),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        // Customer list
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: customers.length,
            itemBuilder: (context, i) {
              final c = customers[i];
              final isSelected = cart.customer?.id == c.id;
              return _CustomerPickerTile(
                customer: c,
                isSelected: isSelected,
                isDark: widget.isDark,
                onTap: () {
                  ref.read(cartProvider.notifier).setCustomer(c);
                },
              ).animate().fadeIn(delay: Duration(milliseconds: i * 50)).slideY(begin: 0.1);
            },
          ),
        ),
      ],
    );
  }
}

class _SelectedCustomerCard extends StatelessWidget {
  final CustomerEntity customer;
  final bool isDark;
  final VoidCallback onRemove;

  const _SelectedCustomerCard({
    required this.customer,
    required this.isDark,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.1),
            AppColors.primary.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                customer.name[0].toUpperCase(),
                style: AppTextStyles.titleLarge
                    .copyWith(color: Colors.white, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('✓ Selected',
                        style: AppTextStyles.badge.copyWith(
                          color: AppColors.primary,
                          letterSpacing: 0.5,
                        )),
                  ],
                ),
                Text(
                  customer.name,
                  style: AppTextStyles.titleSmall.copyWith(
                    color:
                        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                ),
                Text(
                  customer.phone ?? '',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: const Icon(Icons.close_rounded, size: 18),
            color: AppColors.textTertiaryLight,
          ),
        ],
      ),
    ).animate().fadeIn().scale(begin: const Offset(0.95, 0.95));
  }
}

class _CustomerPickerTile extends StatelessWidget {
  final CustomerEntity customer;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _CustomerPickerTile({
    required this.customer,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.08)
              : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary
                    : AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  customer.name[0].toUpperCase(),
                  style: AppTextStyles.titleSmall.copyWith(
                    color: isSelected ? Colors.white : AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customer.name,
                    style: AppTextStyles.titleSmall.copyWith(
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    ),
                  ),
                  Text(
                    customer.phone ?? '',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle_rounded,
                  color: AppColors.primary, size: 20),
          ],
        ),
      ),
    );
  }
}

// ─── Step 2: Add Garments ─────────────────────────────────────────────────────

class _Step2Garments extends ConsumerStatefulWidget {
  final bool isDark;
  const _Step2Garments({required this.isDark});

  @override
  ConsumerState<_Step2Garments> createState() => _Step2GarmentsState();
}

class _Step2GarmentsState extends ConsumerState<_Step2Garments> {
  String? _selectedCategoryId;
  String? _selectedItemId;
  double _unitPrice = 0;
  File? _itemImage;

  void _addItem() {
    if (_selectedCategoryId == null || _selectedItemId == null) return;
    
    final catName = ref.read(catalogProvider).categories.firstWhere((c) => c.id == _selectedCategoryId).name;
    final itemName = ref.read(catalogProvider).items.firstWhere((i) => i.id == _selectedItemId).name;

    final item = CartItem(
      id: const Uuid().v4(),
      category: catName,     
      serviceType: itemName,   
      quantity: 1,
      unitPrice: _unitPrice,
      beforePhotoPath: _itemImage?.path,
    );
    ref.read(cartProvider.notifier).addItem(item);
    setState(() => _itemImage = null);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$catName ($itemName) added to order'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final catalogState = ref.watch(catalogProvider);
    final branchId = ref.watch(currentBranchIdProvider);

    if (catalogState.isLoading && catalogState.categories.isEmpty) {
      return const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));
    }

    if (catalogState.categories.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: Text('No categories found. Please setup Catalog in Settings.'),
        ),
      );
    }

    // Default category selection
    if (_selectedCategoryId == null || !catalogState.categories.any((c) => c.id == _selectedCategoryId)) {
      _selectedCategoryId = catalogState.categories.first.id;
    }

    // Default item selection
    final itemsForCategory = catalogState.items.where((i) => i.categoryId == _selectedCategoryId).toList();
    if (_selectedItemId == null || !itemsForCategory.any((i) => i.id == _selectedItemId)) {
      if (itemsForCategory.isNotEmpty) {
        _selectedItemId = itemsForCategory.first.id;
        final priceObj = catalogState.branchPrices.where((p) => p.branchId == branchId && p.itemId == _selectedItemId).firstOrNull;
        _unitPrice = priceObj?.price ?? 0;
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Garment picker
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: widget.isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: widget.isDark ? AppColors.borderDark : AppColors.borderLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Select Category & Item',
                    style: AppTextStyles.cardTitle.copyWith(
                      color: widget.isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    )),
                const SizedBox(height: 16),

                // Category selector
                Text('Category (e.g. Wash & Iron, Dry Clean)',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: widget.isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    )),
                const SizedBox(height: 8),
                SizedBox(
                  height: 38,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: catalogState.categories.length,
                    itemBuilder: (context, i) {
                      final cat = catalogState.categories[i];
                      final selected = _selectedCategoryId == cat.id;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedCategoryId = cat.id;
                            // Reset selected service when category changes
                            final newItems = catalogState.items.where((e) => e.categoryId == cat.id).toList();
                            if (newItems.isNotEmpty) {
                              _selectedItemId = newItems.first.id;
                              final priceObj = catalogState.branchPrices.where((p) => p.branchId == branchId && p.itemId == _selectedItemId).firstOrNull;
                              _unitPrice = priceObj?.price ?? 0;
                            } else {
                              _selectedItemId = null;
                              _unitPrice = 0;
                            }
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: selected ? AppColors.primary : (widget.isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected ? AppColors.primary : (widget.isDark ? AppColors.borderDark : AppColors.borderLight),
                            ),
                          ),
                          child: Text(
                            cat.name,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: selected ? Colors.white : (widget.isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 16),

                // Service type / Item Name
                Text('Item / Service',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: widget.isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    )),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _selectedItemId,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: widget.isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: widget.isDark ? AppColors.borderDark : AppColors.borderLight),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: widget.isDark ? AppColors.borderDark : AppColors.borderLight),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                  items: itemsForCategory
                      .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _selectedItemId = v;
                        final priceObj = catalogState.branchPrices.where((p) => p.branchId == branchId && p.itemId == _selectedItemId).firstOrNull;
                        _unitPrice = priceObj?.price ?? 0;
                      });
                    }
                  },
                ),

                const SizedBox(height: 16),

                // Item Image
                Text('Item Photo (Optional)',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: widget.isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    )),
                const SizedBox(height: 8),
                LPImagePicker(
                  onImageSelected: (file) => setState(() => _itemImage = file),
                  initialImage: _itemImage,
                ),

                const SizedBox(height: 16),

                // Unit price
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Unit Price (Rs.)',
                              style: AppTextStyles.labelMedium.copyWith(
                                color: widget.isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                              )),
                          const SizedBox(height: 8),
                          TextFormField(
                            key: ValueKey(_unitPrice), // Force update when unitPrice changes
                            initialValue: _unitPrice.toStringAsFixed(0),
                            keyboardType: TextInputType.number,
                            style: AppTextStyles.titleMedium.copyWith(
                              color: widget.isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                            ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: widget.isDark
                                  ? AppColors.surfaceDark2
                                  : AppColors.surfaceLight2,
                              prefixText: 'Rs. ',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                    color: widget.isDark
                                        ? AppColors.borderDark
                                        : AppColors.borderLight),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                            ),
                            onChanged: (v) =>
                                setState(() => _unitPrice = double.tryParse(v) ?? _unitPrice),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Quick add',
                            style: AppTextStyles.labelMedium.copyWith(
                              color: widget.isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            )),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: _addItem,
                          child: Container(
                            height: 48,
                            width: 120,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppColors.primary, AppColors.primaryDark],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                )
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.add_rounded,
                                    color: Colors.white, size: 18),
                                const SizedBox(width: 4),
                                Text('Add',
                                    style: AppTextStyles.labelMedium
                                        .copyWith(color: Colors.white)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ).animate().fadeIn(delay: 100.ms),

          const SizedBox(height: 24),
          
          // AI Smart Suggestions
          if (cart.items.isNotEmpty) ...[
            Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, color: AppColors.memberGold, size: 18),
                const SizedBox(width: 8),
                Text('Smart Add-ons',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: AppColors.memberGold,
                      fontWeight: FontWeight.bold,
                    )),
              ],
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildSmartSuggestion(context, 'Stain Removal', 'Rs. 150', Icons.cleaning_services_rounded, () {
                    ref.read(cartProvider.notifier).addItem(CartItem(
                      id: const Uuid().v4(),
                      category: 'Add-on',
                      serviceType: 'Stain Removal',
                      unitPrice: 150.0,
                    ));
                  }),
                  const SizedBox(width: 12),
                  _buildSmartSuggestion(context, 'Premium Hanger', 'Rs. 50', Icons.checkroom_rounded, () {
                    ref.read(cartProvider.notifier).addItem(CartItem(
                      id: const Uuid().v4(),
                      category: 'Add-on',
                      serviceType: 'Premium Hanger',
                      unitPrice: 50.0,
                    ));
                  }),
                  const SizedBox(width: 12),
                  _buildSmartSuggestion(context, 'Fabric Softener', 'Rs. 80', Icons.water_drop_rounded, () {
                    ref.read(cartProvider.notifier).addItem(CartItem(
                      id: const Uuid().v4(),
                      category: 'Add-on',
                      serviceType: 'Fabric Softener',
                      unitPrice: 80.0,
                    ));
                  }),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Cart items
          if (cart.items.isNotEmpty) ...[
            Row(
              children: [
                Text('Order Items (${cart.totalItems})',
                    style: AppTextStyles.cardTitle.copyWith(
                      color: widget.isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    )),
                const Spacer(),
                Text('Total: Rs. ${cart.subtotal.toStringAsFixed(0)}',
                    style: AppTextStyles.titleSmall
                        .copyWith(color: AppColors.primary)),
              ],
            ),
            const SizedBox(height: 12),
            ...cart.items.asMap().entries.map(
              (entry) => _CartItemRow(
                item: entry.value,
                isDark: widget.isDark,
                index: entry.key,
              ).animate().fadeIn(delay: Duration(milliseconds: entry.key * 60 + 200)),
            ),
          ] else
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(
                      Icons.add_shopping_cart_rounded,
                      size: 56,
                      color: (widget.isDark
                              ? AppColors.textTertiaryDark
                              : AppColors.textTertiaryLight)
                          .withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 12),
                    Text('No items added yet',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: widget.isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        )),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSmartSuggestion(BuildContext context, String title, String price, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.memberGold.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.memberGold.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AppColors.memberGold),
            const SizedBox(width: 6),
            Text(title, style: AppTextStyles.labelMedium.copyWith(color: AppColors.memberGold)),
            const SizedBox(width: 6),
            Text('+$price', style: AppTextStyles.labelSmall.copyWith(color: AppColors.memberGold, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

class _CartItemRow extends ConsumerWidget {
  final CartItem item;
  final bool isDark;
  final int index;

  const _CartItemRow({
    required this.item,
    required this.isDark,
    required this.index,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.hasDamage
              ? AppColors.error.withValues(alpha: 0.4)
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  image: item.beforePhotoPath != null
                      ? DecorationImage(
                          image: FileImage(File(item.beforePhotoPath!)),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: item.beforePhotoPath == null
                    ? const Icon(Icons.local_laundry_service_rounded,
                        color: AppColors.primary, size: 18)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.category,
                        style: AppTextStyles.titleSmall.copyWith(
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        )),
                    Text(item.serviceType,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        )),
                  ],
                ),
              ),
              // Quantity stepper
              Row(
                children: [
                  _QtyButton(
                    icon: Icons.remove_rounded,
                    onTap: () => ref
                        .read(cartProvider.notifier)
                        .updateItemQty(item.id, item.quantity - 1),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text('${item.quantity}',
                        style: AppTextStyles.titleSmall.copyWith(
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        )),
                  ),
                  _QtyButton(
                    icon: Icons.add_rounded,
                    onTap: () => ref
                        .read(cartProvider.notifier)
                        .updateItemQty(item.id, item.quantity + 1),
                  ),
                ],
              ),
              const SizedBox(width: 10),
              Text('Rs. ${item.totalPrice.toStringAsFixed(0)}',
                  style: AppTextStyles.titleSmall
                      .copyWith(color: AppColors.primary)),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () =>
                    ref.read(cartProvider.notifier).removeItem(item.id),
                child: const Icon(Icons.delete_outline_rounded,
                    color: AppColors.error, size: 18),
              ),
            ],
          ),
          // Damage indicator
          if (item.hasDamage) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded,
                      color: AppColors.error, size: 14),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Damage noted: ${item.damageNotes}',
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.error),
                    ),
                  ),
                ],
              ),
            ),
          ],
          // Damage button
          const SizedBox(height: 6),
          Row(
            children: [
              GestureDetector(
                onTap: () => _showDamageDialog(context, ref),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.report_problem_outlined,
                          color: AppColors.warning, size: 12),
                      const SizedBox(width: 4),
                      Text(item.hasDamage ? 'Edit Damage' : 'Mark Damage',
                          style: AppTextStyles.badge.copyWith(
                              color: AppColors.warning)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showDamageDialog(BuildContext context, WidgetRef ref) {
    final ctrl = TextEditingController(text: item.damageNotes);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded,
                color: AppColors.warning, size: 20),
            const SizedBox(width: 8),
            Text('Mark Damage — ${item.category}',
                style: AppTextStyles.titleSmall),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Describe the pre-existing damage to this garment:',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondaryLight,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'e.g. Torn sleeve, missing button, stain on collar...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          if (item.hasDamage)
            TextButton(
              onPressed: () {
                ref.read(cartProvider.notifier).clearDamage(item.id);
                Navigator.pop(ctx);
              },
              child: const Text('Clear Damage',
                  style: TextStyle(color: AppColors.error)),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (ctrl.text.isNotEmpty) {
                ref.read(cartProvider.notifier).markDamage(item.id, ctrl.text);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _QtyButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
        child: Icon(icon, size: 14,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
      ),
    );
  }

}

// ─── Step 3: Order Details ────────────────────────────────────────────────────

class _Step3Details extends ConsumerStatefulWidget {
  final bool isDark;
  const _Step3Details({required this.isDark});

  @override
  ConsumerState<_Step3Details> createState() => _Step3DetailsState();
}

class _Step3DetailsState extends ConsumerState<_Step3Details> {
  final _notesCtrl = TextEditingController();
  final _discountCtrl = TextEditingController(text: '0');

  @override
  void dispose() {
    _notesCtrl.dispose();
    _discountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final isDark = widget.isDark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Priority selector
          _sectionCard(
            isDark: isDark,
            title: 'Order Priority',
            icon: Icons.priority_high_rounded,
            iconColor: AppColors.warning,
            child: Row(
              children: OrderPriority.values.map((p) {
                final isSelected = cart.priority == p;
                Color color;
                switch (p) {
                  case OrderPriority.express:
                    color = AppColors.warning;
                    break;
                  case OrderPriority.urgent:
                    color = AppColors.error;
                    break;
                  default:
                    color = AppColors.success;
                }
                return Expanded(
                  child: GestureDetector(
                    onTap: () =>
                        ref.read(cartProvider.notifier).setPriority(p),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? color.withValues(alpha: 0.12)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected ? color : (isDark ? AppColors.borderDark : AppColors.borderLight),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            p == OrderPriority.urgent
                                ? Icons.emergency_rounded
                                : p == OrderPriority.express
                                    ? Icons.flash_on_rounded
                                    : Icons.check_circle_outlined,
                            color: isSelected ? color : (isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight),
                            size: 20,
                          ),
                          const SizedBox(height: 4),
                          Text(p.label,
                              style: AppTextStyles.labelSmall.copyWith(
                                color: isSelected ? color : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              )),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ).animate().fadeIn(delay: 100.ms),

          const SizedBox(height: 16),

          // Assign Initial Staff
          _sectionCard(
            isDark: isDark,
            title: 'Assign Initial Staff (Optional)',
            icon: Icons.person_add_alt_1_rounded,
            iconColor: AppColors.roleWasher,
            child: Consumer(
              builder: (context, ref, child) {
                final employeeState = ref.watch(employeeListProvider);
                final eligibleStaff = employeeState.employees.where((e) {
                  return e.role != UserRole.customer && e.role != UserRole.superAdmin;
                }).toList();

                if (employeeState.isLoading && eligibleStaff.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                if (eligibleStaff.isEmpty) {
                  return Text(
                    'No washers or drivers available to assign.',
                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.error),
                  );
                }

                return DropdownButtonFormField<String>(
                  initialValue: cart.assignedStaffId,
                  hint: Text('Select Staff', style: AppTextStyles.bodyMedium),
                  dropdownColor: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                  items: [
                    const DropdownMenuItem<String>(
                      value: null,
                      child: Text('Unassigned (Open Queue)'),
                    ),
                    ...eligibleStaff.map((staff) {
                      return DropdownMenuItem<String>(
                        value: staff.id,
                        child: Text('${staff.name} (${staff.role.displayName})'),
                      );
                    }),
                  ],
                  onChanged: (val) {
                    if (val == null) {
                      ref.read(cartProvider.notifier).setAssignedStaff(null, null);
                    } else {
                      final s = eligibleStaff.firstWhere((e) => e.id == val);
                      ref.read(cartProvider.notifier).setAssignedStaff(s.id, s.name);
                    }
                  },
                );
              },
            ),
          ).animate().fadeIn(delay: 150.ms),

          const SizedBox(height: 16),

          // Delivery date
          _sectionCard(
            isDark: isDark,
            title: 'Expected Delivery',
            icon: Icons.calendar_today_rounded,
            iconColor: AppColors.primary,
            child: GestureDetector(
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now().add(const Duration(days: 1)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 30)),
                );
                if (date != null) {
                  ref.read(cartProvider.notifier).setDeliveryDate(date);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: isDark ? AppColors.borderDark : AppColors.borderLight),
                ),
                child: Row(
                  children: [
                    Icon(Icons.event_rounded,
                        color: AppColors.primary, size: 18),
                    const SizedBox(width: 10),
                    Text(
                      cart.deliveryDate == null
                          ? 'Tap to select delivery date'
                          : DateFormat('EEEE, d MMM yyyy')
                              .format(cart.deliveryDate!),
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: cart.deliveryDate == null
                            ? (isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight)
                            : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.chevron_right_rounded,
                        color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
                        size: 18),
                  ],
                ),
              ),
            ),
          ).animate().fadeIn(delay: 200.ms),

          const SizedBox(height: 16),

          // Discount
          _sectionCard(
            isDark: isDark,
            title: 'Discount',
            icon: Icons.local_offer_rounded,
            iconColor: AppColors.success,
            child: Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _discountCtrl,
                    keyboardType: TextInputType.number,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    ),
                    decoration: InputDecoration(
                      prefixText: 'Rs. ',
                      hintText: '0',
                      filled: true,
                      fillColor: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                            color: isDark ? AppColors.borderDark : AppColors.borderLight),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    ),
                    onChanged: (v) {
                      final d = double.tryParse(v) ?? 0;
                      ref.read(cartProvider.notifier).setDiscount(d);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('After Discount',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        )),
                    Text(
                      'Rs. ${cart.totalAmount.toStringAsFixed(0)}',
                      style: AppTextStyles.titleMedium.copyWith(
                          color: AppColors.primary),
                    ),
                  ],
                ),
              ],
            ),
          ).animate().fadeIn(delay: 300.ms),

          const SizedBox(height: 16),

          // Notes
          _sectionCard(
            isDark: isDark,
            title: 'Special Instructions',
            icon: Icons.note_alt_outlined,
            iconColor: AppColors.accent,
            child: TextField(
              controller: _notesCtrl,
              maxLines: 3,
              style: AppTextStyles.bodyMedium.copyWith(
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
              decoration: InputDecoration(
                hintText: 'Any special care instructions for this order...',
                hintStyle: AppTextStyles.bodyMedium.copyWith(
                  color: isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight,
                ),
                filled: true,
                fillColor: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                      color: isDark ? AppColors.borderDark : AppColors.borderLight),
                ),
                contentPadding: const EdgeInsets.all(14),
              ),
              onChanged: (v) => ref.read(cartProvider.notifier).setNotes(v),
            ),
          ).animate().fadeIn(delay: 400.ms),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required bool isDark,
    required String title,
    required IconData icon,
    required Color iconColor,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 16),
              const SizedBox(width: 6),
              Text(
                title,
                style: AppTextStyles.cardTitle.copyWith(
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

// ─── Step 4: Payment ──────────────────────────────────────────────────────────

class _Step4Payment extends ConsumerStatefulWidget {
  final bool isDark;
  const _Step4Payment({required this.isDark});

  @override
  ConsumerState<_Step4Payment> createState() => _Step4PaymentState();
}

class _Step4PaymentState extends ConsumerState<_Step4Payment> {
  final _amountCtrl = TextEditingController();
  final _couponCtrl = TextEditingController();

  bool _splitMode = false;
  bool _checkingCoupon = false;
  String? _couponError;

  // Split mode ke liye
  String _splitMethod = 'Cash';
  final _splitAmountCtrl = TextEditingController();

  static const List<Map<String, dynamic>> _paymentMethods = [
    {'label': 'Cash', 'icon': Icons.money_rounded, 'color': AppColors.success},
    {'label': 'Card', 'icon': Icons.credit_card_rounded, 'color': AppColors.primary},
    {'label': 'JazzCash', 'icon': Icons.account_balance_wallet_rounded, 'color': Color(0xFFD62B1F)},
    {'label': 'EasyPaisa', 'icon': Icons.account_balance_wallet_rounded, 'color': Color(0xFF4CAF50)},
    {'label': 'Bank Transfer', 'icon': Icons.account_balance_rounded, 'color': Color(0xFF6366F1)},
    {'label': 'Credit', 'icon': Icons.pending_actions_rounded, 'color': AppColors.warning},
  ];

  @override
  void dispose() {
    _amountCtrl.dispose();
    _couponCtrl.dispose();
    _splitAmountCtrl.dispose();
    super.dispose();
  }

  Future<void> _applyCoupon() async {
    setState(() {
      _checkingCoupon = true;
      _couponError = null;
    });

    final error = await ref
        .read(cartProvider.notifier)
        .applyCoupon(_couponCtrl.text);

    if (!mounted) return;
    setState(() {
      _checkingCoupon = false;
      _couponError = error;
    });

    if (error == null) _couponCtrl.clear();
  }

  void _addSplitPayment() {
    final amount = double.tryParse(_splitAmountCtrl.text) ?? 0;
    if (amount <= 0) return;
    ref.read(cartProvider.notifier).addPayment(_splitMethod, amount);
    _splitAmountCtrl.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final business = ref.watch(businessSettingsProvider);
    final isDark = widget.isDark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSummaryCard(cart, business, isDark),
          const SizedBox(height: 20),
          _buildCouponCard(cart, isDark),
          const SizedBox(height: 20),

          // ── Payment method ────────────────────────────────────────────
          Row(
            children: [
              Text('Payment Method',
                  style: AppTextStyles.cardTitle.copyWith(
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  )),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  setState(() => _splitMode = !_splitMode);
                  // Mode badalte waqt purani lines saaf — warna dono modes
                  // ki raqamain jama ho kar ghalat total banati hain.
                  ref.read(cartProvider.notifier).clearPayments();
                  _amountCtrl.clear();
                  _splitAmountCtrl.clear();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _splitMode
                        ? AppColors.primary.withValues(alpha: 0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _splitMode
                          ? AppColors.primary
                          : (isDark ? AppColors.borderDark : AppColors.borderLight),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.call_split_rounded,
                          size: 14,
                          color: _splitMode
                              ? AppColors.primary
                              : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight)),
                      const SizedBox(width: 5),
                      Text('Split',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: _splitMode
                                ? AppColors.primary
                                : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                          )),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          _buildMethodGrid(cart, isDark),

          const SizedBox(height: 20),

          if (_splitMode)
            _buildSplitPaymentCard(cart, isDark)
          else
            _buildSingleAmountCard(cart, isDark),
        ],
      ),
    );
  }

  // ── Order summary (discount breakdown ke saath) ───────────────────────────
  Widget _buildSummaryCard(CartState cart, BusinessEntity business, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary.withValues(alpha: 0.08),
            AppColors.primary.withValues(alpha: 0.03),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Order Summary',
              style: AppTextStyles.cardTitle.copyWith(
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              )),
          const SizedBox(height: 14),
          _summaryRow('Customer', cart.customer?.name ?? '—', isDark),
          _summaryRow('Items', '${cart.totalItems} garments', isDark),
          _summaryRow('Priority', cart.priority.label, isDark),
          if (cart.deliveryDate != null)
            _summaryRow('Delivery',
                DateFormat('d MMM yyyy').format(cart.deliveryDate!), isDark),
          const Divider(height: 20),
          _summaryRow('Subtotal', 'Rs. ${cart.subtotal.toStringAsFixed(0)}', isDark),

          if (cart.membershipDiscount > 0)
            _summaryRow(
                '${cart.customer?.membershipTier.label ?? 'Member'} discount '
                '(${cart.membershipPercent.toStringAsFixed(0)}%)',
                '- Rs. ${cart.membershipDiscount.toStringAsFixed(0)}',
                isDark,
                valueColor: AppColors.memberGold),

          if (cart.couponDiscount > 0)
            _summaryRow('Coupon (${cart.coupon?.code ?? ''})',
                '- Rs. ${cart.couponDiscount.toStringAsFixed(0)}', isDark,
                valueColor: AppColors.success),

          if (cart.manualDiscount > 0)
            _summaryRow('Discount',
                '- Rs. ${cart.manualDiscount.toStringAsFixed(0)}', isDark,
                valueColor: AppColors.success),

          if (cart.taxPercent > 0)
            _summaryRow(
                '${business.taxLabel} (${cart.taxPercent.toStringAsFixed(cart.taxPercent.truncateToDouble() == cart.taxPercent ? 0 : 1)}%)',
                'Rs. ${cart.taxAmount.toStringAsFixed(0)}',
                isDark),

          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('TOTAL',
                  style: AppTextStyles.titleSmall.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  )),
              Text('Rs. ${cart.totalAmount.toStringAsFixed(0)}',
                  style: AppTextStyles.headlineSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  )),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(delay: 100.ms);
  }

  // ── Coupon ────────────────────────────────────────────────────────────────
  Widget _buildCouponCard(CartState cart, bool isDark) {
    final applied = cart.coupon;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: applied != null
              ? AppColors.success.withValues(alpha: 0.4)
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_offer_rounded,
                  size: 16,
                  color: applied != null ? AppColors.success : AppColors.primary),
              const SizedBox(width: 8),
              Text('Coupon',
                  style: AppTextStyles.cardTitle.copyWith(
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  )),
            ],
          ),
          const SizedBox(height: 12),

          if (applied != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded,
                      color: AppColors.success, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(applied.code.toUpperCase(),
                            style: AppTextStyles.labelMedium
                                .copyWith(color: AppColors.success)),
                        Text(
                            '${applied.label} · Rs. ${cart.couponDiscount.toStringAsFixed(0)} saved',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            )),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    color: AppColors.error,
                    onPressed: () {
                      ref.read(cartProvider.notifier).removeCoupon();
                      setState(() => _couponError = null);
                    },
                  ),
                ],
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _couponCtrl,
                    textCapitalization: TextCapitalization.characters,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Coupon code',
                      isDense: true,
                      filled: true,
                      fillColor: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
                      errorText: _couponError,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                            color: isDark ? AppColors.borderDark : AppColors.borderLight),
                      ),
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    onSubmitted: (_) => _applyCoupon(),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: _checkingCoupon ? null : _applyCoupon,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _checkingCoupon
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Apply'),
                  ),
                ),
              ],
            ),
        ],
      ),
    ).animate().fadeIn(delay: 150.ms);
  }

  // ── Payment method grid ───────────────────────────────────────────────────
  Widget _buildMethodGrid(CartState cart, bool isDark) {
    final selected = _splitMode ? _splitMethod : cart.paymentMethod;

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.3,
      children: _paymentMethods.map((m) {
        final label = m['label'] as String;
        final isSelected = selected == label;
        final color = m['color'] as Color;
        return GestureDetector(
          onTap: () {
            if (_splitMode) {
              setState(() => _splitMethod = label);
            } else {
              ref.read(cartProvider.notifier).setSinglePayment(
                    label,
                    double.tryParse(_amountCtrl.text) ?? 0,
                  );
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: isSelected
                  ? color.withValues(alpha: 0.1)
                  : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? color
                    : (isDark ? AppColors.borderDark : AppColors.borderLight),
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(m['icon'] as IconData,
                    color: isSelected
                        ? color
                        : (isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight),
                    size: 22),
                const SizedBox(height: 5),
                Text(label,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: isSelected
                          ? color
                          : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    )),
              ],
            ),
          ),
        );
      }).toList(),
    ).animate().fadeIn(delay: 200.ms);
  }

  // ── Single payment ────────────────────────────────────────────────────────
  Widget _buildSingleAmountCard(CartState cart, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Amount Received',
              style: AppTextStyles.cardTitle.copyWith(
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              )),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _amountCtrl,
                  keyboardType: TextInputType.number,
                  style: AppTextStyles.titleLarge.copyWith(
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: InputDecoration(
                    prefixText: 'Rs. ',
                    hintText: cart.totalAmount.toStringAsFixed(0),
                    filled: true,
                    fillColor: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: isDark ? AppColors.borderDark : AppColors.borderLight),
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                  onChanged: (v) {
                    ref.read(cartProvider.notifier).setSinglePayment(
                          cart.paymentMethod ?? 'Cash',
                          double.tryParse(v) ?? 0,
                        );
                  },
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: () {
                  _amountCtrl.text = cart.totalAmount.toStringAsFixed(0);
                  ref.read(cartProvider.notifier).setSinglePayment(
                        cart.paymentMethod ?? 'Cash',
                        cart.totalAmount,
                      );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                  ),
                  child: Text('Full Pay',
                      style: AppTextStyles.labelSmall
                          .copyWith(color: AppColors.success)),
                ),
              ),
            ],
          ),
          if (cart.amountPaid > 0) ...[
            const SizedBox(height: 12),
            _buildBalanceChip(cart, isDark),
          ],
        ],
      ),
    ).animate().fadeIn(delay: 300.ms);
  }

  // ── Split payment ─────────────────────────────────────────────────────────
  Widget _buildSplitPaymentCard(CartState cart, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Split Payment',
              style: AppTextStyles.cardTitle.copyWith(
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              )),
          const SizedBox(height: 4),
          Text('Method chun kar raqam add karein — jitni lines chahein.',
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              )),
          const SizedBox(height: 12),

          // Already added lines
          ...cart.payments.asMap().entries.map((entry) {
            final index = entry.key;
            final payment = entry.value;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.payments_rounded,
                      size: 16, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(payment.method,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        )),
                  ),
                  Text('Rs. ${payment.amount.toStringAsFixed(0)}',
                      style: AppTextStyles.labelMedium
                          .copyWith(color: AppColors.primary)),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    color: AppColors.error,
                    visualDensity: VisualDensity.compact,
                    onPressed: () =>
                        ref.read(cartProvider.notifier).removePaymentAt(index),
                  ),
                ],
              ),
            );
          }),

          // Naya line add karne ka row
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _splitAmountCtrl,
                  keyboardType: TextInputType.number,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                  decoration: InputDecoration(
                    prefixText: 'Rs. ',
                    hintText: cart.outstandingAmount.toStringAsFixed(0),
                    isDense: true,
                    filled: true,
                    fillColor: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                          color: isDark ? AppColors.borderDark : AppColors.borderLight),
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                  onSubmitted: (_) => _addSplitPayment(),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _addSplitPayment,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text('Add $_splitMethod'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),

          if (cart.payments.isNotEmpty) ...[
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total Received',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    )),
                Text('Rs. ${cart.amountPaid.toStringAsFixed(0)}',
                    style: AppTextStyles.titleSmall
                        .copyWith(color: AppColors.primary)),
              ],
            ),
            const SizedBox(height: 10),
            _buildBalanceChip(cart, isDark),
          ],
        ],
      ),
    ).animate().fadeIn(delay: 300.ms);
  }

  Widget _buildBalanceChip(CartState cart, bool isDark) {
    final hasOutstanding = cart.outstandingAmount > 0;
    final color = hasOutstanding ? AppColors.warning : AppColors.success;
    final amount = hasOutstanding ? cart.outstandingAmount : cart.changeDue;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(hasOutstanding ? 'Outstanding Balance' : 'Change to Return',
              style: AppTextStyles.bodySmall.copyWith(color: color)),
          Text('Rs. ${amount.toStringAsFixed(0)}',
              style: AppTextStyles.titleSmall.copyWith(color: color)),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, bool isDark,
      {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label,
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                )),
          ),
          const SizedBox(width: 12),
          Text(value,
              style: AppTextStyles.labelMedium.copyWith(
                color: valueColor ??
                    (isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight),
              )),
        ],
      ),
    );
  }
}
