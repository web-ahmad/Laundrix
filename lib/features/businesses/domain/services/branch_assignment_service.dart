// lib/features/businesses/domain/services/branch_assignment_service.dart

import 'dart:math' as math;
import '../entities/branch_entity.dart';

class BranchAssignmentService {
  /// Calculates the great-circle distance between two points on the Earth's surface using the Haversine formula.
  /// Returns distance in kilometers.
  static double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadiusKm = 6371.0;
    
    final double dLat = _degreesToRadians(lat2 - lat1);
    final double dLon = _degreesToRadians(lon2 - lon1);
    
    final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degreesToRadians(lat1)) * math.cos(_degreesToRadians(lat2)) *
        math.sin(dLon / 2) * math.sin(dLon / 2);
        
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _degreesToRadians(double degrees) {
    return degrees * math.pi / 180;
  }

  /// Sorts branches by distance from the given location.
  static List<BranchWithDistance> getNearbyBranches(
      List<BranchEntity> branches, double currentLat, double currentLng) {
    
    final validBranches = branches.where((b) => b.latitude != null && b.longitude != null).toList();
    
    final branchesWithDistance = validBranches.map((branch) {
      final distance = calculateDistance(
          currentLat, currentLng, branch.latitude!, branch.longitude!);
      return BranchWithDistance(branch: branch, distanceKm: distance);
    }).toList();

    branchesWithDistance.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return branchesWithDistance;
  }

  /// Suggests the closest active branch
  static BranchEntity? getNearestBranch(
      List<BranchEntity> branches, double currentLat, double currentLng) {
    final sorted = getNearbyBranches(branches, currentLat, currentLng);
    if (sorted.isEmpty) return null;
    // Prefer active branches
    final activeBranches = sorted.where((b) => b.branch.status == BranchStatus.active).toList();
    if (activeBranches.isNotEmpty) {
      return activeBranches.first.branch;
    }
    return sorted.first.branch;
  }
}

class BranchWithDistance {
  final BranchEntity branch;
  final double distanceKm;

  BranchWithDistance({required this.branch, required this.distanceKm});
}
