import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../businesses/presentation/providers/business_provider.dart';
import '../providers/catalog_provider.dart';
import '../../domain/entities/service_category_entity.dart';
import '../../domain/entities/item_entity.dart';

class ServicesPricingScreen extends ConsumerStatefulWidget {
  const ServicesPricingScreen({super.key});

  @override
  ConsumerState<ServicesPricingScreen> createState() => _ServicesPricingScreenState();
}

class _ServicesPricingScreenState extends ConsumerState<ServicesPricingScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  ServiceCategoryEntity? _selectedCategory;
  String? _selectedBranchId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // --- Category Dialog ---
  void _showCategoryDialog([ServiceCategoryEntity? cat]) {
    final ctrl = TextEditingController(text: cat?.name ?? '');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(cat == null ? 'Add Category' : 'Edit Category'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Category Name (e.g. Wash & Iron)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (ctrl.text.isNotEmpty) {
                if (cat == null) {
                  ref.read(catalogProvider.notifier).addCategory(ctrl.text.trim());
                } else {
                  ref.read(catalogProvider.notifier).updateCategory(cat.copyWith(name: ctrl.text.trim()));
                }
                Navigator.pop(context);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // --- Item Dialog ---
  void _showItemDialog([ItemEntity? item]) {
    if (_selectedCategory == null) return;
    final ctrl = TextEditingController(text: item?.name ?? '');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item == null ? 'Add Item' : 'Edit Item'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Item Name (e.g. Shirt)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (ctrl.text.isNotEmpty) {
                if (item == null) {
                  ref.read(catalogProvider.notifier).addItem(_selectedCategory!.id, ctrl.text.trim());
                } else {
                  ref.read(catalogProvider.notifier).updateItem(item.copyWith(name: ctrl.text.trim()));
                }
                Navigator.pop(context);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // --- Price Dialog ---
  void _showPriceDialog(ItemEntity item) {
    if (_selectedBranchId == null) return;
    final existingPrice = ref.read(catalogProvider).branchPrices.where((p) => p.branchId == _selectedBranchId && p.itemId == item.id).firstOrNull;
    final priceCtrl = TextEditingController(text: existingPrice?.price.toString() ?? '');
    final timeCtrl = TextEditingController(text: existingPrice?.turnaroundHours.toString() ?? '24');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Set Price for ${item.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Price (Rs.)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: timeCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Turnaround (Hours)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final price = double.tryParse(priceCtrl.text) ?? 0;
              final time = int.tryParse(timeCtrl.text) ?? 24;
              if (price > 0) {
                ref.read(catalogProvider.notifier).setBranchPrice(_selectedBranchId!, item.id, price, time);
                Navigator.pop(context);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(catalogProvider);
    final branches = ref.watch(businessSettingsProvider).branches;

    if (state.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Services & Pricing'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Catalog (Categories & Items)'),
            Tab(text: 'Branch Pricing'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1: Catalog
          Row(
            children: [
              // Categories List
              Expanded(
                flex: 1,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border(right: BorderSide(color: isDark ? AppColors.borderDark : AppColors.borderLight)),
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: LPButton(
                          label: 'Add Category',
                          prefixIcon: Icons.add_circle_outline,
                          onPressed: () => _showCategoryDialog(),
                        ),
                      ),
                      Expanded(
                        child: ListView.builder(
                          itemCount: state.categories.length,
                          itemBuilder: (context, i) {
                            final cat = state.categories[i];
                            final isSelected = _selectedCategory?.id == cat.id;
                            return ListTile(
                              title: Text(cat.name, style: AppTextStyles.bodyMedium.copyWith(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                              trailing: IconButton(
                                icon: const Icon(Icons.edit, size: 16),
                                onPressed: () => _showCategoryDialog(cat),
                              ),
                              selected: isSelected,
                              selectedTileColor: AppColors.primary.withValues(alpha: 0.1),
                              onTap: () => setState(() => _selectedCategory = cat),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Items List
              Expanded(
                flex: 2,
                child: _selectedCategory == null
                    ? const Center(child: Text('Select a category to view items'))
                    : Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('${_selectedCategory!.name} Items', style: AppTextStyles.titleMedium),
                                ElevatedButton.icon(
                                  onPressed: () => _showItemDialog(),
                                  icon: const Icon(Icons.add),
                                  label: const Text('Add Item'),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: ListView.builder(
                              itemCount: state.items.where((i) => i.categoryId == _selectedCategory!.id).length,
                              itemBuilder: (context, i) {
                                final item = state.items.where((it) => it.categoryId == _selectedCategory!.id).toList()[i];
                                return ListTile(
                                  title: Text(item.name),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.edit, size: 16),
                                    onPressed: () => _showItemDialog(item),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),

          // TAB 2: Pricing
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Select Branch'),
                  value: _selectedBranchId,
                  items: branches.map((b) => DropdownMenuItem(value: b.id, child: Text(b.name))).toList(),
                  onChanged: (val) => setState(() => _selectedBranchId = val),
                ),
              ),
              Expanded(
                child: _selectedBranchId == null
                    ? const Center(child: Text('Please select a branch above to set pricing.'))
                    : ListView.builder(
                        itemCount: state.categories.length,
                        itemBuilder: (context, i) {
                          final cat = state.categories[i];
                          final catItems = state.items.where((it) => it.categoryId == cat.id).toList();
                          if (catItems.isEmpty) return const SizedBox.shrink();
                          
                          return ExpansionTile(
                            title: Text(cat.name, style: AppTextStyles.titleMedium),
                            initiallyExpanded: true,
                            children: catItems.map((item) {
                              final priceObj = state.branchPrices.where((p) => p.branchId == _selectedBranchId && p.itemId == item.id).firstOrNull;
                              return ListTile(
                                title: Text(item.name),
                                subtitle: priceObj != null 
                                    ? Text('Rs. ${priceObj.price} | Turnaround: ${priceObj.turnaroundHours}h')
                                    : const Text('Not Priced', style: TextStyle(color: Colors.red)),
                                trailing: ElevatedButton(
                                  onPressed: () => _showPriceDialog(item),
                                  child: const Text('Set Price'),
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
