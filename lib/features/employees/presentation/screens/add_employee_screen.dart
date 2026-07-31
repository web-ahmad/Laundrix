import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/lp_button.dart';
import '../../../../shared/widgets/lp_text_field.dart';
import '../../../../shared/widgets/lp_image_picker.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../workforce/domain/entities/workforce_entities.dart';
import '../providers/employee_provider.dart';

class AddEmployeeScreen extends ConsumerStatefulWidget {
  const AddEmployeeScreen({super.key});

  @override
  ConsumerState<AddEmployeeScreen> createState() => _AddEmployeeScreenState();
}

class _AddEmployeeScreenState extends ConsumerState<AddEmployeeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _addressController = TextEditingController();

  UserRole _selectedRole = UserRole.washer;
  EmploymentType _employmentType = EmploymentType.salary;
  final _salaryController = TextEditingController();
  File? _profileImage;
  bool _isActive = true;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _addressController.dispose();
    _salaryController.dispose();
    super.dispose();
  }

  Future<void> _saveEmployee() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSaving) return;

    setState(() => _isSaving = true);

    final newEmployee = UserEntity(
      id: '',
      email: _emailController.text.trim(),
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
      avatarUrl: null, // Image upload to Supabase Storage — Phase 2
      role: _selectedRole,
      businessId: ref.read(currentBusinessIdProvider),
      branchId: ref.read(currentBranchIdProvider),
      isActive: _isActive,
      createdAt: DateTime.now(),
    );

    final error = await ref.read(employeeListProvider.notifier).addEmployee(
      newEmployee,
      _passwordController.text,
      employmentType: _employmentType.key,
      monthlySalary: double.tryParse(_salaryController.text) ?? 0,
    );

    setState(() => _isSaving = false);

    if (!mounted) return;

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(error)),
            ],
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text('${_nameController.text.trim()} added successfully!'),
          ],
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        title: Text('Add Employee', style: AppTextStyles.titleLarge),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Profile Image ───────────────────────────────────────────
              Center(
                child: Column(
                  children: [
                    LPImagePicker(
                      radius: 52,
                      initialImage: _profileImage,
                      placeholderIcon: Icons.person_rounded,
                      onImageSelected: (img) => setState(() => _profileImage = img),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Tap to add photo',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // ── Section: Personal Info ──────────────────────────────────
              _SectionLabel(label: 'Personal Information'),
              const SizedBox(height: 16),

              LPTextField(
                controller: _nameController,
                label: 'Full Name *',
                hint: 'e.g., Ahmed Ali',
                prefixIcon: Icons.person_outline_rounded,
                textCapitalization: TextCapitalization.words,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Name is required';
                  if (v.trim().length < 2) return 'Name must be at least 2 characters';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              LPTextField(
                controller: _phoneController,
                label: 'Phone Number',
                hint: '+92 300 1234567',
                prefixIcon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),

              LPTextField(
                controller: _addressController,
                label: 'Address',
                hint: 'e.g., House 12, Block A, Lahore',
                prefixIcon: Icons.location_on_outlined,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
              ),

              const SizedBox(height: 28),

              // ── Section: Employment ─────────────────────────────────────
              _SectionLabel(label: 'Employment'),
              const SizedBox(height: 16),

              SegmentedButton<EmploymentType>(
                segments: const [
                  ButtonSegment(
                    value: EmploymentType.salary,
                    label: Text('Salary'),
                    icon: Icon(Icons.calendar_month_rounded, size: 16),
                  ),
                  ButtonSegment(
                    value: EmploymentType.pieceRate,
                    label: Text('Piece Rate'),
                    icon: Icon(Icons.numbers_rounded, size: 16),
                  ),
                ],
                selected: {_employmentType},
                onSelectionChanged: (s) =>
                    setState(() => _employmentType = s.first),
              ),
              const SizedBox(height: 16),

              if (_employmentType == EmploymentType.salary)
                LPTextField(
                  controller: _salaryController,
                  label: 'Monthly Salary',
                  hint: 'e.g., 35000',
                  prefixIcon: Icons.currency_rupee_rounded,
                  keyboardType: TextInputType.number,
                )
              else
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          size: 16, color: AppColors.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Kamai assign kiye gaye kaam se banegi. Rates Payroll → Piece Rates mein set karein.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 28),

              // ── Section: Account Info ───────────────────────────────────
              _SectionLabel(label: 'Account Information'),
              const SizedBox(height: 16),

              LPTextField(
                controller: _emailController,
                label: 'Email Address *',
                hint: 'ahmed@laundrypro.com',
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Email is required';
                  final emailReg = RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$');
                  if (!emailReg.hasMatch(v.trim())) return 'Enter a valid email';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              LPTextField(
                controller: _passwordController,
                label: 'Password *',
                hint: 'Min 6 characters',
                prefixIcon: Icons.lock_outline_rounded,
                obscureText: true,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Password is required';
                  if (v.length < 6) return 'Password must be at least 6 characters';
                  return null;
                },
              ),

              const SizedBox(height: 28),

              // ── Section: Role & Status ──────────────────────────────────
              _SectionLabel(label: 'Role & Status'),
              const SizedBox(height: 16),

              Text(
                'Assign Role',
                style: AppTextStyles.labelMedium.copyWith(
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                ),
              ),
              const SizedBox(height: 8),
              _RoleSelector(
                selectedRole: _selectedRole,
                onChanged: (role) => setState(() => _selectedRole = role),
                isDark: isDark,
              ),

              const SizedBox(height: 20),

              // Active Toggle
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.toggle_on_rounded,
                      color: _isActive ? AppColors.success : AppColors.textTertiaryLight,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Account Status', style: AppTextStyles.titleSmall),
                          Text(
                            _isActive ? 'Active — can login to app' : 'Inactive — login disabled',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: _isActive ? AppColors.success : AppColors.textTertiaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: _isActive,
                      onChanged: (v) => setState(() => _isActive = v),
                      activeThumbColor: AppColors.success,
                      activeTrackColor: AppColors.success.withValues(alpha: 0.4),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              LPButton(
                label: 'Create Employee',
                onPressed: _isSaving ? null : _saveEmployee,
                prefixIcon: Icons.person_add_alt_1_rounded,
                isLoading: _isSaving,
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Role Selector Widget ────────────────────────────────────────────────────
class _RoleSelector extends StatelessWidget {
  final UserRole selectedRole;
  final ValueChanged<UserRole> onChanged;
  final bool isDark;

  const _RoleSelector({
    required this.selectedRole,
    required this.onChanged,
    required this.isDark,
  });

  static const List<UserRole> _employeeRoles = [
    UserRole.branchManager,
    UserRole.reception,
    UserRole.washer,
    UserRole.ironStaff,
    UserRole.packingStaff,
    UserRole.deliveryRider,
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _employeeRoles.map((role) {
        final isSelected = selectedRole == role;
        final color = _roleColor(role);
        return GestureDetector(
          onTap: () => onChanged(role),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? color.withValues(alpha: 0.15) : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? color : (isDark ? AppColors.borderDark : AppColors.borderLight),
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSelected) ...[
                  Icon(Icons.check_circle_rounded, size: 14, color: color),
                  const SizedBox(width: 6),
                ],
                Text(
                  role.displayName,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isSelected ? color : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Color _roleColor(UserRole role) {
    switch (role) {
      case UserRole.branchManager: return AppColors.roleManager;
      case UserRole.reception:    return AppColors.roleReception;
      case UserRole.washer:       return AppColors.roleWasher;
      case UserRole.ironStaff:    return AppColors.roleIronStaff;
      case UserRole.packingStaff: return AppColors.rolePackingStaff;
      case UserRole.deliveryRider: return AppColors.roleDelivery;
      default:                    return AppColors.primary;
    }
  }
}

// ── Section Label Widget ────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Container(width: 3, height: 18, decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 10),
        Text(
          label,
          style: AppTextStyles.titleSmall.copyWith(
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
      ],
    );
  }
}
