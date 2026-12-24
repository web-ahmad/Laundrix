// lib/features/orders/presentation/screens/order_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../shared/widgets/lp_order_status_badge.dart';
import '../../../orders/presentation/providers/order_provider.dart';
import '../../domain/entities/order_entity.dart';
import '../../../businesses/presentation/providers/business_provider.dart';
import '../../../customers/presentation/providers/customer_provider.dart';
import '../../../invoices/domain/services/invoice_service.dart';
import '../../../workforce/presentation/widgets/work_assignment_sheet.dart';

class OrderDetailScreen extends ConsumerWidget {
  final String orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  /// Print / share — teeno actions ek hi jagah, taake error handling ek hi ho.
  Future<void> _handleInvoiceAction(
    BuildContext context,
    WidgetRef ref,
    OrderEntity order,
    String action,
  ) async {
    final business = ref.read(businessSettingsProvider);
    final messenger = ScaffoldMessenger.of(context);

    try {
      switch (action) {
        case 'print_thermal':
          await invoiceService.printThermal(order: order, business: business);
          break;
        case 'print_a4':
          await invoiceService.printA4(order: order, business: business);
          break;
        case 'share_pdf':
          await invoiceService.shareInvoice(order: order, business: business);
          break;
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Invoice nahi ban saka: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(orderListProvider.notifier).getById(orderId);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order Not Found')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline_rounded,
                  color: AppColors.error, size: 48),
              const SizedBox(height: 16),
              Text('Order could not be found.',
                  style: AppTextStyles.bodyMedium),
              const SizedBox(height: 24),
              LPButton(label: 'Go Back', onPressed: () => context.pop()),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : const Color(0xFFF0F4F8), // Slightly darker bg for receipt contrast
      appBar: AppBar(
        title: Text('Order ${order.orderNumber}'),
        centerTitle: true,
        actions: [
          // Invoice / receipt actions
          PopupMenuButton<String>(
            icon: const Icon(Icons.receipt_long_rounded),
            tooltip: 'Invoice',
            onSelected: (action) =>
                _handleInvoiceAction(context, ref, order, action),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'print_thermal',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.receipt_rounded, size: 20),
                  title: Text('Print Receipt (80mm)'),
                ),
              ),
              PopupMenuItem(
                value: 'print_a4',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.print_rounded, size: 20),
                  title: Text('Print Invoice (A4)'),
                ),
              ),
              PopupMenuDivider(),
              PopupMenuItem(
                value: 'share_pdf',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.picture_as_pdf_rounded, size: 20),
                  title: Text('Send Invoice PDF'),
                  subtitle: Text('WhatsApp, Email, ...',
                      style: TextStyle(fontSize: 11)),
                ),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.assignment_ind_rounded),
            tooltip: 'Assign work',
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => WorkAssignmentSheet(orderId: order.id),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.share_rounded),
            tooltip: 'WhatsApp status update',
            onPressed: () async {
              final itemsList = order.garments.map((g) => '- ${g.quantity}x ${g.category} (${g.serviceType})').join('\n');
              final cleanPhone = order.customerPhone != null ? order.customerPhone!.replaceAll(RegExp(r'\D'), '') : '';
              
              // Get actual credentials if available from newly created customer
              final customer = order.customerId != null ? ref.read(customerProvider.notifier).getById(order.customerId!) : null;
              final username = customer?.email ?? '$cleanPhone@laundrypro.app';
              final password = customer?.tempPassword;
              
              String text = 'Hello ${order.customerName},\n\nYour LaundryPro order #${order.orderNumber} is currently ${order.status.label}.\n\nOrder Details:\n$itemsList\n\nTotal: Rs. ${order.totalAmount}\n\n'
                           'Track your order status on our Customer Portal:\n'
                           'Username: $username\n';
              if (password != null) {
                text += 'Password: $password\n\n';
              } else {
                text += '\n'; // If not a new customer, password is not shown again for security
              }
              text += 'Thank you for choosing us!';

              final phone = cleanPhone;
              final url = Uri.parse('https://wa.me/$phone?text=${Uri.encodeComponent(text)}');
              try {
                await launchUrl(url, mode: LaunchMode.externalApplication);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Could not open WhatsApp')),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    children: [
                      _ReceiptCard(order: order, isDark: isDark),
                      const SizedBox(height: 32),
                      _StatusTimeline(history: order.statusHistory, isDark: isDark),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Bottom Actions
          Container(
            padding: EdgeInsets.fromLTRB(
                20, 16, 20, MediaQuery.of(context).padding.bottom + 16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              border: Border(
                  top: BorderSide(
                      color: isDark ? AppColors.borderDark : AppColors.borderLight)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: LPButton(
                    label: 'Print Thermal',
                    prefixIcon: Icons.print_rounded,
                    backgroundColor: isDark ? AppColors.surfaceDark2 : AppColors.surfaceLight2,
                    onPressed: () => _handleInvoiceAction(
                        context, ref, order, 'print_thermal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LPButton(
                    label: 'Update Status',
                    prefixIcon: Icons.edit_note_rounded,
                    onPressed: () => _showStatusUpdateDialog(context, ref, order),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showStatusUpdateDialog(BuildContext context, WidgetRef ref, OrderEntity order) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Update Status', style: AppTextStyles.titleLarge),
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: OrderStatus.values.map((s) {
                  final isCurrent = order.status == s;
                  return GestureDetector(
                    onTap: () async {
                      if (!isCurrent) {
                        await ref.read(orderListProvider.notifier).updateStatus(order.id, s);
                      }
                      if (context.mounted) Navigator.pop(ctx);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: isCurrent ? AppColors.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isCurrent ? AppColors.primary : (isDark ? AppColors.borderDark : AppColors.borderLight),
                        ),
                      ),
                      child: Text(
                        s.label,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: isCurrent ? Colors.white : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

class _ReceiptCard extends StatelessWidget {
  final OrderEntity order;
  final bool isDark;

  const _ReceiptCard({required this.order, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(8), // Thermal receipts usually have straight or slightly rounded edges
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Zig-zag top edge simulation (optional, just using padding for now)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                // Store Info
                const Icon(Icons.local_laundry_service_rounded,
                    size: 40, color: AppColors.primary),
                const SizedBox(height: 12),
                Text('LAUNDRYPRO AI',
                    style: AppTextStyles.headlineSmall.copyWith(
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w800,
                    )),
                const SizedBox(height: 4),
                Text('123 Clean Street, Laundry City\nPhone: (555) 123-4567',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    )),
                
                const SizedBox(height: 24),
                _dashedLine(isDark),
                const SizedBox(height: 24),

                // Order Info
                _receiptRow('ORDER NO', order.orderNumber, isDark, boldValue: true),
                _receiptRow('DATE', DateFormat('dd/MM/yyyy HH:mm').format(order.createdAt), isDark),
                _receiptRow('CUSTOMER', order.customerName ?? 'Guest', isDark),
                _receiptRow('PHONE', order.customerPhone ?? '—', isDark),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('STATUS', style: AppTextStyles.bodySmall.copyWith(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    )),
                    LPOrderStatusBadge(status: order.status.key),
                  ],
                ),
                const SizedBox(height: 12),
                
                // AI Delivery Estimate Badge
                if (order.status != OrderStatus.delivered)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.memberGold.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.memberGold.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.auto_awesome_rounded, color: AppColors.memberGold, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'AI Estimate: Completes today at 6:00 PM',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.memberGold,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 24),
                _dashedLine(isDark),
                const SizedBox(height: 24),

                // Items Header
                Row(
                  children: [
                    Expanded(flex: 3, child: Text('ITEM', style: AppTextStyles.labelSmall.copyWith(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight))),
                    Expanded(flex: 1, child: Text('QTY', textAlign: TextAlign.center, style: AppTextStyles.labelSmall.copyWith(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight))),
                    Expanded(flex: 2, child: Text('PRICE', textAlign: TextAlign.right, style: AppTextStyles.labelSmall.copyWith(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight))),
                  ],
                ),
                const SizedBox(height: 12),

                // Items
                ...order.garments.map((g) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(g.category, style: AppTextStyles.bodyMedium.copyWith(
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                              fontWeight: FontWeight.w600,
                            )),
                            Text(g.serviceType, style: AppTextStyles.bodySmall.copyWith(
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                              fontSize: 10,
                            )),
                            if (g.hasDamage)
                              Text('Note: ${g.damageNotes}', style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.error,
                                fontSize: 10,
                              )),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text('${g.quantity}', textAlign: TextAlign.center, style: AppTextStyles.bodyMedium.copyWith(
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        )),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(g.totalPrice.toStringAsFixed(0), textAlign: TextAlign.right, style: AppTextStyles.bodyMedium.copyWith(
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        )),
                      ),
                    ],
                  ),
                )),

                const SizedBox(height: 16),
                _dashedLine(isDark),
                const SizedBox(height: 16),

                // Totals
                _receiptRow('SUBTOTAL', order.subtotal.toStringAsFixed(0), isDark),
                if (order.discount > 0)
                  _receiptRow('DISCOUNT', '-${order.discount.toStringAsFixed(0)}', isDark),
                if (order.tax > 0)
                  _receiptRow('TAX', order.tax.toStringAsFixed(0), isDark),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('TOTAL', style: AppTextStyles.titleMedium.copyWith(
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    )),
                    Text('Rs. ${order.totalAmount.toStringAsFixed(0)}', style: AppTextStyles.headlineSmall.copyWith(
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    )),
                  ],
                ),
                const SizedBox(height: 8),
                _receiptRow('PAID', order.paidAmount.toStringAsFixed(0), isDark),
                _receiptRow('BALANCE', order.outstandingAmount.toStringAsFixed(0), isDark, boldValue: true),

                const SizedBox(height: 24),
                _dashedLine(isDark),
                const SizedBox(height: 24),

                // QR Code
                if (order.qrCode != null) ...[
                  Container(
                    padding: const EdgeInsets.all(8),
                    color: Colors.white,
                    child: QrImageView(
                      data: order.qrCode!,
                      version: QrVersions.auto,
                      size: 120,
                      gapless: false,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('Scan to track order', style: AppTextStyles.bodySmall.copyWith(
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  )),
                ],
                
                const SizedBox(height: 24),
                Text('Thank you for choosing LaundryPro AI!', textAlign: TextAlign.center, style: AppTextStyles.bodyMedium.copyWith(
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  fontWeight: FontWeight.w600,
                )),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1);
  }

  Widget _receiptRow(String label, String value, bool isDark, {bool boldValue = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodySmall.copyWith(
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          )),
          Text(value, style: AppTextStyles.bodyMedium.copyWith(
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            fontWeight: boldValue ? FontWeight.w700 : FontWeight.w500,
          )),
        ],
      ),
    );
  }

  Widget _dashedLine(bool isDark) {
    return Row(
      children: List.generate(
        40,
        (index) => Expanded(
          child: Container(
            color: index % 2 == 0 
                ? Colors.transparent 
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
            height: 1,
          ),
        ),
      ),
    );
  }
}

class _StatusTimeline extends StatelessWidget {
  final List<dynamic> history;
  final bool isDark;

  const _StatusTimeline({required this.history, required this.isDark});

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Order Timeline', style: AppTextStyles.titleMedium),
          const SizedBox(height: 16),
          ...history.reversed.map((h) {
            final hMap = h as Map<String, dynamic>;
            final statusStr = hMap['status'] as String? ?? 'unknown';
            final dateStr = hMap['at'] as String?;
            final byStr = hMap['by'] as String?;
            
            final status = OrderStatus.values.firstWhere(
              (e) => e.name == statusStr || e.key == statusStr, 
              orElse: () => OrderStatus.pending
            );
            DateTime? date;
            if (dateStr != null) {
              date = DateTime.tryParse(dateStr);
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 4, right: 16),
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(status.label, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
                        if (date != null)
                          Text(DateFormat('dd MMM yyyy, HH:mm').format(date), 
                               style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondaryLight)),
                        if (byStr != null)
                          Text('By: $byStr', 
                               style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondaryLight, fontSize: 10)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
