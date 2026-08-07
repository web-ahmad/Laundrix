import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../businesses/presentation/providers/business_provider.dart';
import '../../../invoices/domain/services/invoice_service.dart';
import '../../../orders/domain/entities/order_entity.dart';
import '../providers/customer_portal_provider.dart';

/// Customer ka order tracking — live.
///
/// Status Supabase Realtime se aata hai, is liye shop mein staff jaise hi
/// status badalta hai, customer ki screen khud badal jati hai.
class OrderTrackingScreen extends ConsumerWidget {
  const OrderTrackingScreen({super.key, required this.orderId});

  final String orderId;

  /// Tracking pe wo stages jo customer ko maani rakhte hain.
  static const _stages = [
    OrderStatus.pending,
    OrderStatus.washing,
    OrderStatus.ironing,
    OrderStatus.packing,
    OrderStatus.ready,
    OrderStatus.outForDelivery,
    OrderStatus.delivered,
  ];

  static final _dateFmt = DateFormat('d MMM yyyy');
  static final _timeFmt = DateFormat('d MMM, h:mm a');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final live = ref.watch(orderTrackingProvider(orderId));

    // Realtime nested rows nahi deta, is liye list wali copy fallback hai —
    // us mein garments aur payments mojood hote hain.
    final cached = ref.watch(myOrdersProvider.notifier).getById(orderId);
    final order = live.valueOrNull ?? cached;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        title: Text(order == null ? 'Track Order' : order.orderNumber),
        actions: [
          if (order != null)
            IconButton(
              tooltip: 'Invoice',
              icon: const Icon(Icons.receipt_long_rounded),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  await invoiceService.shareInvoice(
                    order: cached ?? order,
                    business: ref.read(businessSettingsProvider),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Invoice nahi ban saka: $e'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              },
            ),
        ],
      ),
      body: order == null
          ? _loadingOrMissing(live, isDark)
          : RefreshIndicator(
              onRefresh: () => ref.read(myOrdersProvider.notifier).fetch(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  _statusHero(order, isDark),
                  const SizedBox(height: 20),
                  _timeline(order, isDark),
                  const SizedBox(height: 20),
                  _detailsCard(order, isDark),
                  const SizedBox(height: 16),
                  _itemsCard(context, ref, order, isDark),
                  const SizedBox(height: 16),
                  _paymentCard(context, order, cached, isDark),
                  if (order.status == OrderStatus.delivered) ...[
                    const SizedBox(height: 16),
                    _rateCard(context, order, isDark),
                  ],
                  const SizedBox(height: 16),
                  _helpCard(context, order, isDark),
                ],
              ),
            ),
    );
  }

  Widget _loadingOrMissing(AsyncValue<OrderEntity?> live, bool isDark) {
    return live.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text('Order load nahi hua\n$e',
              textAlign: TextAlign.center, style: AppTextStyles.bodySmall),
        ),
      ),
      data: (_) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off_rounded,
                  size: 48, color: AppColors.error),
              const SizedBox(height: 12),
              Text('Ye order nahi mila',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  )),
            ],
          ),
        ),
      ),
    );
  }

  // ── Hero ──────────────────────────────────────────────────────────────────
  Widget _statusHero(OrderEntity order, bool isDark) {
    final delivered = order.status == OrderStatus.delivered;
    final cancelled = order.status == OrderStatus.cancelled;

    final color = cancelled
        ? AppColors.error
        : (delivered ? AppColors.success : AppColors.primary);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.14),
            color.withValues(alpha: 0.04),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(_statusIcon(order.status), color: color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order.status.label,
                        style: AppTextStyles.titleMedium.copyWith(color: color)),
                    Text(
                      _statusMessage(order),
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
          if (!cancelled && order.deliveryDate != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.surfaceDark.withValues(alpha: 0.6)
                    : Colors.white.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(delivered ? Icons.check_rounded : Icons.schedule_rounded,
                      size: 16, color: color),
                  const SizedBox(width: 8),
                  Text(
                    delivered
                        ? 'Delivered ${_dateFmt.format(order.updatedAt)}'
                        : 'Expected ${_dateFmt.format(order.deliveryDate!)}'
                            '${order.deliveryTime != null ? ' · ${order.deliveryTime}' : ''}',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  String _statusMessage(OrderEntity order) {
    switch (order.status) {
      case OrderStatus.pending:
        return 'Aap ka order mil gaya hai';
      case OrderStatus.washing:
        return 'Kapre dhulai mein hain';
      case OrderStatus.drying:
        return 'Sukhaye ja rahe hain';
      case OrderStatus.ironing:
        return 'Istri ho rahi hai';
      case OrderStatus.packing:
        return 'Packing ho rahi hai';
      case OrderStatus.ready:
        return 'Order taiyar hai';
      case OrderStatus.outForDelivery:
        return 'Raaste mein hai';
      case OrderStatus.delivered:
        return 'Pohanch gaya — shukriya!';
      case OrderStatus.cancelled:
        return 'Ye order cancel ho gaya';
    }
  }

  IconData _statusIcon(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return Icons.receipt_long_rounded;
      case OrderStatus.washing:
      case OrderStatus.drying:
        return Icons.local_laundry_service_rounded;
      case OrderStatus.ironing:
        return Icons.iron_rounded;
      case OrderStatus.packing:
        return Icons.inventory_2_rounded;
      case OrderStatus.ready:
        return Icons.check_circle_outline_rounded;
      case OrderStatus.outForDelivery:
        return Icons.local_shipping_rounded;
      case OrderStatus.delivered:
        return Icons.done_all_rounded;
      case OrderStatus.cancelled:
        return Icons.cancel_outlined;
    }
  }

  // ── Timeline ──────────────────────────────────────────────────────────────
  Widget _timeline(OrderEntity order, bool isDark) {
    if (order.status == OrderStatus.cancelled) {
      return const SizedBox.shrink();
    }

    final currentIndex = _stages.indexOf(order.status);

    // Drying alag stage nahi dikhate — customer ke liye wo washing ka hissa hai.
    final effectiveIndex = order.status == OrderStatus.drying
        ? _stages.indexOf(OrderStatus.washing)
        : currentIndex;

    // Har stage ka waqt status_history se — jo hua hai us ki tareekh dikhti hai.
    final times = <String, DateTime>{};
    for (final entry in order.statusHistory) {
      final key = entry['status']?.toString();
      final at = entry['at']?.toString();
      if (key != null && at != null) {
        times[key] = DateTime.tryParse(at) ?? DateTime.now();
      }
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Progress',
              style: AppTextStyles.cardTitle.copyWith(
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
              )),
          const SizedBox(height: 16),
          ...List.generate(_stages.length, (i) {
            final stage = _stages[i];
            final done = effectiveIndex >= i;
            final isCurrent = effectiveIndex == i;
            final isLast = i == _stages.length - 1;
            final at = times[stage.key];

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: done
                              ? AppColors.primary
                              : (isDark
                                  ? AppColors.surfaceDark2
                                  : AppColors.surfaceLight2),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: done
                                ? AppColors.primary
                                : (isDark
                                    ? AppColors.borderDark
                                    : AppColors.borderLight),
                            width: 2,
                          ),
                        ),
                        child: done
                            ? const Icon(Icons.check_rounded,
                                size: 13, color: Colors.white)
                            : null,
                      ),
                      if (!isLast)
                        Expanded(
                          child: Container(
                            width: 2,
                            margin: const EdgeInsets.symmetric(vertical: 2),
                            color: effectiveIndex > i
                                ? AppColors.primary
                                : (isDark
                                    ? AppColors.borderDark
                                    : AppColors.borderLight),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            stage.label,
                            style: (isCurrent
                                    ? AppTextStyles.labelMedium
                                    : AppTextStyles.bodyMedium)
                                .copyWith(
                              color: done
                                  ? (isDark
                                      ? AppColors.textPrimaryDark
                                      : AppColors.textPrimaryLight)
                                  : (isDark
                                      ? AppColors.textTertiaryDark
                                      : AppColors.textTertiaryLight),
                            ),
                          ),
                          if (at != null)
                            Text(_timeFmt.format(at),
                                style: AppTextStyles.bodySmall.copyWith(
                                  fontSize: 11,
                                  color: isDark
                                      ? AppColors.textSecondaryDark
                                      : AppColors.textSecondaryLight,
                                )),
                        ],
                      ),
                    ),
                  ),
                  if (isCurrent)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('Now',
                          style: AppTextStyles.labelSmall
                              .copyWith(color: AppColors.primary)),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── Details ───────────────────────────────────────────────────────────────
  Widget _detailsCard(OrderEntity order, bool isDark) {
    return _card(
      isDark: isDark,
      title: 'Order Details',
      children: [
        _row('Order number', order.orderNumber, isDark),
        _row('Placed on', _timeFmt.format(order.createdAt), isDark),
        if (order.serviceType != null)
          _row('Service', order.serviceType!, isDark),
        if (order.priority != OrderPriority.normal)
          _row('Priority', order.priority.label, isDark),
        if (order.pickupDate != null)
          _row('Pickup', _dateFmt.format(order.pickupDate!), isDark),
        if (order.deliveryDate != null)
          _row('Delivery', _dateFmt.format(order.deliveryDate!), isDark),
        if ((order.notes ?? '').isNotEmpty)
          _row('Instructions', order.notes!, isDark),
      ],
    );
  }

  // ── Items ─────────────────────────────────────────────────────────────────
  Widget _itemsCard(
      BuildContext context, WidgetRef ref, OrderEntity order, bool isDark) {
    // Live copy mein garments nahi hote — alag se laate hain.
    final itemsAsync = ref.watch(orderItemsProvider(order.id));
    final items = order.garments.isNotEmpty
        ? order.garments
        : (itemsAsync.valueOrNull ?? const <GarmentItem>[]);

    if (items.isEmpty) {
      return _card(
        isDark: isDark,
        title: 'Items',
        children: [
          Text('Items ki tafseel abhi darj nahi hui.',
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              )),
        ],
      );
    }

    return _card(
      isDark: isDark,
      title: 'Items  ·  ${order.totalItems} pieces',
      children: [
        ...items.map((g) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: Text('${g.quantity}',
                        style: AppTextStyles.labelMedium
                            .copyWith(color: AppColors.primary)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(g.category,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.textPrimaryLight,
                            )),
                        Text(
                          g.hasDamage
                              ? '${g.serviceType} · Damage noted'
                              : g.serviceType,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: g.hasDamage
                                ? AppColors.warning
                                : (isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text('Rs. ${g.totalPrice.toStringAsFixed(0)}',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      )),
                ],
              ),
            )),
      ],
    );
  }

  // ── Payment ───────────────────────────────────────────────────────────────
  Widget _paymentCard(BuildContext context, OrderEntity order,
      OrderEntity? cached, bool isDark) {
    final full = cached ?? order;
    final due = full.outstandingAmount;

    return _card(
      isDark: isDark,
      title: 'Payment',
      children: [
        _row('Subtotal', 'Rs. ${full.subtotal.toStringAsFixed(0)}', isDark),
        if (full.membershipDiscount > 0)
          _row('Member discount',
              '- Rs. ${full.membershipDiscount.toStringAsFixed(0)}', isDark,
              valueColor: AppColors.success),
        if (full.couponDiscount > 0)
          _row('Coupon', '- Rs. ${full.couponDiscount.toStringAsFixed(0)}',
              isDark,
              valueColor: AppColors.success),
        if (full.manualDiscount > 0)
          _row('Discount', '- Rs. ${full.manualDiscount.toStringAsFixed(0)}',
              isDark,
              valueColor: AppColors.success),
        if (full.tax > 0)
          _row('Tax', 'Rs. ${full.tax.toStringAsFixed(0)}', isDark),
        const Divider(height: 20),
        _row('Total', 'Rs. ${full.totalAmount.toStringAsFixed(0)}', isDark,
            bold: true),
        _row('Paid', 'Rs. ${full.paidAmount.toStringAsFixed(0)}', isDark),
        if (due > 0) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.account_balance_wallet_rounded,
                    size: 18, color: AppColors.warning),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Baqi raqam',
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.warning)),
                ),
                Text('Rs. ${due.toStringAsFixed(0)}',
                    style: AppTextStyles.titleSmall
                        .copyWith(color: AppColors.warning)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.push('/payment/${order.id}'),
              icon: const Icon(Icons.payment_rounded, size: 18),
              label: const Text('Pay Now'),
            ),
          ),
        ] else ...[
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  size: 16, color: AppColors.success),
              const SizedBox(width: 8),
              Text('Poori adaygi ho chuki hai',
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.success)),
            ],
          ),
        ],
      ],
    );
  }

  // ── Rating ────────────────────────────────────────────────────────────────
  Widget _rateCard(BuildContext context, OrderEntity order, bool isDark) {
    return _card(
      isDark: isDark,
      title: 'Aap ka tajurba kaisa raha?',
      children: [
        Text('Aap ki raye se hum behtar ho sakte hain.',
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            )),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => context.push('/order/${order.id}/rate'),
            icon: const Icon(Icons.star_rounded, size: 18),
            label: const Text('Rate this order'),
          ),
        ),
      ],
    );
  }

  // ── Help ──────────────────────────────────────────────────────────────────
  Widget _helpCard(BuildContext context, OrderEntity order, bool isDark) {
    return _card(
      isDark: isDark,
      title: 'Madad chahiye?',
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final phone = (order.customerPhone ?? '')
                      .replaceAll(RegExp(r'\D'), '');
                  final uri = Uri.parse(
                    'https://wa.me/$phone?text=${Uri.encodeComponent(
                      'Assalam-o-Alaikum, mera order ${order.orderNumber} ke baare mein poochhna tha.',
                    )}',
                  );
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
                icon: const Icon(Icons.chat_rounded, size: 18),
                label: const Text('WhatsApp'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.push('/nearby-branches'),
                icon: const Icon(Icons.store_rounded, size: 18),
                label: const Text('Branch'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Building blocks ───────────────────────────────────────────────────────
  Widget _card({
    required bool isDark,
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: AppTextStyles.cardTitle.copyWith(
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
              )),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _row(String label, String value, bool isDark,
      {Color? valueColor, bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label,
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                )),
          ),
          const SizedBox(width: 14),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: (bold
                      ? AppTextStyles.titleSmall
                      : AppTextStyles.labelMedium)
                  .copyWith(
                color: valueColor ??
                    (isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
