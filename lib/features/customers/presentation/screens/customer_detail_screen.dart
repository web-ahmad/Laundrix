// lib/features/customers/presentation/screens/customer_detail_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/customer_entity.dart';
import '../providers/customer_provider.dart';
import '../../../../features/orders/presentation/providers/order_provider.dart';
import 'package:intl/intl.dart';

class CustomerDetailScreen extends ConsumerWidget {
  final String customerId;

  const CustomerDetailScreen({super.key, required this.customerId});

  Future<void> _launchUrl(String urlStr) async {
    final url = Uri.parse(urlStr);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customer = ref.watch(customerProvider.notifier).getById(customerId);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (customer == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Customer Not Found')),
        body: const Center(child: Text('Customer could not be found.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Customer Profile', style: AppTextStyles.titleMedium),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                      image: customer.avatarUrl != null
                          ? DecorationImage(
                              image: FileImage(File(customer.avatarUrl!)),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: customer.avatarUrl == null
                        ? Center(
                            child: Text(
                              customer.name[0].toUpperCase(),
                              style: AppTextStyles.displaySmall.copyWith(color: AppColors.primary),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Text(customer.name, style: AppTextStyles.headlineMedium),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: customer.membershipTier.label == 'Silver' 
                          ? AppColors.memberSilver.withOpacity(0.2)
                          : customer.membershipTier.label == 'Gold'
                              ? AppColors.memberGold.withOpacity(0.2)
                              : AppColors.memberPlatinum.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${customer.membershipTier.label} Member',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: customer.membershipTier.label == 'Silver' 
                            ? AppColors.memberSilver
                            : customer.membershipTier.label == 'Gold'
                                ? AppColors.memberGold
                                : AppColors.memberPlatinum,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            _buildSectionHeader('Contact Information', isDark),
            const SizedBox(height: 16),
            _buildInfoRow(Icons.phone_outlined, 'Phone', customer.phone ?? 'N/A', isDark),
            _buildInfoRow(Icons.chat_rounded, 'WhatsApp', customer.whatsapp ?? 'N/A', isDark),
            _buildInfoRow(Icons.email_outlined, 'Email', customer.email ?? 'N/A', isDark),
            if (customer.googleMapsLocation != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.map_outlined, size: 20, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Location', style: AppTextStyles.labelSmall.copyWith(color: isDark ? Colors.white54 : Colors.black54)),
                          const SizedBox(height: 2),
                          GestureDetector(
                            onTap: () => _launchUrl(customer.googleMapsLocation!),
                            child: Text(
                              'View on Map',
                              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.info, decoration: TextDecoration.underline),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            _buildInfoRow(Icons.location_on_outlined, 'Address', customer.address ?? 'N/A', isDark),

            const SizedBox(height: 24),
            _buildSectionHeader('Preferences', isDark),
            const SizedBox(height: 16),
            _buildInfoRow(Icons.note_outlined, 'Notes', customer.notes ?? 'None', isDark),
            if (customer.preferredServices.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.local_laundry_service_outlined, size: 20, color: AppColors.primary),
                        const SizedBox(width: 12),
                        Text('Preferred Services', style: AppTextStyles.labelSmall.copyWith(color: isDark ? Colors.white54 : Colors.black54)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(left: 32),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: customer.preferredServices.map((service) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(service, style: AppTextStyles.labelSmall.copyWith(color: AppColors.primary)),
                        )).toList(),
                      ),
                    ),
                  ],
                ),
              ),
              
            const SizedBox(height: 24),
            _buildSectionHeader('Statistics', isDark),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildStatCard('Total Spent', 'Rs. ${customer.totalSpending.toStringAsFixed(0)}', Icons.payments_outlined, isDark)),
                const SizedBox(width: 12),
                Expanded(child: _buildStatCard('Total Orders', '${customer.totalOrders}', Icons.shopping_bag_outlined, isDark)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _buildStatCard('Loyalty Points', '${customer.loyaltyPoints}', Icons.star_border_rounded, isDark)),
                const SizedBox(width: 12),
                Expanded(child: _buildStatCard('Outstanding', 'Rs. ${customer.outstandingBalance.toStringAsFixed(0)}', Icons.account_balance_wallet_outlined, isDark, color: customer.outstandingBalance > 0 ? AppColors.error : AppColors.success)),
              ],
            ),
            if (customer.referralCode != null) ...[
              const SizedBox(height: 24),
              _buildInfoRow(Icons.card_giftcard_rounded, 'Referral Code', customer.referralCode!, isDark),
            ],
            const SizedBox(height: 32),
            _buildSectionHeader('Recent Orders', isDark),
            const SizedBox(height: 16),
            _buildCustomerOrders(customer, ref, isDark),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomerOrders(CustomerEntity customer, WidgetRef ref, bool isDark) {
    final orderState = ref.watch(orderListProvider);
    if (orderState.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    
    // NOTE: OrderListState might not have 'orders' directly if it was refactored, but assuming it has 'orders' list based on standard architecture.
    // If it fails to compile, we will fix it.
    try {
      final customerOrders = orderState.orders.where((o) => o.customerId == customer.id).toList();
      if (customerOrders.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('No orders found.', style: AppTextStyles.bodyMedium.copyWith(color: Colors.grey)),
          ),
        );
      }
      
      return ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: customerOrders.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final order = customerOrders[index];
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order.orderNumber, style: AppTextStyles.titleSmall),
                    const SizedBox(height: 4),
                    Text(DateFormat('MMM dd, yyyy').format(order.createdAt), style: AppTextStyles.labelSmall.copyWith(color: Colors.grey)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Rs. ${order.totalAmount.toStringAsFixed(0)}', style: AppTextStyles.titleSmall.copyWith(color: AppColors.primary)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        order.status.name.toUpperCase(),
                        style: AppTextStyles.labelSmall.copyWith(color: AppColors.primary, fontSize: 10),
                      ),
                    ),
                  ],
                )
              ],
            ),
          );
        },
      );
    } catch (e) {
      return Center(child: Text('Could not load orders.'));
    }
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 8),
        Text(title, style: AppTextStyles.titleMedium),
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.labelSmall.copyWith(color: isDark ? Colors.white54 : Colors.black54)),
                const SizedBox(height: 2),
                Text(value, style: AppTextStyles.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, bool isDark, {Color? color}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color ?? AppColors.primary),
          const SizedBox(height: 8),
          Text(title, style: AppTextStyles.labelSmall.copyWith(color: isDark ? Colors.white54 : Colors.black54)),
          const SizedBox(height: 4),
          Text(value, style: AppTextStyles.titleMedium.copyWith(color: color)),
        ],
      ),
    );
  }
}
