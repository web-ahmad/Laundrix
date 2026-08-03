// lib/features/orders/presentation/screens/online_order_scheduling_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../shared/widgets/lp_text_field.dart';
import '../../../settings/presentation/providers/service_provider.dart';

class OnlineOrderSchedulingScreen extends ConsumerStatefulWidget {
  final String branchId;

  const OnlineOrderSchedulingScreen({super.key, required this.branchId});

  @override
  ConsumerState<OnlineOrderSchedulingScreen> createState() => _OnlineOrderSchedulingScreenState();
}

class _OnlineOrderSchedulingScreenState extends ConsumerState<OnlineOrderSchedulingScreen> {
  DateTime? _pickupDate;
  TimeOfDay? _pickupTime;
  DateTime? _deliveryDate;
  TimeOfDay? _deliveryTime;
  final _instructionsController = TextEditingController();
  final List<File> _garmentPhotos = [];
  final ImagePicker _picker = ImagePicker();
  
  final List<Map<String, dynamic>> _selectedItems = [];
  String? _selectedCategory;
  String? _selectedService;
  double _unitPrice = 0;
  int _quantity = 1;

  bool _isLoading = false;

  @override
  void dispose() {
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _garmentPhotos.add(File(image.path));
      });
    }
  }

  Future<void> _selectDateTime({required bool isPickup}) async {
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(Duration(days: isPickup ? 1 : 3)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );

    if (date != null && mounted) {
      final TimeOfDay? time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );

      if (time != null) {
        setState(() {
          if (isPickup) {
            _pickupDate = date;
            _pickupTime = time;
          } else {
            _deliveryDate = date;
            _deliveryTime = time;
          }
        });
      }
    }
  }

  void _placeOrder() {
    if (_pickupDate == null || _pickupTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select pickup date and time')));
      return;
    }

    setState(() => _isLoading = true);

    // Simulate network delay
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _isLoading = false);
        // Show success dialog
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('Order Placed Successfully'),
            content: const Text('Your online order has been scheduled. Our team will contact you shortly.'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx); // close dialog
                  context.go('/customer'); // go back to dashboard
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      appBar: AppBar(
        title: Text('Schedule Order', style: AppTextStyles.titleLarge),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Schedule Pickup', style: AppTextStyles.titleMedium),
            const SizedBox(height: 12),
            _buildDateTimePicker(
              label: _pickupDate == null 
                  ? 'Select Pickup Date & Time' 
                  : '${DateFormat('MMM dd, yyyy').format(_pickupDate!)} at ${_pickupTime!.format(context)}',
              onTap: () => _selectDateTime(isPickup: true),
              isDark: isDark,
            ),
            
            const SizedBox(height: 24),
            Text('Schedule Delivery', style: AppTextStyles.titleMedium),
            const SizedBox(height: 12),
            _buildDateTimePicker(
              label: _deliveryDate == null 
                  ? 'Select Delivery Date & Time (Optional)' 
                  : '${DateFormat('MMM dd, yyyy').format(_deliveryDate!)} at ${_deliveryTime!.format(context)}',
              onTap: () => _selectDateTime(isPickup: false),
              isDark: isDark,
            ),
            
            const SizedBox(height: 24),
            
            // --- Garment Selection (Dynamic Pricing) ---
            Text('Estimated Items & Pricing', style: AppTextStyles.titleMedium),
            const SizedBox(height: 12),
            _buildGarmentSelection(isDark),
            const SizedBox(height: 12),
            if (_selectedItems.isNotEmpty) _buildSelectedItemsList(isDark),
            const SizedBox(height: 32),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Garment Photos', style: AppTextStyles.titleMedium),
                TextButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.add_a_photo),
                  label: const Text('Add Photo'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_garmentPhotos.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderLight, style: BorderStyle.solid),
                ),
                child: const Center(child: Text('No photos added')),
              )
            else
              SizedBox(
                height: 100,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _garmentPhotos.length,
                  itemBuilder: (context, index) {
                    return Container(
                      margin: const EdgeInsets.only(right: 12),
                      width: 100,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        image: DecorationImage(
                          image: FileImage(_garmentPhotos[index]),
                          fit: BoxFit.cover,
                        ),
                      ),
                      child: Align(
                        alignment: Alignment.topRight,
                        child: IconButton(
                          icon: const Icon(Icons.remove_circle, color: Colors.red),
                          onPressed: () {
                            setState(() {
                              _garmentPhotos.removeAt(index);
                            });
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
              
            const SizedBox(height: 32),
            Text('Special Instructions', style: AppTextStyles.titleMedium),
            const SizedBox(height: 12),
            LPTextField(
              label: 'Any specific instructions for cleaning?',
              controller: _instructionsController,
              maxLines: 3,
            ),
            
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: AppColors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Payment Method: Cash on Delivery (COD)',
                      style: AppTextStyles.bodyMedium.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 40),
            LPButton(
              label: 'Confirm & Place Order',
              isLoading: _isLoading,
              onPressed: _placeOrder,
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildDateTimePicker({required String label, required VoidCallback onTap, required bool isDark}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppTextStyles.bodyMedium),
            const Icon(Icons.calendar_month_outlined, color: AppColors.primary),
          ],
        ),
      ),
    );
  }

  Widget _buildGarmentSelection(bool isDark) {
    final serviceState = ref.watch(serviceProvider);
    if (serviceState.isLoading && serviceState.services.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final branchServices = serviceState.services.where((s) {
      return s.branchId == null || s.branchId == widget.branchId;
    }).toList();

    if (branchServices.isEmpty) {
      return const Text('No pricing data available for this branch.');
    }

    final uniqueCategories = branchServices.map((e) => e.category).toSet().toList();
    if (_selectedCategory == null || !uniqueCategories.contains(_selectedCategory)) {
      _selectedCategory = uniqueCategories.first;
    }

    final itemsForCategory = branchServices.where((e) => e.category == _selectedCategory).toList();
    if (_selectedService == null || !itemsForCategory.map((e) => e.name).contains(_selectedService)) {
      if (itemsForCategory.isNotEmpty) {
        _selectedService = itemsForCategory.first.name;
        _unitPrice = itemsForCategory.first.price;
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            value: _selectedCategory,
            decoration: const InputDecoration(labelText: 'Category'),
            items: uniqueCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
            onChanged: (v) {
              if (v != null) {
                setState(() {
                  _selectedCategory = v;
                  final newItems = branchServices.where((e) => e.category == v).toList();
                  if (newItems.isNotEmpty) {
                    _selectedService = newItems.first.name;
                    _unitPrice = newItems.first.price;
                  } else {
                    _selectedService = null;
                  }
                });
              }
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _selectedService,
            decoration: const InputDecoration(labelText: 'Item / Service'),
            items: itemsForCategory.map((s) => DropdownMenuItem(value: s.name, child: Text(s.name))).toList(),
            onChanged: (v) {
              if (v != null) {
                setState(() {
                  _selectedService = v;
                  final svc = itemsForCategory.firstWhere((e) => e.name == v);
                  _unitPrice = svc.price;
                });
              }
            },
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Unit Price: Rs. ${_unitPrice.toStringAsFixed(0)}', style: AppTextStyles.bodyMedium),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () {
                      if (_quantity > 1) setState(() => _quantity--);
                    },
                  ),
                  Text('$_quantity', style: AppTextStyles.titleMedium),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () => setState(() => _quantity++),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                if (_selectedCategory != null && _selectedService != null) {
                  setState(() {
                    _selectedItems.add({
                      'category': _selectedCategory,
                      'service': _selectedService,
                      'price': _unitPrice,
                      'quantity': _quantity,
                    });
                    _quantity = 1;
                  });
                }
              },
              child: const Text('Add to Order Estimate'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedItemsList(bool isDark) {
    double total = _selectedItems.fold(0, (sum, item) => sum + (item['price'] * item['quantity']));
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Selected Items', style: AppTextStyles.titleSmall),
          const SizedBox(height: 8),
          ..._selectedItems.asMap().entries.map((entry) {
            final idx = entry.key;
            final item = entry.value;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${item['category']} - ${item['service']}'),
              subtitle: Text('${item['quantity']} x Rs.${item['price']}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Rs.${(item['quantity'] * item['price']).toStringAsFixed(0)}'),
                  IconButton(
                    icon: const Icon(Icons.delete, color: AppColors.error, size: 20),
                    onPressed: () => setState(() => _selectedItems.removeAt(idx)),
                  ),
                ],
              ),
            );
          }),
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Estimated Total:', style: AppTextStyles.titleMedium),
              Text('Rs.${total.toStringAsFixed(0)}', style: AppTextStyles.titleLarge.copyWith(color: AppColors.primary)),
            ],
          ),
        ],
      ),
    );
  }
}
