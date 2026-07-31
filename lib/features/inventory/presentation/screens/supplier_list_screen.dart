import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../domain/entities/supplier_entity.dart';
import '../providers/supplier_provider.dart';

class SupplierListScreen extends ConsumerWidget {
  const SupplierListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final suppliersAsync = ref.watch(supplierListProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(title: const Text('Suppliers')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Supplier'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(supplierListProvider),
        child: suppliersAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => _message(
            isDark: isDark,
            icon: Icons.cloud_off_rounded,
            title: 'Suppliers load nahi huye',
            subtitle: '$e',
          ),
          data: (suppliers) {
            if (suppliers.isEmpty) {
              return _message(
                isDark: isDark,
                icon: Icons.local_shipping_outlined,
                title: 'Abhi koi supplier nahi',
                subtitle:
                    'Detergent, packing material — jin se khareedte hain unhein yahan add karein.',
              );
            }

            final totalDue = suppliers.fold(
                0.0, (sum, s) => sum + (s.balance > 0 ? s.balance : 0));

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                if (totalDue > 0)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.account_balance_wallet_rounded,
                            color: AppColors.warning),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('Kul vendor dues',
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.textPrimaryLight,
                              )),
                        ),
                        Text('Rs. ${totalDue.toStringAsFixed(0)}',
                            style: AppTextStyles.titleSmall
                                .copyWith(color: AppColors.warning)),
                      ],
                    ),
                  ),
                ...suppliers.map((s) => _supplierCard(context, ref, s, isDark)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _supplierCard(
      BuildContext context, WidgetRef ref, SupplierEntity s, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: s.hasDue
              ? AppColors.warning.withValues(alpha: 0.4)
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: Text(
                  s.name.isNotEmpty ? s.name[0].toUpperCase() : '?',
                  style: AppTextStyles.titleSmall
                      .copyWith(color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.name,
                        style: AppTextStyles.cardTitle.copyWith(
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        )),
                    Text(
                      [
                        if (s.contactPerson != null) s.contactPerson!,
                        if (s.phone != null) s.phone!,
                        if (s.paymentTerms != null) s.paymentTerms!,
                      ].join(' · '),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Rs. ${s.balance.abs().toStringAsFixed(0)}',
                    style: AppTextStyles.titleSmall.copyWith(
                      color: s.hasDue ? AppColors.warning : AppColors.success,
                    ),
                  ),
                  Text(
                    s.hasDue ? 'Payable' : 'Clear',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: s.hasDue ? AppColors.warning : AppColors.success,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (s.phone != null) ...[
                Expanded(
                  child: _miniButton(
                    icon: Icons.phone_rounded,
                    label: 'Call',
                    color: AppColors.primary,
                    onTap: () => launchUrl(Uri.parse('tel:${s.phone}')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _miniButton(
                    icon: Icons.chat_rounded,
                    label: 'WhatsApp',
                    color: AppColors.success,
                    onTap: () {
                      final phone =
                          (s.whatsapp ?? s.phone!).replaceAll(RegExp(r'\D'), '');
                      launchUrl(Uri.parse('https://wa.me/$phone'),
                          mode: LaunchMode.externalApplication);
                    },
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: _miniButton(
                  icon: Icons.payments_rounded,
                  label: 'Pay',
                  color: AppColors.warning,
                  onTap: () => _showPaymentSheet(context, ref, s),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Text(label, style: AppTextStyles.labelSmall.copyWith(color: color)),
          ],
        ),
      ),
    );
  }

  Widget _message({
    required bool isDark,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 80),
      children: [
        Icon(icon, size: 56, color: AppColors.primary.withValues(alpha: 0.5)),
        const SizedBox(height: 16),
        Text(title,
            textAlign: TextAlign.center,
            style: AppTextStyles.titleMedium.copyWith(
              color:
                  isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            )),
        const SizedBox(height: 8),
        Text(subtitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            )),
      ],
    );
  }

  void _showCreateSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CreateSupplierSheet(),
    );
  }

  void _showPaymentSheet(
      BuildContext context, WidgetRef ref, SupplierEntity supplier) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SupplierPaymentSheet(supplier: supplier),
    );
  }
}

