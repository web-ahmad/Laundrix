// lib/features/customers/presentation/screens/add_customer_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../shared/widgets/lp_image_picker.dart';
import '../../../../shared/widgets/lp_text_field.dart';
import '../providers/customer_provider.dart';
import 'package:geolocator/geolocator.dart';

class AddCustomerScreen extends ConsumerStatefulWidget {
  const AddCustomerScreen({super.key});

  @override
  ConsumerState<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends ConsumerState<AddCustomerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _whatsappCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _googleMapsCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _referralCtrl = TextEditingController();

  File? _avatarImage;
  bool _sameAsPhone = true;
  bool _isLoading = false;
  bool _isLoadingLocation = false;
  final List<String> _preferredServices = [];

  final List<String> _availableServices = [
    'Wash & Fold',
    'Dry Cleaning',
    'Ironing',
    'Steam Press',
    'Stain Removal',
    'Carpet Cleaning'
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _whatsappCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _addressCtrl.dispose();
    _googleMapsCtrl.dispose();
    _notesCtrl.dispose();
    _referralCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final customer = await ref.read(customerProvider.notifier).addCustomer(
          name: _nameCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          whatsapp:
              _sameAsPhone ? _phoneCtrl.text.trim() : _whatsappCtrl.text.trim(),
          email: _emailCtrl.text.trim().isNotEmpty
              ? _emailCtrl.text.trim()
              : null,
          password: _passwordCtrl.text.isNotEmpty
              ? _passwordCtrl.text
              : null,
          address: _addressCtrl.text.trim().isNotEmpty
              ? _addressCtrl.text.trim()
              : null,
          googleMapsLocation: _googleMapsCtrl.text.trim().isNotEmpty
              ? _googleMapsCtrl.text.trim()
              : null,
          notes: _notesCtrl.text.trim().isNotEmpty
              ? _notesCtrl.text.trim()
              : null,
          avatarUrl: _avatarImage?.path,
          preferredServices: _preferredServices,
          referralCode: _referralCtrl.text.trim().isNotEmpty
              ? _referralCtrl.text.trim()
              : null,
        );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (customer != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Customer "${customer.name}" added successfully!',
                  style: AppTextStyles.bodyMedium.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 3),
        ),
      );
      context.pop(customer);
    } else {
      final error = ref.read(customerProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add customer: ${error ?? "Unknown error"}'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location services are disabled.')),
        );
      }
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permissions are denied')),
          );
        }
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permissions are permanently denied, we cannot request permissions.')),
        );
      }
      return;
    }

    setState(() => _isLoadingLocation = true);
    try {
      final position = await Geolocator.getCurrentPosition();
      setState(() {
        _googleMapsCtrl.text = 'https://www.google.com/maps/search/?api=1&query=${position.latitude},${position.longitude}';
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to get location: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingLocation = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Hero header
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(
                  24, MediaQuery.of(context).padding.top + 16, 24, 28),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.success,
                    AppColors.success.withGreen(180),
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => context.pop(),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.arrow_back_ios_new_rounded,
                              color: Colors.white, size: 18),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'NEW CUSTOMER',
                          style: AppTextStyles.badge.copyWith(
                              color: Colors.white, letterSpacing: 1.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      LPImagePicker(
                        initialImage: _avatarImage,
                        onImageSelected: (img) => setState(() => _avatarImage = img),
                        radius: 32,
                        placeholderIcon: Icons.person_add_rounded,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Add Customer',
                              style: AppTextStyles.headlineMedium
                                  .copyWith(color: Colors.white),
                            ),
                          Text(
                            'Fill in the customer details below',
                            style: AppTextStyles.bodyMedium.copyWith(
                                color: Colors.white.withValues(alpha: 0.8)),
                          ),
                        ],
                      ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Form
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionLabel('Basic Information', isDark),
                    const SizedBox(height: 12),

                    LPTextField(
                      label: 'Full Name *',
                      hint: 'e.g. Ahmed Ali',
                      controller: _nameCtrl,
                      prefixIcon: Icons.person_outline_rounded,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Customer name is required';
                        }
                        if (v.trim().length < 2) return 'Name too short';
                        return null;
                      },
                    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.2),

                    const SizedBox(height: 14),

                    LPTextField(
                      controller: _emailCtrl,
                      label: 'Email (Optional)',
                      hint: 'Enter email address',
                      prefixIcon: Icons.email_outlined,
                      keyboardType:
                          TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 16),
                    LPTextField(
                      controller: _passwordCtrl,
                      label: 'App Login Password (Optional)',
                      hint: 'Set password for customer app',
                      prefixIcon: Icons.lock_outline_rounded,
                      obscureText: true,
                    ),
                    const SizedBox(height: 24),
                    LPTextField(
                      label: 'Phone Number *',
                      hint: '03XX-XXXXXXX',
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      prefixIcon: Icons.phone_outlined,
                      textInputAction: TextInputAction.next,
                      onChanged: (v) {
                        if (_sameAsPhone) {
                          _whatsappCtrl.text = v;
                        }
                      },
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Phone number is required';
                        }
                        return null;
                      },
                    ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.2),

                    const SizedBox(height: 12),

                    // WhatsApp same as phone toggle
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.surfaceDark2
                            : AppColors.surfaceLight2,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.chat_rounded,
                              color: const Color(0xFF25D366), size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'WhatsApp same as phone',
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.textPrimaryLight,
                              ),
                            ),
                          ),
                          Switch(
                            value: _sameAsPhone,
                            activeThumbColor: const Color(0xFF25D366),
                            onChanged: (v) {
                              setState(() => _sameAsPhone = v);
                              if (v) {
                                _whatsappCtrl.text = _phoneCtrl.text;
                              }
                            },
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 280.ms),

                    if (!_sameAsPhone) ...[
                      const SizedBox(height: 14),
                      LPTextField(
                        label: 'WhatsApp Number',
                        hint: '03XX-XXXXXXX',
                        controller: _whatsappCtrl,
                        keyboardType: TextInputType.phone,
                        prefixIcon: Icons.chat_rounded,
                        textInputAction: TextInputAction.next,
                      ).animate().fadeIn().slideY(begin: -0.1),
                    ],



                    const SizedBox(height: 24),
                    _sectionLabel('Address & Notes', isDark),
                    const SizedBox(height: 12),

                    LPTextField(
                      label: 'Address (Optional)',
                      hint: 'Street, Area, City',
                      controller: _addressCtrl,
                      prefixIcon: Icons.location_on_outlined,
                      textInputAction: TextInputAction.next,
                      maxLines: 2,
                    ).animate().fadeIn(delay: 380.ms).slideY(begin: 0.2),

                    const SizedBox(height: 14),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: LPTextField(
                            label: 'Google Maps Location',
                            hint: 'Map Link',
                            controller: _googleMapsCtrl,
                            prefixIcon: Icons.map_outlined,
                            textInputAction: TextInputAction.next,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Padding(
                          padding: const EdgeInsets.only(top: 28),
                          child: GestureDetector(
                            onTap: _isLoadingLocation ? null : _getCurrentLocation,
                            child: Container(
                              height: 52,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                color: _isLoadingLocation ? Colors.grey : AppColors.success,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: _isLoadingLocation 
                                ? const Center(child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)))
                                : const Icon(Icons.my_location_rounded, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2),

                    const SizedBox(height: 14),

                    LPTextField(
                      label: 'Notes (Optional)',
                      hint: 'Special instructions, preferences...',
                      controller: _notesCtrl,
                      prefixIcon: Icons.note_outlined,
                      textInputAction: TextInputAction.next,
                      maxLines: 3,
                    ).animate().fadeIn(delay: 420.ms).slideY(begin: 0.2),

                    const SizedBox(height: 24),
                    _sectionLabel('Preferences & Loyalty', isDark),
                    const SizedBox(height: 12),
                    
                    Text(
                      'Preferred Services',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _availableServices.map((service) {
                        final isSelected = _preferredServices.contains(service);
                        return ChoiceChip(
                          label: Text(service),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _preferredServices.add(service);
                              } else {
                                _preferredServices.remove(service);
                              }
                            });
                          },
                          selectedColor: AppColors.primary.withValues(alpha: 0.2),
                          checkmarkColor: AppColors.primary,
                          labelStyle: AppTextStyles.labelSmall.copyWith(
                            color: isSelected ? AppColors.primary : (isDark ? Colors.white70 : Colors.black54),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 14),

                    LPTextField(
                      label: 'Referral Code (Optional)',
                      hint: 'e.g. FRIEND50',
                      controller: _referralCtrl,
                      prefixIcon: Icons.card_giftcard_rounded,
                      textInputAction: TextInputAction.done,
                    ).animate().fadeIn(delay: 440.ms).slideY(begin: 0.2),

                    const SizedBox(height: 32),

                    // Membership info card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.memberSilver.withValues(alpha: 0.08),
                            AppColors.memberGold.withValues(alpha: 0.05),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.memberSilver.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.memberSilver.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.card_membership_rounded,
                                color: AppColors.memberSilver, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Silver Member — Free Enrollment',
                                  style: AppTextStyles.titleSmall.copyWith(
                                    color: AppColors.memberSilver,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Customer starts with 0 loyalty points. Upgrade to Gold at Rs. 25,000+ spend.',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: isDark
                                        ? AppColors.textSecondaryDark
                                        : AppColors.textSecondaryLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 480.ms),

                    const SizedBox(height: 24),

                    LPButton(
                      label: 'Add Customer',
                      isLoading: _isLoading,
                      prefixIcon: Icons.person_add_rounded,
                      gradient: const LinearGradient(
                        colors: [AppColors.success, Color(0xFF059669)],
                      ),
                      onPressed: _save,
                    ).animate().fadeIn(delay: 550.ms).slideY(begin: 0.3),

                    SizedBox(
                        height: MediaQuery.of(context).padding.bottom + 32),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String label, bool isDark) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(
            color: AppColors.success,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: AppTextStyles.labelMedium.copyWith(
            color: isDark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondaryLight,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}
