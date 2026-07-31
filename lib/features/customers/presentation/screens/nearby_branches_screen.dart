// lib/features/customers/presentation/screens/nearby_branches_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../businesses/domain/entities/branch_entity.dart';
import '../../../businesses/domain/services/branch_assignment_service.dart';
import '../../../businesses/presentation/providers/branch_provider.dart';

class NearbyBranchesScreen extends ConsumerStatefulWidget {
  const NearbyBranchesScreen({super.key});

  @override
  ConsumerState<NearbyBranchesScreen> createState() => _NearbyBranchesScreenState();
}

class _NearbyBranchesScreenState extends ConsumerState<NearbyBranchesScreen> {
  final MapController _mapController = MapController();
  Position? _currentPosition;
  bool _isLoading = true;
  List<BranchWithDistance> _nearbyBranches = [];

  @override
  void initState() {
    super.initState();
    _checkLocationAndFetchBranches();
  }
  
  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _checkLocationAndFetchBranches() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showError('Location services are disabled.');
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showError('Location permissions are denied');
        return;
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      _showError('Location permissions are permanently denied.');
      return;
    }

    try {
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      if (mounted) {
        setState(() {
          _currentPosition = position;
        });
      }
      _processBranches();
    } catch (e) {
      _showError('Error getting location: $e');
    }
  }

  void _processBranches() {
    final branchState = ref.read(branchListProvider);
    if (_currentPosition != null && branchState.branches.isNotEmpty) {
      final sorted = BranchAssignmentService.getNearbyBranches(
          branchState.branches, _currentPosition!.latitude, _currentPosition!.longitude);
      
      setState(() {
        _nearbyBranches = sorted;
        _isLoading = false;
      });

      if (sorted.isNotEmpty) {
        _mapController.move(
          LatLng(sorted.first.branch.latitude!, sorted.first.branch.longitude!), 12.0
        );
      }
    } else {
       setState(() {
        _isLoading = false;
      });
    }
  }
  
  void _showError(String message) {
    if (mounted) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _openWhatsApp(String? phone) async {
    if (phone == null || phone.isEmpty) return;
    final url = Uri.parse('whatsapp://send?phone=$phone');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('WhatsApp not installed')));
      }
    }
  }

  Future<void> _makeCall(String? phone) async {
    if (phone == null || phone.isEmpty) return;
    final url = Uri.parse('tel:$phone');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  Future<void> _navigateToGoogleMaps(double lat, double lng) async {
    final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(branchListProvider, (previous, next) {
      if (!next.isLoading && next.branches.isNotEmpty && _currentPosition != null) {
        _processBranches();
      }
    });

    final List<Marker> markers = _nearbyBranches.map((b) {
      return Marker(
        point: LatLng(b.branch.latitude!, b.branch.longitude!),
        width: 40,
        height: 40,
        child: GestureDetector(
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${b.branch.name}: ${b.distanceKm.toStringAsFixed(1)} km away'), duration: const Duration(seconds: 2))
            );
          },
          child: const Icon(Icons.location_on, color: AppColors.primary, size: 40),
        ),
      );
    }).toList();
    
    if (_currentPosition != null) {
      markers.add(
        Marker(
          point: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
          width: 40,
          height: 40,
          child: const Icon(Icons.my_location, color: Colors.blue, size: 40),
        )
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Find Nearby Branch', style: AppTextStyles.titleLarge),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator()) 
        : Column(
            children: [
              Expanded(
                flex: 4,
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _currentPosition != null 
                        ? LatLng(_currentPosition!.latitude, _currentPosition!.longitude)
                        : const LatLng(31.5204, 74.3587),
                    initialZoom: 12.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.laundrypro.app',
                    ),
                    MarkerLayer(markers: markers),
                  ],
                ),
              ),
              Expanded(
                flex: 5,
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, -5))
                    ]
                  ),
                  child: _nearbyBranches.isEmpty 
                    ? const Center(child: Text('No branches found nearby.'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _nearbyBranches.length,
                        itemBuilder: (context, index) {
                          final branchData = _nearbyBranches[index];
                          final branch = branchData.branch;
                          return _buildBranchCard(branch, branchData.distanceKm);
                        },
                      ),
                ),
              ),
            ],
          ),
    );
  }

  Widget _buildBranchCard(BranchEntity branch, double distance) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final timeEstimate = (distance / 40.0 * 60).round(); // rough estimate 40km/h
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(branch.name, style: AppTextStyles.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              Text('${distance.toStringAsFixed(1)} km', style: AppTextStyles.labelLarge.copyWith(color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.directions_car_outlined, size: 16, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
              const SizedBox(width: 4),
              Text('~ $timeEstimate mins drive', style: AppTextStyles.bodySmall),
              const SizedBox(width: 16),
              if (branch.status == BranchStatus.active)
                Text('• Open Now', style: AppTextStyles.bodySmall.copyWith(color: AppColors.success)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                icon: const Icon(Icons.phone_outlined, color: AppColors.primary),
                onPressed: () => _makeCall(branch.phone),
                tooltip: 'Call',
              ),
              IconButton(
                icon: const Icon(Icons.chat_outlined, color: Colors.green),
                onPressed: () => _openWhatsApp(branch.whatsapp ?? branch.phone),
                tooltip: 'WhatsApp',
              ),
              IconButton(
                icon: const Icon(Icons.directions_outlined, color: AppColors.info),
                onPressed: () {
                  if (branch.latitude != null && branch.longitude != null) {
                    _navigateToGoogleMaps(branch.latitude!, branch.longitude!);
                  }
                },
                tooltip: 'Navigate',
              ),
              ElevatedButton(
                onPressed: () {
                   context.push('/branch-detail/${branch.id}');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: const Text('View & Order'),
              ),
            ],
          )
        ],
      ),
    );
  }
}
