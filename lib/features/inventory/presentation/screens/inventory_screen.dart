import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/inventory_entity.dart';
import '../providers/inventory_provider.dart';
import '../widgets/stock_movement_sheet.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(inventoryProvider);
    final items = state.filtered;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        title: const Text('Inventory'),
        actions: [
          IconButton(
            tooltip: 'Suppliers',
            icon: const Icon(Icons.local_shipping_rounded),
            onPressed: () => context.push('/suppliers'),
          ),
          IconButton(
            tooltip: 'Purchase Orders',
            icon: const Icon(Icons.receipt_long_rounded),
            onPressed: () => context.push('/purchase-orders'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/inventory/add'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Item'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(inventoryProvider.notifier).fetch(),
        child: Column(
          children: [
            _buildStatsRow(state, isDark),
            _buildFilters(state, isDark),
            Expanded(child: _buildList(state, items, isDark)),
          ],
        ),
      ),
    );
  }

  // ── Stats ─────────────────────────────────────────────────────────────────
  Widget _buildStatsRow(InventoryState state, bool isDark) {
    final lowCount = state.lowStockItems.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: _statTile(
              label: 'Items',
              value: '${state.items.length}',
              icon: Icons.inventory_2_rounded,
              color: AppColors.primary,
              isDark: isDark,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _statTile(
              label: 'Stock Value',
              value: 'Rs. ${state.totalStockValue.toStringAsFixed(0)}',
              icon: Icons.payments_rounded,
              color: AppColors.success,
              isDark: isDark,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _statTile(
              label: 'Low Stock',
              value: '$lowCount',
              icon: Icons.warning_amber_rounded,
              color: lowCount > 0 ? AppColors.error : AppColors.textTertiaryLight,
              isDark: isDark,
              onTap: lowCount > 0
                  ? () => ref.read(inventoryProvider.notifier).toggleLowStockOnly()
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required bool isDark,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 8),
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.titleSmall.copyWith(
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                )),
            Text(label,
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                )),
          ],
        ),
      ),
    );
  }

  // ── Search + category chips ───────────────────────────────────────────────
  Widget _buildFilters(InventoryState state, bool isDark) {
    final categories = state.usedCategories;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (q) => ref.read(inventoryProvider.notifier).setSearch(q),
            style: AppTextStyles.bodyMedium.copyWith(
              color:
                  isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
            decoration: InputDecoration(
              hintText: 'Search items...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              isDense: true,
              filled: true,
              fillColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        if (categories.isNotEmpty || state.lowStockOnly)
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                if (state.lowStockOnly)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      selected: true,
                      label: const Text('Low stock only'),
                      avatar: const Icon(Icons.warning_amber_rounded, size: 15),
                      onSelected: (_) => ref
                          .read(inventoryProvider.notifier)
                          .toggleLowStockOnly(),
                    ),
                  ),
                ...categories.map((c) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        selected: state.categoryFilter == c,
                        label: Text(c),
                        onSelected: (selected) => ref
                            .read(inventoryProvider.notifier)
                            .setCategoryFilter(selected ? c : null),
                      ),
                    )),
              ],
            ),
          ),
      ],
    );
  }

  // ── List ──────────────────────────────────────────────────────────────────
  Widget _buildList(
      InventoryState state, List<InventoryItemEntity> items, bool isDark) {
    if (state.isLoading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null && state.items.isEmpty) {
      return _message(
        icon: Icons.cloud_off_rounded,
        title: 'Inventory load nahi hui',
        subtitle: state.error!,
        isDark: isDark,
      );
    }

    if (items.isEmpty) {
      return _message(
        icon: Icons.inventory_2_outlined,
        title: state.items.isEmpty
            ? 'Abhi koi item nahi hai'
            : 'Koi item nahi mila',
        subtitle: state.items.isEmpty
            ? 'Detergent, hangers, packing material — sab yahan add karein.'
            : 'Search ya filter badal kar dekhein.',
        isDark: isDark,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _itemCard(items[index], isDark, index),
    );
  }

  Widget _itemCard(InventoryItemEntity item, bool isDark, int index) {
    final low = item.isLowStock;
    final statusColor = item.isOutOfStock
        ? AppColors.error
        : (low ? AppColors.warning : AppColors.success);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: low
              ? statusColor.withValues(alpha: 0.5)
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  low ? Icons.warning_amber_rounded : Icons.inventory_2_rounded,
                  color: statusColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name,
                        style: AppTextStyles.cardTitle.copyWith(
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        )),
                    const SizedBox(height: 2),
                    Text(
                      [
                        item.category,
                        if (item.supplierName != null) item.supplierName!,
                        if (item.unitCost > 0)
                          'Rs. ${item.unitCost.toStringAsFixed(0)}/${item.unit}',
                      ].join(' · '),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${_trim(item.stock)} ${item.unit}',
                      style:
                          AppTextStyles.titleSmall.copyWith(color: statusColor)),
                  Text(low ? 'Low stock' : 'In stock',
                      style:
                          AppTextStyles.bodySmall.copyWith(color: statusColor)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _actionButton(
                  label: 'Stock In',
                  icon: Icons.add_circle_outline_rounded,
                  color: AppColors.success,
                  onTap: () => _openMovementSheet(item, StockMovement.purchase),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _actionButton(
                  label: 'Use',
                  icon: Icons.remove_circle_outline_rounded,
                  color: AppColors.warning,
                  onTap: () => _openMovementSheet(item, StockMovement.consume),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _actionButton(
                  label: 'Adjust',
                  icon: Icons.tune_rounded,
                  color: AppColors.primary,
                  onTap: () => _openMovementSheet(item, StockMovement.adjust),
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(delay: (40 * index).ms).slideY(begin: 0.06, end: 0);
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Text(label, style: AppTextStyles.labelSmall.copyWith(color: color)),
          ],
        ),
      ),
    );
  }

  Widget _message({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDark,
  }) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 80),
      children: [
        Icon(icon, size: 56, color: AppColors.primary.withValues(alpha: 0.5)),
        const SizedBox(height: 16),
        Text(title,
            textAlign: TextAlign.center,
            style: AppTextStyles.titleMedium.copyWith(
              color:
                  isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            )),
        const SizedBox(height: 8),
        Text(subtitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            )),
      ],
    );
  }

  void _openMovementSheet(InventoryItemEntity item, StockMovement type) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StockMovementSheet(item: item, initialType: type),
    );
  }

  String _trim(double v) =>
      v.truncateToDouble() == v ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
}
