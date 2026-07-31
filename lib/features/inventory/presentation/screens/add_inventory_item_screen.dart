import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../shared/widgets/lp_text_field.dart';
import '../../domain/entities/inventory_entity.dart';
import '../../domain/entities/supplier_entity.dart';
import '../providers/inventory_provider.dart';
import '../providers/supplier_provider.dart';

class AddInventoryItemScreen extends ConsumerStatefulWidget {
  const AddInventoryItemScreen({super.key});

  @override
  ConsumerState<AddInventoryItemScreen> createState() =>
      _AddInventoryItemScreenState();
}

class _AddInventoryItemScreenState
    extends ConsumerState<AddInventoryItemScreen> {
  final _nameController = TextEditingController();
  final _stockController = TextEditingController();
  final _thresholdController = TextEditingController();
  final _costController = TextEditingController();
  final _notesController = TextEditingController();

  String _selectedCategory = InventoryItemEntity.categories.first;
  String _selectedUnit = InventoryItemEntity.units.first;
  String? _supplierId;

  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _stockController.dispose();
    _thresholdController.dispose();
    _costController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveItem() async {
    if (_nameController.text.trim().isEmpty) {
      _snack('Item ka naam likhein', isError: true);
      return;
    }

    setState(() => _saving = true);

    final error = await ref.read(inventoryProvider.notifier).addItem(
          name: _nameController.text,
          category: _selectedCategory,
          unit: _selectedUnit,
          openingStock: double.tryParse(_stockController.text) ?? 0,
          lowStockThreshold: double.tryParse(_thresholdController.text) ?? 0,
          unitCost: double.tryParse(_costController.text) ?? 0,
          supplierId: _supplierId,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        );

    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      _snack(error, isError: true);
      return;
    }

    _snack('${_nameController.text.trim()} add ho gaya');
    context.pop();
  }

  void _snack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final suppliersAsync = ref.watch(supplierListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Add Inventory Item')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label(context, 'Item Name *'),
            LPTextField(
              controller: _nameController,
              hint: 'e.g., Premium Detergent',
              prefixIcon: Icons.inventory_2_outlined,
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 24),

            _label(context, 'Category'),
            DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              items: InventoryItemEntity.categories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedCategory = v!),
              decoration: const InputDecoration(
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12))),
              ),
            ),
            const SizedBox(height: 24),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label(context, 'Opening Stock'),
                      LPTextField(
                        controller: _stockController,
                        hint: '0',
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label(context, 'Unit'),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedUnit,
                        items: InventoryItemEntity.units
                            .map((u) =>
                                DropdownMenuItem(value: u, child: Text(u)))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedUnit = v!),
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.all(Radius.circular(12))),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label(context, 'Low Stock Alert'),
                      LPTextField(
                        controller: _thresholdController,
                        hint: 'e.g., 10',
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label(context, 'Unit Cost'),
                      LPTextField(
                        controller: _costController,
                        hint: '0',
                        keyboardType: TextInputType.number,
                        prefixIcon: Icons.currency_rupee_rounded,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            _label(context, 'Supplier (optional)'),
            suppliersAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const Text('Suppliers load nahi huye'),
              data: (suppliers) => DropdownButtonFormField<String?>(
                initialValue: _supplierId,
                isExpanded: true,
                items: <DropdownMenuItem<String?>>[
                  const DropdownMenuItem(value: null, child: Text('None')),
                  ...suppliers.map((SupplierEntity s) =>
                      DropdownMenuItem<String?>(
                          value: s.id, child: Text(s.name))),
                ],
                onChanged: (v) => setState(() => _supplierId = v),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12))),
                ),
              ),
            ),
            const SizedBox(height: 24),

            _label(context, 'Notes (optional)'),
            LPTextField(
              controller: _notesController,
              hint: 'Koi khaas baat',
              maxLines: 2,
            ),
            const SizedBox(height: 32),

            LPButton(
              label: _saving ? 'Saving...' : 'Save Item',
              onPressed: _saving ? null : _saveItem,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _label(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );
}
