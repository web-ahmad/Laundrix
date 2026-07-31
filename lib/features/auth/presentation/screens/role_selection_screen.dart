// lib/features/auth/presentation/screens/role_selection_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/user_entity.dart';
import '../providers/auth_provider.dart';

class _RoleOption {
  final UserRole role;
  final String label;
  final String description;
  final IconData icon;
  final Color color;

  const _RoleOption({
    required this.role,
    required this.label,
    required this.description,
    required this.icon,
    required this.color,
  });
}

const _roleOptions = [
  _RoleOption(
    role: UserRole.superAdmin,
    label: 'Super Admin',
    description: 'Manage all businesses & system settings',
    icon: Icons.admin_panel_settings_rounded,
    color: AppColors.roleSuperAdmin,
  ),
  _RoleOption(
    role: UserRole.businessOwner,
    label: 'Business Owner',
    description: 'Full business dashboard & analytics',
    icon: Icons.business_center_rounded,
    color: AppColors.roleOwner,
  ),
  _RoleOption(
    role: UserRole.branchManager,
    label: 'Branch Manager',
    description: 'Branch operations & staff management',
    icon: Icons.store_mall_directory_rounded,
    color: AppColors.roleManager,
  ),
  _RoleOption(
    role: UserRole.reception,
    label: 'Reception Staff',
    description: 'Create orders, billing & customer service',
    icon: Icons.point_of_sale_rounded,
    color: AppColors.roleReception,
  ),
  _RoleOption(
    role: UserRole.washer,
    label: 'Washer',
    description: 'View & update washing tasks',
    icon: Icons.water_drop_rounded,
    color: AppColors.roleWasher,
  ),
  _RoleOption(
    role: UserRole.ironStaff,
    label: 'Iron Staff',
    description: 'Manage ironing workflow',
    icon: Icons.iron_rounded,
    color: AppColors.roleIronStaff,
  ),
  _RoleOption(
    role: UserRole.packingStaff,
    label: 'Packing Staff',
    description: 'Verify items & pack garments',
    icon: Icons.inventory_2_rounded,
    color: AppColors.rolePackingStaff,
  ),
  _RoleOption(
    role: UserRole.deliveryRider,
    label: 'Delivery Rider',
    description: 'GPS routes, OTP & delivery proof',
    icon: Icons.delivery_dining_rounded,
    color: AppColors.roleDelivery,
  ),
  _RoleOption(
    role: UserRole.customer,
    label: 'Customer',
    description: 'Track orders, payments & rewards',
    icon: Icons.person_rounded,
    color: AppColors.roleCustomer,
  ),
];

class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  ConsumerState<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  UserRole? _selected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [AppColors.bgDark, AppColors.surfaceDark]
                : [AppColors.bgLight, AppColors.surfaceLight2],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.3),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text('🧺', style: TextStyle(fontSize: 32)),
                      ),
                    )
                        .animate()
                        .scale(duration: 500.ms, curve: Curves.elasticOut),
                    const SizedBox(height: 20),
                    Text(
                      'Who are you?',
                      style: AppTextStyles.headlineMedium.copyWith(
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.3),
                    const SizedBox(height: 8),
                    Text(
                      'Select your role to get the right experience',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      ),
                    ).animate().fadeIn(delay: 300.ms),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Role grid
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 1.1,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: _roleOptions.length,
                  itemBuilder: (context, i) {
                    final option = _roleOptions[i];
                    final isSelected = _selected == option.role;

                    return GestureDetector(
                      onTap: () => setState(() => _selected = option.role),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? option.color.withValues(alpha: 0.12)
                              : isDark
                                  ? AppColors.surfaceDark
                                  : AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? option.color
                                : isDark
                                    ? AppColors.borderDark
                                    : AppColors.borderLight,
                            width: isSelected ? 2 : 1,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: option.color.withValues(alpha: 0.2),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : null,
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: option.color.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    option.icon,
                                    color: option.color,
                                    size: 18,
                                  ),
                                ),
                                const Spacer(),
                                if (isSelected)
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: option.color,
                                    size: 18,
                                  ).animate().scale(duration: 200.ms, curve: Curves.elasticOut),
                              ],
                            ),
                            const Spacer(),
                            Text(
                              option.label,
                              style: AppTextStyles.titleSmall.copyWith(
                                color: isSelected
                                    ? option.color
                                    : isDark
                                        ? AppColors.textPrimaryDark
                                        : AppColors.textPrimaryLight,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              option.description,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight,
                                height: 1.3,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    )
                        .animate()
                        .fadeIn(delay: Duration(milliseconds: i * 60 + 400))
                        .slideY(begin: 0.2, end: 0);
                  },
                ),
              ),

              // Continue button
              Padding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  16,
                  24,
                  MediaQuery.of(context).padding.bottom + 24,
                ),
                child: AnimatedOpacity(
                  opacity: _selected != null ? 1.0 : 0.4,
                  duration: const Duration(milliseconds: 200),
                  child: ElevatedButton(
                    onPressed: _selected != null
                        ? () {
                            ref.read(selectedRoleProvider.notifier).state = _selected!;
                            context.go('/login?role=${_selected!.key}');
                          }
                        : null,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _selected != null
                              ? 'Continue as ${_selected!.displayName}'
                              : 'Select a Role',
                          style: AppTextStyles.buttonText.copyWith(color: Colors.white),
                        ),
                        if (_selected != null) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward_rounded, size: 18),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
