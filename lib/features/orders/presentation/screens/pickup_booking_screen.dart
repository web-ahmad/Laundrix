import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../shared/widgets/lp_text_field.dart';

class PickupBookingScreen extends ConsumerStatefulWidget {
  const PickupBookingScreen({super.key});

  @override
  ConsumerState<PickupBookingScreen> createState() => _PickupBookingScreenState();
}

class _PickupBookingScreenState extends ConsumerState<PickupBookingScreen> {
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime? _selectedDate;
  String? _selectedTimeSlot;

  final List<String> _timeSlots = [
    '09:00 AM - 11:00 AM',
    '11:00 AM - 01:00 PM',
    '02:00 PM - 04:00 PM',
    '04:00 PM - 06:00 PM',
    '06:00 PM - 08:00 PM',
  ];

  @override
  void dispose() {
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _bookPickup() {
    if (_addressController.text.isEmpty || _selectedDate == null || _selectedTimeSlot == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete all required fields.')),
      );
      return;
    }

    // TODO: Create Order with 'pending' status in Supabase/Provider
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pickup Request Submitted Successfully!')),
    );
    context.pop();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 14)),
    );
    if (date != null) {
      setState(() => _selectedDate = date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Schedule Pickup')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pickup Address *', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            LPTextField(
              controller: _addressController,
              hint: 'Enter your full address',
              maxLines: 3,
            ),
            const SizedBox(height: 24),
            Text('Select Date *', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                decoration: BoxDecoration(
                  border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _selectedDate == null 
                          ? 'Choose Date' 
                          : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                      style: TextStyle(
                        color: _selectedDate == null 
                            ? (isDark ? AppColors.textTertiaryDark : AppColors.textTertiaryLight)
                            : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                      ),
                    ),
                    const Icon(Icons.calendar_month_rounded, color: AppColors.primary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('Select Time Slot *', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _timeSlots.map((slot) {
                final isSelected = _selectedTimeSlot == slot;
                return ChoiceChip(
                  label: Text(slot),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() => _selectedTimeSlot = selected ? slot : null);
                  },
                  selectedColor: AppColors.primary.withValues(alpha: 0.2),
                  labelStyle: TextStyle(
                    color: isSelected 
                        ? AppColors.primary 
                        : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            Text('Special Instructions (Optional)', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            LPTextField(
              controller: _notesController,
              hint: 'Any special care instructions for your garments?',
              maxLines: 2,
            ),
            const SizedBox(height: 40),
            LPButton(
label: 'Confirm Pickup',
              onPressed: _bookPickup,
            ),
          ],
        ),
      ),
    );
  }
}