// ─── Create supplier ────────────────────────────────────────────────────────

class _CreateSupplierSheet extends ConsumerStatefulWidget {
  const _CreateSupplierSheet();

  @override
  ConsumerState<_CreateSupplierSheet> createState() =>
      _CreateSupplierSheetState();
}

class _CreateSupplierSheetState extends ConsumerState<_CreateSupplierSheet> {
  final _nameCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _openingCtrl = TextEditingController();

  String? _terms;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _contactCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _openingCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Naam likhein');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final error = await ref.read(supplierRepositoryProvider).create(
          name: _nameCtrl.text,
          contactPerson: _contactCtrl.text.trim().isEmpty
              ? null
              : _contactCtrl.text.trim(),
          phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
          email: _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
          address:
              _addressCtrl.text.trim().isEmpty ? null : _addressCtrl.text.trim(),
          paymentTerms: _terms,
          openingBalance: double.tryParse(_openingCtrl.text) ?? 0,
        );

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }

    ref.invalidate(supplierListProvider);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('New Supplier',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  )),
              const SizedBox(height: 16),
              TextField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Supplier name *'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _contactCtrl,
                decoration: const InputDecoration(labelText: 'Contact person'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _addressCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Address'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _terms,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Payment terms'),
                items: SupplierEntity.paymentTermOptions
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) => setState(() => _terms = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _openingCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Opening balance (jo pehle se dena hai)',
                  prefixText: 'Rs. ',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!,
                    style:
                        AppTextStyles.bodySmall.copyWith(color: AppColors.error)),
              ],
              const SizedBox(height: 20),
              LPButton(
                label: _saving ? 'Saving...' : 'Add Supplier',
                onPressed: _saving ? null : _save,
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Vendor payment ─────────────────────────────────────────────────────────

class _SupplierPaymentSheet extends ConsumerStatefulWidget {
  const _SupplierPaymentSheet({required this.supplier});

  final SupplierEntity supplier;

  @override
  ConsumerState<_SupplierPaymentSheet> createState() =>
      _SupplierPaymentSheetState();
}

class _SupplierPaymentSheetState extends ConsumerState<_SupplierPaymentSheet> {
  final _amountCtrl = TextEditingController();
  final _refCtrl = TextEditingController();

  String _method = 'Cash';
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.supplier.balance > 0) {
      _amountCtrl.text = widget.supplier.balance.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _refCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });

    final error = await ref.read(supplierRepositoryProvider).recordPayment(
          supplierId: widget.supplier.id,
          supplierName: widget.supplier.name,
          amount: double.tryParse(_amountCtrl.text) ?? 0,
          method: _method,
          reference: _refCtrl.text.trim().isEmpty ? null : _refCtrl.text.trim(),
        );

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }

    ref.invalidate(supplierListProvider);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pay ${widget.supplier.name}',
                style: AppTextStyles.titleMedium.copyWith(
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                )),
            Text(
              'Baqi: Rs. ${widget.supplier.balance.toStringAsFixed(0)}',
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _amountCtrl,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Amount',
                prefixText: 'Rs. ',
                errorText: _error,
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _method,
              decoration: const InputDecoration(labelText: 'Method'),
              items: const ['Cash', 'Bank Transfer', 'Card', 'JazzCash', 'EasyPaisa']
                  .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                  .toList(),
              onChanged: (v) => setState(() => _method = v!),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _refCtrl,
              decoration: const InputDecoration(
                labelText: 'Reference (optional)',
                hintText: 'Cheque no, transaction id',
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Ye payment expense mein bhi darj ho jayegi.',
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
            ),
            const SizedBox(height: 18),
            LPButton(
              label: _saving ? 'Saving...' : 'Record Payment',
              onPressed: _saving ? null : _save,
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
