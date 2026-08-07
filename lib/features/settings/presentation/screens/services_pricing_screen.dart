import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../businesses/presentation/providers/branch_provider.dart';
import '../../domain/entities/item_entity.dart';
import '../../domain/entities/service_category_entity.dart';
import '../providers/catalog_provider.dart';

/// Services aur rate list.
///
/// Pehle ye do-pane (master–detail) layout tha jo phone ki chaurai mein fit
/// hi nahi hota tha — categories wala column ~120dp ka reh jata aur us ke
/// andar ka button aur list tile overflow kar jate. Ab ek hi column hai:
/// har category ek expandable section, us ke andar items aur qeematein.
class ServicesPricingScreen extends ConsumerStatefulWidget {
  const ServicesPricingScreen({super.key});

  @override
  ConsumerState<ServicesPricingScreen> createState() =>
      _ServicesPricingScreenState();
}

class _ServicesPricingScreenState
    extends ConsumerState<ServicesPricingScreen> {
  String? _branchId;
  final _searchCtrl = TextEditingController();
  String _search = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(catalogProvider);
    final branches = ref.watch(branchListProvider).branches;

    // Ek hi branch ho to chunne ki zaroorat nahi.
    _branchId ??= branches.isNotEmpty ? branches.first.id : null;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        title: const Text('Services & Pricing'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.read(catalogProvider.notifier).fetchCatalog(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCategorySheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Service'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: state.isLoading && state.categories.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () =>
                  ref.read(catalogProvider.notifier).fetchCatalog(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  if (branches.length > 1) ...[
                    _branchPicker(branches, isDark),
                    const SizedBox(height: 12),
                  ],
                  _searchField(isDark),
                  const SizedBox(height: 16),
                  if (state.error != null) ...[
                    _errorBox(state.error!, isDark),
                    const SizedBox(height: 12),
                  ],
                  if (state.categories.isEmpty)
                    _emptyState(isDark)
                  else
                    ..._visibleCategories(state).map(
                      (c) => _categorySection(c, state, isDark),
                    ),
                ],
              ),
            ),
    );
  }

  List<ServiceCategoryEntity> _visibleCategories(CatalogState state) {
    if (_search.isEmpty) return state.categories;

    final q = _search.toLowerCase();
    return state.categories.where((c) {
      if (c.name.toLowerCase().contains(q)) return true;
      return state.items
          .any((i) => i.categoryId == c.id && i.name.toLowerCase().contains(q));
    }).toList();
  }

  // ── Branch picker ─────────────────────────────────────────────────────────
  Widget _branchPicker(List<dynamic> branches, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _branchId,
          isExpanded: true,
          icon: const Icon(Icons.expand_more_rounded),
          hint: const Text('Branch chunein'),
          items: branches
              .map<DropdownMenuItem<String>>((b) => DropdownMenuItem(
                    value: b.id as String,
                    child: Row(
                      children: [
                        const Icon(Icons.store_rounded,
                            size: 16, color: AppColors.primary),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(b.name as String,
                              overflow: TextOverflow.ellipsis),
                        ),
                      ],
                    ),
                  ))
              .toList(),
          onChanged: (v) => setState(() => _branchId = v),
        ),
      ),
    );
  }

  Widget _searchField(bool isDark) {
    return TextField(
      controller: _searchCtrl,
      onChanged: (v) => setState(() => _search = v.trim()),
      style: AppTextStyles.bodyMedium.copyWith(
        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
      ),
      decoration: InputDecoration(
        hintText: 'Service ya item dhoondein...',
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        isDense: true,
        filled: true,
        fillColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
              color: isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }

  // ── Category section ──────────────────────────────────────────────────────
  Widget _categorySection(
      ServiceCategoryEntity category, CatalogState state, bool isDark) {
    var items =
        state.items.where((i) => i.categoryId == category.id).toList();

    if (_search.isNotEmpty && !category.name.toLowerCase().contains(_search.toLowerCase())) {
      items = items
          .where((i) => i.name.toLowerCase().contains(_search.toLowerCase()))
          .toList();
    }

    final priced = items.where((i) => _priceFor(state, i.id) != null).length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        // ExpansionTile apni divider lines lagata hai — card ke andar wo
        // ajeeb lagti hain.
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: _search.isNotEmpty,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          leading: Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.local_laundry_service_rounded,
                color: AppColors.primary, size: 18),
          ),
          title: Text(
            category.name,
            style: AppTextStyles.cardTitle.copyWith(
              color:
                  isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
          subtitle: Text(
            items.isEmpty
                ? 'Koi item nahi'
                : '${items.length} items · $priced ki qeemat lagi hai',
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            ),
          ),
          trailing: PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, size: 20),
            onSelected: (a) {
              if (a == 'edit') _showCategorySheet(category);
              if (a == 'delete') _confirmDeleteCategory(category);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Naam badlein')),
              PopupMenuItem(value: 'delete', child: Text('Delete karein')),
            ],
          ),
          children: [
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'Is service mein abhi koi garment nahi. Neeche se add karein.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
              )
            else
              ...items.map((i) => _itemRow(i, state, isDark)),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showItemSheet(category),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Item add karein'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  double? _priceFor(CatalogState state, String itemId) {
    if (_branchId == null) return null;
    return state.branchPrices
        .where((p) => p.branchId == _branchId && p.itemId == itemId)
        .firstOrNull
        ?.price;
  }

  Widget _itemRow(ItemEntity item, CatalogState state, bool isDark) {
    final price = _priceFor(state, item.id);
    final hasPrice = price != null && price > 0;

    return InkWell(
      onTap: _branchId == null ? null : () => _showPriceSheet(item),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      )),
                  if (!hasPrice)
                    Text('Qeemat nahi lagi',
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.warning)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: hasPrice
                    ? AppColors.primary.withValues(alpha: 0.1)
                    : AppColors.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                hasPrice ? 'Rs. ${price.toStringAsFixed(0)}' : 'Set',
                style: AppTextStyles.labelSmall.copyWith(
                  color: hasPrice ? AppColors.primary : AppColors.warning,
                ),
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, size: 18),
              padding: EdgeInsets.zero,
              onSelected: (a) {
                if (a == 'rename') _showItemSheet(null, item: item);
                if (a == 'price') _showPriceSheet(item);
                if (a == 'delete') _confirmDeleteItem(item);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'price', child: Text('Qeemat lagayein')),
                PopupMenuItem(value: 'rename', child: Text('Naam badlein')),
                PopupMenuItem(value: 'delete', child: Text('Delete karein')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Empty / error ─────────────────────────────────────────────────────────
  Widget _emptyState(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        children: [
          Icon(Icons.price_change_outlined,
              size: 52, color: AppColors.primary.withValues(alpha: 0.4)),
          const SizedBox(height: 14),
          Text('Rate list khali hai',
              style: AppTextStyles.titleMedium.copyWith(
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
              )),
          const SizedBox(height: 6),
          Text(
            'Pehle ek service banayein (jaise "Wash & Iron"), phir us mein '
            'garments aur un ki qeematein.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _showCategorySheet,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Pehli service banayein'),
          ),
        ],
      ),
    );
  }

  Widget _errorBox(String message, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.error, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  // ── Sheets ────────────────────────────────────────────────────────────────
  void _showCategorySheet([ServiceCategoryEntity? category]) {
    final ctrl = TextEditingController(text: category?.name ?? '');

    _sheet(
      title: category == null ? 'Nayi Service' : 'Service ka naam',
      children: [
        TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Service ka naam',
            hintText: 'e.g. Wash & Iron, Dry Clean',
          ),
        ),
      ],
      onSave: () async {
        final name = ctrl.text.trim();
        if (name.isEmpty) return 'Naam likhein';

        final notifier = ref.read(catalogProvider.notifier);
        if (category == null) {
          await notifier.addCategory(name);
        } else {
          await notifier.updateCategory(category.copyWith(name: name));
        }
        return null;
      },
    );
  }

  void _showItemSheet(ServiceCategoryEntity? category, {ItemEntity? item}) {
    final ctrl = TextEditingController(text: item?.name ?? '');
    final categoryId = item?.categoryId ?? category?.id;
    if (categoryId == null) return;

    _sheet(
      title: item == null ? 'Naya Item' : 'Item ka naam',
      children: [
        TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Item ka naam',
            hintText: 'e.g. Shirt, Pant, Blanket',
          ),
        ),
      ],
      onSave: () async {
        final name = ctrl.text.trim();
        if (name.isEmpty) return 'Naam likhein';

        final notifier = ref.read(catalogProvider.notifier);
        if (item == null) {
          await notifier.addItem(categoryId, name);
        } else {
          await notifier.updateItem(item.copyWith(name: name));
        }
        return null;
      },
    );
  }

  void _showPriceSheet(ItemEntity item) {
    if (_branchId == null) {
      _snack('Pehle branch chunein', isError: true);
      return;
    }

    final state = ref.read(catalogProvider);
    final existing = state.branchPrices
        .where((p) => p.branchId == _branchId && p.itemId == item.id)
        .firstOrNull;

    final priceCtrl = TextEditingController(
        text: existing != null && existing.price > 0
            ? existing.price.toStringAsFixed(0)
            : '');
    final hoursCtrl = TextEditingController(
        text: (existing?.turnaroundHours ?? 48).toString());

    _sheet(
      title: item.name,
      subtitle: 'Is branch ki qeemat',
      children: [
        TextField(
          controller: priceCtrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Qeemat (per piece)',
            prefixText: 'Rs. ',
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: hoursCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Kitne ghanton mein taiyar',
            suffixText: 'hours',
            helperText: 'Delivery ka andaza isi se lagta hai',
          ),
        ),
      ],
      onSave: () async {
        final price = double.tryParse(priceCtrl.text) ?? 0;
        if (price <= 0) return 'Qeemat likhein';

        return ref.read(catalogProvider.notifier).setBranchPrice(
              _branchId!,
              item.id,
              price,
              int.tryParse(hoursCtrl.text) ?? 48,
            );
      },
    );
  }

  Future<void> _confirmDeleteCategory(ServiceCategoryEntity category) async {
    final ok = await _confirm(
      'Service delete karein?',
      '"${category.name}" ke saath us ke saare items aur qeematein bhi chali '
          'jayengi. Purane orders par koi asar nahi parega.',
    );
    if (ok != true) return;

    final error =
        await ref.read(catalogProvider.notifier).deleteCategory(category.id);
    if (error != null) _snack(error, isError: true);
  }

  Future<void> _confirmDeleteItem(ItemEntity item) async {
    final ok = await _confirm(
      'Item delete karein?',
      '"${item.name}" aur is ki qeematein hat jayengi.',
    );
    if (ok != true) return;

    final error = await ref.read(catalogProvider.notifier).deleteItem(item.id);
    if (error != null) _snack(error, isError: true);
  }

  // ── Shared building blocks ────────────────────────────────────────────────

  /// Ek hi bottom sheet sab jagah — save, error aur loading ek jagah handle
  /// hote hain, taake har dialog apna alag tareeqa na banaye.
  void _sheet({
    required String title,
    String? subtitle,
    required List<Widget> children,
    required Future<String?> Function() onSave,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
        var saving = false;
        String? error;

        return StatefulBuilder(
          builder: (ctx, setSheetState) => Padding(
            padding:
                EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.borderDark
                            : AppColors.borderLight,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(title,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      )),
                  if (subtitle != null)
                    Text(subtitle,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        )),
                  const SizedBox(height: 18),
                  ...children,
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(error!,
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.error)),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: saving
                          ? null
                          : () async {
                              setSheetState(() {
                                saving = true;
                                error = null;
                              });

                              final result = await onSave();

                              if (result != null) {
                                setSheetState(() {
                                  saving = false;
                                  error = result;
                                });
                                return;
                              }

                              if (ctx.mounted) Navigator.of(ctx).pop();
                            },
                      child: Text(saving ? 'Save ho raha hai...' : 'Save'),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<bool?> _confirm(String title, String message) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _snack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}
