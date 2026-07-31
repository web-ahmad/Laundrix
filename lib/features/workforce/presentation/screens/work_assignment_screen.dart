import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/workforce_entities.dart';
import '../providers/workforce_provider.dart';
import '../widgets/work_assignment_sheet.dart';

/// Saare assign kiye gaye kaam — kis ke paas hain, kya late hai, kya ho gaya.
class WorkAssignmentScreen extends ConsumerStatefulWidget {
  const WorkAssignmentScreen({super.key});

  @override
  ConsumerState<WorkAssignmentScreen> createState() =>
      _WorkAssignmentScreenState();
}

class _WorkAssignmentScreenState extends ConsumerState<WorkAssignmentScreen> {
  AssignmentStatus? _filter;

  static final _dateFmt = DateFormat('d MMM, h:mm a');

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final assignmentsAsync = ref.watch(workAssignmentListProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(title: const Text('Work Assignments')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const WorkAssignmentSheet(),
        ),
        icon: const Icon(Icons.add_task_rounded),
        label: const Text('Assign'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          _filterBar(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async =>
                  ref.invalidate(workAssignmentListProvider),
              child: assignmentsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => ListView(
                  padding: const EdgeInsets.all(40),
                  children: [
                    Text('Load nahi huye\n$e', textAlign: TextAlign.center)
                  ],
                ),
                data: (all) {
                  final list = _filter == null
                      ? all
                      : all.where((a) => a.status == _filter).toList();

                  if (list.isEmpty) {
                    return ListView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 40, vertical: 80),
                      children: [
                        Icon(Icons.assignment_outlined,
                            size: 56,
                            color: AppColors.primary.withValues(alpha: 0.5)),
                        const SizedBox(height: 16),
                        Text('Koi assignment nahi',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.titleMedium.copyWith(
                              color: isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.textPrimaryLight,
                            )),
                        const SizedBox(height: 8),
                        Text(
                          'Kaam assign karne pe piece-rate workers ki kamai khud banti hai.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => _card(list[i], isDark),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterBar() {
    return SizedBox(
      height: 50,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              selected: _filter == null,
              label: const Text('All'),
              onSelected: (_) => setState(() => _filter = null),
            ),
          ),
          ...[
            AssignmentStatus.assigned,
            AssignmentStatus.inProgress,
            AssignmentStatus.completed,
          ].map((s) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  selected: _filter == s,
                  label: Text(s.label),
                  onSelected: (sel) =>
                      setState(() => _filter = sel ? s : null),
                ),
              )),
        ],
      ),
    );
  }

  Widget _card(WorkAssignmentEntity a, bool isDark) {
    final statusColor = switch (a.status) {
      AssignmentStatus.completed => AppColors.success,
      AssignmentStatus.rejected => AppColors.error,
      AssignmentStatus.cancelled => AppColors.textTertiaryLight,
      AssignmentStatus.inProgress => AppColors.accent,
      AssignmentStatus.assigned => AppColors.primary,
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: a.isDelayed && a.status != AssignmentStatus.completed
              ? AppColors.error.withValues(alpha: 0.5)
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  a.isOutsourced
                      ? Icons.local_shipping_rounded
                      : Icons.person_rounded,
                  color: statusColor,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.workerName,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        )),
                    Text(
                      '${WorkType.label(a.workType)} ${a.garmentCategory} × ${a.quantity.toStringAsFixed(0)}'
                      '${a.orderNumber != null ? ' · ${a.orderNumber}' : ''}',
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
                  Text('Rs. ${a.earning.toStringAsFixed(0)}',
                      style: AppTextStyles.labelMedium
                          .copyWith(color: AppColors.primary)),
                  Text(a.status.label,
                      style: AppTextStyles.bodySmall
                          .copyWith(color: statusColor)),
                ],
              ),
            ],
          ),

          if (a.expectedCompletion != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  a.isDelayed
                      ? Icons.warning_amber_rounded
                      : Icons.schedule_rounded,
                  size: 14,
                  color: a.isDelayed
                      ? AppColors.error
                      : (isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight),
                ),
                const SizedBox(width: 6),
                Text(
                  a.isDelayed
                      ? 'Delayed — due ${_dateFmt.format(a.expectedCompletion!)}'
                      : 'Due ${_dateFmt.format(a.expectedCompletion!)}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: a.isDelayed
                        ? AppColors.error
                        : (isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight),
                  ),
                ),
                if (a.rejectedQuantity > 0) ...[
                  const Spacer(),
                  Text('${a.rejectedQuantity.toStringAsFixed(0)} rejected',
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.error)),
                ],
              ],
            ),
          ],

          if (a.status == AssignmentStatus.assigned ||
              a.status == AssignmentStatus.inProgress) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (a.status == AssignmentStatus.assigned)
                  Expanded(
                    child: _button(
                      label: 'Start',
                      icon: Icons.play_arrow_rounded,
                      color: AppColors.accent,
                      onTap: () async {
                        await ref
                            .read(workAssignmentRepositoryProvider)
                            .start(a.id);
                        ref.invalidate(workAssignmentListProvider);
                      },
                    ),
                  ),
                if (a.status == AssignmentStatus.assigned)
                  const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: _button(
                    label: 'Complete',
                    icon: Icons.check_circle_outline_rounded,
                    color: AppColors.success,
                    onTap: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => CompleteAssignmentSheet(assignment: a),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  color: AppColors.error,
                  onPressed: () async {
                    await ref
                        .read(workAssignmentRepositoryProvider)
                        .cancel(a.id);
                    ref.invalidate(workAssignmentListProvider);
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _button({
    required String label,
    required IconData icon,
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
}
