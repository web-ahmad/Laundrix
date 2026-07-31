// lib/features/businesses/presentation/screens/add_edit_branch_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../shared/widgets/lp_text_field.dart';

class AddEditBranchScreen extends ConsumerStatefulWidget {
  final String? branchId;

  const AddEditBranchScreen({super.key, this.branchId});

  @override
  ConsumerState<AddEditBranchScreen> createState() => _AddEditBranchScreenState();
}

class _AddEditBranchScreenState extends ConsumerState<AddEditBranchScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  final _phoneController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _postalCodeController = TextEditingController();
  
  bool _isLoading = false;
  LatLng? _selectedLocation;
  final MapController _mapController = MapController();
  
  static const LatLng _defaultInitialPosition = LatLng(31.5204, 74.3587); // Lahore

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _phoneController.dispose();
    _whatsappController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _postalCodeController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location services are disabled.')),
      );
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return;
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      final latLng = LatLng(position.latitude, position.longitude);
      setState(() {
        _selectedLocation = latLng;
        _isLoading = false;
      });
      _mapController.move(latLng, 15);
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _saveBranch() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedLocation == null) {
       ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select branch location on map'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    
    // TODO: Connect with BranchProvider to save data to Supabase/API
    // Currently pop the screen
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.branchId == null ? 'Add New Branch' : 'Edit Branch', style: AppTextStyles.titleLarge),
      ),
      body: _isLoading ? const Center(child: CircularProgressIndicator()) : SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Basic Details', style: AppTextStyles.titleMedium),
                const SizedBox(height: 16),
                LPTextField(
                  label: 'Branch Name',
                  hint: 'e.g. Downtown Branch',
                  controller: _nameController,
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                LPTextField(
                  label: 'Branch Code',
                  hint: 'e.g. BR-001',
                  controller: _codeController,
                ),
                const SizedBox(height: 32),
                
                Text('Contact Information', style: AppTextStyles.titleMedium),
                const SizedBox(height: 16),
                LPTextField(
                  label: 'Phone Number',
                  hint: '+92 300 0000000',
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                LPTextField(
                  label: 'WhatsApp Number',
                  hint: '+92 300 0000000',
                  controller: _whatsappController,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 16),
                LPTextField(
                  label: 'Email',
                  hint: 'branch@example.com',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 32),
                
                Text('Location Details', style: AppTextStyles.titleMedium),
                const SizedBox(height: 16),
                LPTextField(
                  label: 'Full Address',
                  hint: '123 Main St...',
                  controller: _addressController,
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: LPTextField(label: 'City', controller: _cityController)),
                    const SizedBox(width: 16),
                    Expanded(child: LPTextField(label: 'State/Province', controller: _stateController)),
                  ],
                ),
                const SizedBox(height: 16),
                LPTextField(label: 'Postal Code', controller: _postalCodeController),
                
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Pin Location on Map', style: AppTextStyles.titleMedium),
                    TextButton.icon(
                      onPressed: _getCurrentLocation,
                      icon: const Icon(Icons.my_location),
                      label: const Text('Use Current'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  height: 250,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _defaultInitialPosition,
                      initialZoom: 12.0,
                      onTap: (tapPosition, latLng) {
                        setState(() {
                          _selectedLocation = latLng;
                        });
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.laundrypro.app',
                      ),
                      if (_selectedLocation != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: _selectedLocation!,
                              width: 40,
                              height: 40,
                              child: const Icon(Icons.location_on, color: AppColors.primary, size: 40),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 40),
                LPButton(
                  label: 'Save Branch',
                  onPressed: _saveBranch,
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
