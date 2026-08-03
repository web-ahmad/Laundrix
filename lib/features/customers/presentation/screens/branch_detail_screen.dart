// lib/features/customers/presentation/screens/branch_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../businesses/domain/entities/branch_entity.dart';
import '../../../businesses/domain/entities/branch_entity.dart';
import '../../../businesses/presentation/providers/branch_provider.dart';
import '../../../settings/presentation/providers/service_provider.dart';
import '../../../../shared/widgets/lp_button.dart';

class BranchDetailScreen extends ConsumerWidget {
  final String branchId;

  const BranchDetailScreen({super.key, required this.branchId});

  Future<void> _openWhatsApp(BuildContext context, String? phone) async {
    if (phone == null || phone.isEmpty) return;
    final url = Uri.parse('whatsapp://send?phone=$phone');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      if (context.mounted) {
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final branchState = ref.watch(branchListProvider);
    
    final BranchEntity? branch = branchState.branches.cast<BranchEntity?>().firstWhere(
      (b) => b?.id == branchId,
      orElse: () => null,
    );

    if (branch == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Branch Not Found')),
        body: const Center(child: Text('The branch you are looking for does not exist.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(branch.name, style: AppTextStyles.titleLarge),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              Share.share('Check out ${branch.name} on LaundryPro!\nAddress: ${branch.address}\nContact: ${branch.phone}');
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Branch Image Placeholder
            Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
              ),
              child: const Center(
                child: Icon(Icons.store_outlined, size: 64, color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 24),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(branch.name, style: AppTextStyles.headlineSmall),
                      const SizedBox(height: 4),
                      Text(branch.address, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondaryLight)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: branch.status == BranchStatus.active ? AppColors.success.withValues(alpha: 0.1) : AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    branch.status == BranchStatus.active ? 'OPEN NOW' : 'CLOSED',
                    style: AppTextStyles.labelLarge.copyWith(
                      color: branch.status == BranchStatus.active ? AppColors.success : AppColors.error,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Quick Actions
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.phone_outlined,
                    label: 'Call',
                    color: AppColors.primary,
                    onTap: () => _makeCall(branch.phone),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.chat_outlined,
                    label: 'WhatsApp',
                    color: Colors.green,
                    onTap: () => _openWhatsApp(context, branch.whatsapp ?? branch.phone),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionButton(
                    icon: Icons.directions_outlined,
                    label: 'Navigate',
                    color: AppColors.info,
                    onTap: () {
                      // Handled from previous screen, could add map intent here too
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            
            Text('Timings', style: AppTextStyles.titleMedium),
            const SizedBox(height: 12),
            // Mock business hours
            _buildTimingRow('Monday - Friday', '09:00 AM - 09:00 PM', isDark),
            _buildTimingRow('Saturday', '10:00 AM - 08:00 PM', isDark),
            _buildTimingRow('Sunday', 'Closed', isDark, isClosed: true),
            
            const SizedBox(height: 32),
            
            Text('Available Services', style: AppTextStyles.titleMedium),
            const SizedBox(height: 12),
            Consumer(
              builder: (context, ref, child) {
                final serviceState = ref.watch(serviceProvider);
                if (serviceState.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                final branchServices = serviceState.services.where((s) {
                  return s.branchId == null || s.branchId == branch.id;
                }).toList();
                
                if (branchServices.isEmpty) {
                  return const Text('No services found.');
                }
                
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: branchServices.map((s) {
                    return _buildServiceChip('${s.name} (Rs ${s.price.toStringAsFixed(0)})');
                  }).toList(),
                );
              },
            ),
            
            const SizedBox(height: 48),
            LPButton(
              label: 'Place Online Order',
              onPressed: () {
                context.push('/online-order/${branch.id}');
              },
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 4),
            Text(label, style: AppTextStyles.labelMedium.copyWith(color: color, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildTimingRow(String day, String time, bool isDark, {bool isClosed = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(day, style: AppTextStyles.bodyMedium),
          Text(
            time, 
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: isClosed ? AppColors.error : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceChip(String label) {
    return Chip(
      label: Text(label),
      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
      labelStyle: AppTextStyles.labelMedium.copyWith(color: AppColors.primary),
      side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
    );
  }
}
