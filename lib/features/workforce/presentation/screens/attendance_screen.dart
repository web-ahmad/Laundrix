import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../employees/presentation/providers/employee_provider.dart';
import '../../domain/entities/workforce_entities.dart';
import '../providers/workforce_provider.dart';

/// Rozana ki hazri. Har employee ki ek row, teen tap mein poori team ho jati hai.
class AttendanceScreen extends ConsumerWidget {
  const AttendanceScreen({super.key});

  static final _dayFmt = DateFormat('EEEE, d MMMM yyyy');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final date = ref.watch(attendanceDateProvider);
    final employees = ref.watch(employeeListProvider).employees;
    final attendanceAsync = ref.watch(attendanceForDateProvider);

    // Staff hi hazri lagate hain — customers nahi.
    final staff = employees
        .where((e) => e.role != UserRole.customer && e.isActive)
        .toList();

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(title: const Text('Attendance')),
      body: Column(
        children: [
          _dateBar(context, ref, date, isDark),
          Expanded(
            child: attendanceAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text('Attendance load nahi hui\n$e',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySmall),
                ),
              ),
              data: (records) {
                if (staff.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(40),
                      child: Text(
                        'Koi staff nahi mila.\nPehle Employees mein staff add karein.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        ),
                      ),
                    ),
                  );
                }

                final byEmployee = {
                  for (final r in records) r.employeeId: r,
                };

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    _summaryStrip(staff.length, records, isDark),
                    const SizedBox(height: 12),
                    ...staff.map((e) => _employeeRow(
                          context,
                          ref,
                          e,
                          byEmployee[e.id],
                          date,
                          isDark,
                        )),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Date navigation ───────────────────────────────────────────────────────
  Widget _dateBar(
      BuildContext context, WidgetRef ref, DateTime date, bool isDark) {
    final isToday = DateUtils.isSameDay(date, DateTime.now());

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: () => ref.read(attendanceDateProvider.notifier).state =
                date.subtract(const Duration(days: 1)),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: date,
                  firstDate: DateTime.now().subtract(const Duration(days: 365)),
                  lastDate: DateTime.now(),
                );
                if (picked != null) {
                  ref.read(attendanceDateProvider.notifier).state = picked;
                }
              },
              child: Column(
                children: [
                  Text(_dayFmt.format(date),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      )),
                  if (isToday)
                    Text('Today',
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.primary)),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right_rounded),
            // Aane wale din ki hazri nahi lag sakti.
            onPressed: isToday
                ? null
                : () => ref.read(attendanceDateProvider.notifier).state =
                    date.add(const Duration(days: 1)),
          ),
        ],
      ),
    );
  }

  Widget _summaryStrip(
      int total, List<AttendanceEntity> records, bool isDark) {
    int count(AttendanceStatus s) =>
        records.where((r) => r.status == s).length;

    final present = count(AttendanceStatus.present);
    final absent = count(AttendanceStatus.absent);
    final leave = count(AttendanceStatus.leave);
    final unmarked = total - records.length;

    Widget chip(String label, int value, Color color) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Text('$value',
                    style: AppTextStyles.titleSmall.copyWith(color: color)),
                Text(label,
                    style: AppTextStyles.bodySmall.copyWith(color: color)),
              ],
            ),
          ),
        );

    return Row(
      children: [
        chip('Present', present, AppColors.success),
        chip('Absent', absent, AppColors.error),
        chip('Leave', leave, AppColors.warning),
        chip('Pending', unmarked < 0 ? 0 : unmarked, AppColors.primary),
      ],
    );
  }

  // ── Employee row ──────────────────────────────────────────────────────────
  Widget _employeeRow(
    BuildContext context,
    WidgetRef ref,
    UserEntity employee,
    AttendanceEntity? record,
    DateTime date,
    bool isDark,
  ) {
    final status = record?.status;

    Color colorFor(AttendanceStatus s) {
      switch (s) {
        case AttendanceStatus.present:
          return AppColors.success;
        case AttendanceStatus.absent:
          return AppColors.error;
        case AttendanceStatus.leave:
          return AppColors.warning;
        case AttendanceStatus.halfDay:
          return AppColors.accent;
        case AttendanceStatus.holiday:
          return AppColors.primary;
      }
    }

    Future<void> mark(AttendanceStatus s) async {
      final error = await ref.read(attendanceRepositoryProvider).mark(
            employeeId: employee.id,
            date: date,
            status: s,
            overtimeHours: record?.overtimeHours ?? 0,
          );

      ref.invalidate(attendanceForDateProvider);

      if (error != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: status != null
              ? colorFor(status).withValues(alpha: 0.4)
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: Text(
                  employee.name.isNotEmpty
                      ? employee.name[0].toUpperCase()
                      : '?',
                  style: AppTextStyles.labelMedium
                      .copyWith(color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(employee.name,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        )),
                    Text(employee.role.displayName,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        )),
                  ],
                ),
              ),
              if ((record?.overtimeHours ?? 0) > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('OT ${record!.overtimeHours.toStringAsFixed(1)}h',
                      style: AppTextStyles.labelSmall
                          .copyWith(color: AppColors.accent)),
                ),
              IconButton(
                icon: const Icon(Icons.more_time_rounded, size: 20),
                tooltip: 'Overtime',
                onPressed: () =>
                    _overtimeDialog(context, ref, employee, record, date),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              AttendanceStatus.present,
              AttendanceStatus.absent,
              AttendanceStatus.leave,
              AttendanceStatus.halfDay,
            ].map((s) {
              final selected = status == s;
              final color = colorFor(s);
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () => mark(s),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? color
                            : color.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        s.label,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: selected ? Colors.white : color,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Future<void> _overtimeDialog(
    BuildContext context,
    WidgetRef ref,
    UserEntity employee,
    AttendanceEntity? record,
    DateTime date,
  ) async {
    final controller = TextEditingController(
      text: (record?.overtimeHours ?? 0) > 0
          ? record!.overtimeHours.toStringAsFixed(1)
          : '',
    );

    final hours = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Overtime — ${employee.name}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Hours',
            helperText: 'Dedh guna rate se payroll mein add hoga',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, double.tryParse(controller.text) ?? 0),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (hours == null) return;

    await ref.read(attendanceRepositoryProvider).mark(
          employeeId: employee.id,
          date: date,
          // Overtime lagane ka matlab wo aaya to tha.
          status: record?.status ?? AttendanceStatus.present,
          overtimeHours: hours,
          note: record?.note,
        );

    ref.invalidate(attendanceForDateProvider);
  }
}
