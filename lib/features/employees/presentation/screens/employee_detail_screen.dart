import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../providers/employee_provider.dart';

class EmployeeDetailScreen extends ConsumerWidget {
  final String employeeId;

  const EmployeeDetailScreen({super.key, required this.employeeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final employeeState = ref.watch(employeeListProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final employee = employeeState.employees.firstWhere(
      (e) => e.id == employeeId,
      orElse: () => UserEntity(
        id: '',
        email: '',
        name: 'Not Found',
        role: UserRole.washer,
        createdAt: DateTime.now(),
      ),
    );

    if (employee.id.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Employee')),
        body: const Center(child: Text('Employee not found')),
      );
    }

    final roleColor = _getRoleColor(employee.role);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: CustomScrollView(
        slivers: [
          // ── Hero Header ──────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () => context.pop(),
            ),
            actions: [
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onSelected: (val) => _handleAction(context, ref, val, employee),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'toggle',
                    child: Row(children: [
                      Icon(Icons.toggle_on_rounded, size: 18),
                      SizedBox(width: 10),
                      Text('Toggle Status'),
                    ]),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(children: [
                      Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error),
                      SizedBox(width: 10),
                      Text('Delete', style: TextStyle(color: AppColors.error)),
                    ]),
                  ),
                ],
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      roleColor.withValues(alpha: 0.2),
                      isDark ? AppColors.bgDark : AppColors.bgLight,
                    ],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 60),
                    // Profile Image
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: roleColor, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: roleColor.withValues(alpha: 0.3),
                            blurRadius: 20,
                            spreadRadius: 2,
                          )
                        ],
                      ),
                      child: ClipOval(
                        child: employee.avatarUrl != null && employee.avatarUrl!.isNotEmpty
                            ? Image.file(
                                File(employee.avatarUrl!),
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => _AvatarFallback(employee: employee, color: roleColor),
                              )
                            : _AvatarFallback(employee: employee, color: roleColor),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      employee.name,
                      style: AppTextStyles.headlineSmall.copyWith(
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Role Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: roleColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: roleColor.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        employee.role.displayName,
                        style: AppTextStyles.badge.copyWith(color: roleColor, fontSize: 12),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Active/Inactive chip
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 7, height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: employee.isActive ? AppColors.success : AppColors.error,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          employee.isActive ? 'Active' : 'Inactive',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: employee.isActive ? AppColors.success : AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Details Content ──────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Contact Info Card
                  _InfoCard(
                    isDark: isDark,
                    title: 'Contact Information',
                    icon: Icons.contact_page_outlined,
                    children: [
                      _InfoRow(
                        icon: Icons.email_outlined,
                        label: 'Email',
                        value: employee.email,
                        isDark: isDark,
                      ),
                      if (employee.phone != null && employee.phone!.isNotEmpty)
                        _InfoRow(
                          icon: Icons.phone_outlined,
                          label: 'Phone',
                          value: employee.phone!,
                          isDark: isDark,
                        ),
                    ],
                  ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.1, end: 0),

                  const SizedBox(height: 16),

                  // Employment Info Card
                  _InfoCard(
                    isDark: isDark,
                    title: 'Employment Details',
                    icon: Icons.work_outline_rounded,
                    children: [
                      _InfoRow(
                        icon: Icons.badge_outlined,
                        label: 'Employee ID',
                        value: employee.id,
                        isDark: isDark,
                      ),
                      _InfoRow(
                        icon: Icons.store_outlined,
                        label: 'Branch',
                        value: employee.branchId ?? 'Not assigned',
                        isDark: isDark,
                      ),
                      _InfoRow(
                        icon: Icons.calendar_today_outlined,
                        label: 'Joined',
                        value: _formatDate(employee.createdAt),
                        isDark: isDark,
                      ),
                    ],
                  ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1, end: 0),

                  const SizedBox(height: 32),

                  // Delete Button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _handleAction(context, ref, 'delete', employee),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      label: const Text('Remove Employee'),
                    ),
                  ).animate().fadeIn(delay: 300.ms),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _handleAction(BuildContext context, WidgetRef ref, String action, UserEntity employee) {
    if (action == 'toggle') {
      ref.read(employeeListProvider.notifier).updateEmployee(
        employee.copyWith(isActive: !employee.isActive),
      );
    } else if (action == 'delete') {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Remove Employee?'),
          content: Text('Are you sure you want to remove ${employee.name}? This action cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                ref.read(employeeListProvider.notifier).deleteEmployee(employee.id);
                Navigator.pop(ctx);
                context.pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Remove'),
            ),
          ],
        ),
      );
    }
  }

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Color _getRoleColor(UserRole role) {
    switch (role) {
      case UserRole.washer:       return AppColors.roleWasher;
      case UserRole.ironStaff:    return AppColors.roleIronStaff;
      case UserRole.deliveryRider: return AppColors.roleDelivery;
      case UserRole.reception:    return AppColors.roleReception;
      case UserRole.branchManager: return AppColors.roleManager;
      case UserRole.businessOwner: return AppColors.roleOwner;
      default:                    return AppColors.primary;
    }
  }
}

// ── Helper Widgets ──────────────────────────────────────────────────────────

class _AvatarFallback extends StatelessWidget {
  final UserEntity employee;
  final Color color;
  const _AvatarFallback({required this.employee, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: color.withValues(alpha: 0.15),
      child: Center(
        child: Text(
          employee.name.isNotEmpty ? employee.name.substring(0, 1).toUpperCase() : '?',
          style: TextStyle(fontSize: 36, fontWeight: FontWeight.w700, color: color),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final bool isDark;
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _InfoCard({
    required this.isDark,
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Icon(icon, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(title, style: AppTextStyles.titleSmall),
              ],
            ),
          ),
          Divider(height: 1, color: isDark ? AppColors.borderDark : AppColors.borderLight),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isDark;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Icon(icon, size: 18,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
