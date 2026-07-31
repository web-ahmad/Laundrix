import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../providers/service_provider.dart';

class ServicesPricingScreen extends ConsumerStatefulWidget {
  const ServicesPricingScreen({super.key});

  @override
  ConsumerState<ServicesPricingScreen> createState() => _ServicesPricingScreenState();
}

class _ServicesPricingScreenState extends ConsumerState<ServicesPricingScreen> {
  final _nameController = TextEditingController();
  final _categoryController = TextEditingController();
  final _priceController = TextEditingController();

  void _showAddEditDialog([String? id, String? name, String? category, double? price]) {
    _nameController.text = name ?? '';
    _categoryController.text = category ?? '';
    _priceController.text = price?.toString() ?? '';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          title: Text(id == null ? 'Add Service' : 'Edit Service', style: AppTextStyles.titleMedium),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _categoryController,
                decoration: const InputDecoration(labelText: 'Category (e.g. Wash & Iron)'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Item Name (e.g. Shirt)'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _priceController,
                decoration: const InputDecoration(labelText: 'Price (Rs.)'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final c = _categoryController.text.trim();
                final n = _nameController.text.trim();
                final p = double.tryParse(_priceController.text) ?? 0;
                
                if (c.isNotEmpty && n.isNotEmpty && p > 0) {
                  if (id == null) {
                    ref.read(serviceProvider.notifier).addService(name: n, category: c, price: p);
                  } else {
                    final existing = ref.read(serviceProvider).services.firstWhere((s) => s.id == id);
                    ref.read(serviceProvider.notifier).updateService(existing.copyWith(name: n, category: c, price: p));
                  }
                  Navigator.pop(context);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(serviceProvider, (previous, next) {
      if (next.error != null && (previous?.error != next.error)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Database Error: ${next.error}'),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    });

    final state = ref.watch(serviceProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        title: const Text('Services & Pricing'),
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        elevation: 0,
        actions: [
          TextButton.icon(
            onPressed: () {
              ref.read(serviceProvider.notifier).loadDefaults();
            },
            icon: const Icon(Icons.auto_awesome, color: AppColors.primary, size: 18),
            label: const Text('Load Defaults', style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
      body: state.isLoading && state.services.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : state.services.isEmpty
              ? const Center(child: Text('No services added yet.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.services.length,
                  itemBuilder: (context, index) {
                    final svc = state.services[index];
                    return Card(
                      color: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(svc.name, style: AppTextStyles.titleSmall),
                        subtitle: Text(svc.category, style: AppTextStyles.bodySmall),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Rs. ${svc.price.toStringAsFixed(0)}', style: AppTextStyles.titleMedium.copyWith(color: AppColors.primary)),
                            IconButton(
                              icon: const Icon(Icons.edit, size: 20),
                              onPressed: () => _showAddEditDialog(svc.id, svc.name, svc.category, svc.price),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, size: 20, color: AppColors.error),
                              onPressed: () => ref.read(serviceProvider.notifier).deleteService(svc.id),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditDialog(),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
